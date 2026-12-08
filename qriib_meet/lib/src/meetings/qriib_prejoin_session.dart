import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../engine/meeting_engine.dart';
import 'qriib_audio_device.dart';

export 'qriib_camera_selector.dart';
import 'qriib_camera_selector.dart';

/// Snapshot of local preview media and audio-routing preferences.
///
/// Device availability and routing are platform-dependent. Lists may be empty;
/// capability flags do not guarantee access to a particular physical device.
class QriibPreJoinState {
  /// Creates a local preview snapshot without connecting to a room.
  const QriibPreJoinState({
    this.cameraEnabled = true,
    this.microphoneEnabled = true,
    this.videoInputs = const {},
    this.videoAvailable = true,
    this.selectedVideoInputId,
    this.audioInputs = const [],
    this.audioOutputs = const [],
    this.selectedAudioInputId,
    this.selectedAudioOutputId,
    this.speakerOn = true,
    this.canSelectSpecificDevice = false,
    this.canToggleSpeakerphone = false,
  });

  /// Whether the local preview camera is reported as enabled.
  final Map<String, String> videoInputs;
  final bool videoAvailable;
  final String? selectedVideoInputId;
  final bool cameraEnabled;

  /// Microphone preference to apply when joining the meeting.
  final bool microphoneEnabled;

  /// Available microphone devices reported by the engine.
  final List<QriibAudioDevice> audioInputs;

  /// Available audio-output devices reported by the engine.
  final List<QriibAudioDevice> audioOutputs;

  /// Selected microphone ID, or null when no ID is reported.
  final String? selectedAudioInputId;

  /// Selected output ID, or null when no ID is reported.
  final String? selectedAudioOutputId;

  /// Speakerphone preference reported by the preview engine.
  final bool speakerOn;

  /// Whether the engine exposes selection of individual device IDs.
  final bool canSelectSpecificDevice;

  /// Whether the platform reports a speakerphone-toggle capability.
  final bool canToggleSpeakerphone;
}

/// Local camera/microphone preview controls, without a room connection.
///
/// Await operations and handle platform failures in custom controls. The join
/// flow owns disposal of sessions it creates; a standalone host must release
/// its own preview and remove its listeners when finished.
abstract interface class QriibPreJoinSession {
  /// Current preview settings and notifications when they change.
  ///
  /// The SDK adapter disposes its notifier when [dispose] completes.
  ValueListenable<QriibPreJoinState> get state;

  /// Builds the local camera preview without joining or publishing to a room.
  Widget previewVideoView();

  /// Requests a camera preview change and updates the desired join setting.
  Future<void> setCameraEnabled(bool enabled);

  /// Updates the desired microphone setting for the subsequent meeting.
  Future<void> setMicrophoneEnabled(bool enabled);

  /// Requests selection of a microphone from [QriibPreJoinState.audioInputs].
  ///
  /// Check [QriibPreJoinState.canSelectSpecificDevice] before offering selection.
  Future<void> selectAudioInput(QriibAudioDevice device);

  /// Requests selection of an output from [QriibPreJoinState.audioOutputs].
  ///
  /// Selection support is platform-dependent; the preview does not play remote
  /// meeting audio.
  Future<void> selectAudioOutput(QriibAudioDevice device);

  /// Requests speakerphone routing on platforms that support the toggle.
  Future<void> setSpeakerphoneOn(bool enabled);

  /// Releases preview media resources and the adapter state notifier.
  ///
  /// The preview view itself does not dispose its session; the creator owns
  /// cleanup. Repeated disposal is ignored by the SDK adapter.
  Future<void> dispose();
}

/// Adapts an internal preview session for the Qriib prejoin presentation.
///
/// This integration helper is used by the standard meeting launcher. Dispose
/// the returned session after the preview finishes to release its resources.
QriibPreJoinSession createQriibPreJoinSession(MeetingPreviewSession session) =>
    _QriibPreJoinSession(session);

class _QriibPreJoinSession implements QriibPreJoinSession, QriibCameraSelector {
  _QriibPreJoinSession(this._session)
      : _state = ValueNotifier(_mapState(_session.state.value)) {
    _session.state.addListener(_publishState);
  }

  @override
  Future<void> selectVideoInput(String deviceId) async {
    final session = _session;
    if (session is QriibCameraSelector) {
      await (session as QriibCameraSelector).selectVideoInput(deviceId);
    }
  }

  final MeetingPreviewSession _session;
  final ValueNotifier<QriibPreJoinState> _state;
  bool _disposed = false;

  @override
  ValueListenable<QriibPreJoinState> get state => _state;

  @override
  Widget previewVideoView() => _session.previewVideoView();

  @override
  Future<void> setCameraEnabled(bool enabled) =>
      _session.setCameraEnabled(enabled);

  @override
  Future<void> setMicrophoneEnabled(bool enabled) =>
      _session.setMicrophoneEnabled(enabled);

  @override
  Future<void> selectAudioInput(QriibAudioDevice device) =>
      _session.selectAudioInput(device);

  @override
  Future<void> selectAudioOutput(QriibAudioDevice device) =>
      _session.selectAudioOutput(device);

  @override
  Future<void> setSpeakerphoneOn(bool enabled) =>
      _session.setSpeakerphoneOn(enabled);

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _session.state.removeListener(_publishState);
    await _session.dispose();
    _state.dispose();
  }

  void _publishState() {
    if (_disposed) return;
    _state.value = _mapState(_session.state.value);
  }

  static QriibPreJoinState _mapState(MeetingPreviewState state) =>
      QriibPreJoinState(
        cameraEnabled: state.cameraEnabled,
        microphoneEnabled: state.microphoneEnabled,
        videoInputs: state.videoInputs,
        videoAvailable: state.videoAvailable,
        selectedVideoInputId: state.selectedVideoInputId,
        audioInputs: state.audioInputs,
        audioOutputs: state.audioOutputs,
        selectedAudioInputId: state.selectedAudioInputId,
        selectedAudioOutputId: state.selectedAudioOutputId,
        speakerOn: state.speakerOn,
        canSelectSpecificDevice: state.canSelectSpecificDevice,
        canToggleSpeakerphone: state.canToggleSpeakerphone,
      );
}
