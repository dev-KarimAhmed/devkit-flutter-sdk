import 'dart:async';

import '../core/qriib_api_exception.dart';
import '../http/qriib_recorder_transport.dart';
import 'qriib_meet_exception.dart';

/// Tracks command acceptance and room-status reconciliation, not the
/// client-owned recorder connection.
class QriibMeetingRecording {
  QriibMeetingRecording({
    required this.recorder,
    required String toolToken,
    String Function()? currentToolToken,
    required this.meetingId,
    required this.onChanged,
    this.confirmationTimeout = const Duration(seconds: 15),
  }) : _currentToolToken = currentToolToken ?? (() => toolToken);

  final QriibRecorderTransport? recorder;
  final String Function() _currentToolToken;
  final String? Function() meetingId;
  final void Function() onChanged;
  final Duration confirmationTimeout;
  bool isRecording = false;
  bool isPending = false;
  bool isAccepted = false;
  bool _connected = false;
  bool _disposed = false;
  bool? _target;
  Completer<void>? _confirmation;
  Timer? _timer;

  String? get unavailableReason {
    if (_disposed || !_connected) {
      return 'Recording requires a connected meeting';
    }
    if (recorder == null) {
      return 'Recording unavailable: configure recorderBaseUrl';
    }
    if (!QriibRecorderTransport.isValidToolToken(_currentToolToken())) {
      return 'Recording unavailable: no valid meeting tool token';
    }
    if (meetingId()?.trim().isEmpty ?? true) {
      return 'Recording unavailable: no media meeting ID';
    }
    return null;
  }

  void update({required bool connected, required bool recording}) {
    if (_disposed) return;
    _connected = connected;
    isRecording = recording;
    if (isPending && !connected) {
      _finish(const QriibSessionException(
        'The meeting disconnected before recording was confirmed.',
      ));
    } else if (isPending && isAccepted && recording == _target) {
      _finish();
    }
  }

  Future<void> setRecording(bool enabled) async {
    if (isPending) return;
    final reason = unavailableReason;
    if (reason != null) throw QriibSessionException(reason);
    if (enabled == isRecording) return;
    // Snapshot the validated ID before publishing pending state: listeners may
    // synchronously disconnect, dispose, or otherwise change the room.
    final id = meetingId();
    if (id == null || id.trim().isEmpty) {
      throw const QriibSessionException(
        'Recording unavailable: no media meeting ID',
      );
    }
    final toolToken = _currentToolToken();
    if (!QriibRecorderTransport.isValidToolToken(toolToken)) {
      throw const QriibSessionException(
          'Recording unavailable: no valid meeting tool token');
    }
    isPending = true;
    isAccepted = false;
    _target = enabled;
    final confirmation = Completer<void>();
    _confirmation = confirmation;
    // Install a listener before IO: disconnect/disposal can finish it early.
    final confirmed = confirmation.future;
    unawaited(
        confirmed.then<void>((_) {}, onError: (Object _, StackTrace __) {}));
    onChanged();
    try {
      // A synchronous listener may have closed the session during onChanged.
      if (confirmation.isCompleted) {
        await confirmed;
        return;
      }
      final request = enabled
          ? recorder!.startRecording(meetingId: id, toolToken: toolToken)
          : recorder!.stopRecording(meetingId: id, toolToken: toolToken);
      // A closed session must release its waiter even if HTTP is still pending.
      // The shared connection remains owned by the client, not this session.
      await Future.any<void>([request, confirmed]);
      if (!_disposed && identical(_confirmation, confirmation)) {
        isAccepted = true;
        if (isRecording == enabled) {
          _finish();
        } else {
          _timer = Timer(confirmationTimeout, () {
            _finish();
            if (!_disposed) onChanged();
          });
        }
        onChanged();
      }
    } on QriibApiException catch (error) {
      if (identical(_confirmation, confirmation)) _finish();
      if (!_disposed) onChanged();
      throw QriibSessionException(error.message);
    } catch (_) {
      if (identical(_confirmation, confirmation)) {
        _finish();
        if (!_disposed) onChanged();
      }
      rethrow;
    }
  }

  void _finish([QriibSessionException? error]) {
    _timer?.cancel();
    _timer = null;
    final confirmation = _confirmation;
    if (confirmation == null || confirmation.isCompleted) return;
    _confirmation = null;
    _target = null;
    isPending = false;
    isAccepted = false;
    if (error == null) {
      confirmation.complete();
    } else {
      confirmation.completeError(error);
    }
  }

  void dispose() {
    _disposed = true;
    _connected = false;
    _finish(const QriibSessionException('The meeting has closed.'));
  }
}
