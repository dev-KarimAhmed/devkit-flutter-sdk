import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../engine/meeting_engine.dart';
import 'qriib_meeting_configuration.dart';

/// Adapts an internal session for the Qriib meeting presentation.
QriibMeetingSession createQriibMeetingSession(MeetingEngineSession session) =>
    _QriibMeetingSession(session);

class _QriibMeetingSession implements QriibMeetingSession {
  _QriibMeetingSession(this._session)
      : _state = ValueNotifier(_mapState(_session.state.value)) {
    _session.state.addListener(_publishState);
  }

  final MeetingEngineSession _session;
  final ValueNotifier<QriibMeetingState> _state;
  bool _left = false;

  @override
  ValueListenable<QriibMeetingState> get state => _state;

  @override
  Future<void> setCameraEnabled(bool enabled) =>
      _session.setCameraEnabled(enabled);

  @override
  Future<void> setMicrophoneEnabled(bool enabled) =>
      _session.setMicrophoneEnabled(enabled);

  @override
  Future<void> leave() async {
    if (_left) return;
    _left = true;
    _session.state.removeListener(_publishState);
    await _session.leave();
    _state.dispose();
  }

  @override
  Widget videoViewFor(QriibMeetingParticipant participant) {
    final engineParticipant = _session.state.value.participants
        .where((candidate) => candidate.id == participant.id)
        .firstOrNull;
    if (engineParticipant == null) {
      return const ColoredBox(color: Color(0xFF000000));
    }
    return _session.videoViewFor(engineParticipant);
  }

  void _publishState() {
    if (_left) return;
    _state.value = _mapState(_session.state.value);
  }

  static QriibMeetingState _mapState(MeetingSessionState state) =>
      QriibMeetingState(
        participants: state.participants
            .map(
              (participant) => QriibMeetingParticipant(
                id: participant.id,
                label: participant.label,
                isLocal: participant.isLocal,
              ),
            )
            .toList(growable: false),
        cameraEnabled: state.cameraEnabled,
        microphoneEnabled: state.microphoneEnabled,
      );
}
