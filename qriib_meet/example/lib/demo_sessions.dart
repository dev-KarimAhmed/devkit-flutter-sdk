import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

/// Offline stand-ins for the sessions the SDK normally creates from a
/// `final_link`. They let the playground open [QriibMeetingView] and
/// [QriibPreJoinView] without credentials or a network connection.

bool get _isMobile =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

const _demoInputs = [
  QriibAudioDevice(
    id: 'mic-built-in',
    label: 'Built-in microphone',
    kind: QriibAudioDeviceKind.input,
  ),
  QriibAudioDevice(
    id: 'mic-headset',
    label: 'Headset microphone',
    kind: QriibAudioDeviceKind.input,
  ),
];

const _demoOutputs = [
  QriibAudioDevice(
    id: 'out-speaker',
    label: 'Speaker',
    kind: QriibAudioDeviceKind.output,
  ),
  QriibAudioDevice(
    id: 'out-earpiece',
    label: 'Earpiece',
    kind: QriibAudioDeviceKind.output,
  ),
  QriibAudioDevice(
    id: 'out-headset',
    label: 'Wired headset',
    kind: QriibAudioDeviceKind.output,
  ),
];

class _DemoRemote {
  const _DemoRemote(this.id, this.label,
      {this.camera = true, this.mic = true, required this.quality});

  final String id;
  final String label;
  final bool camera;
  final bool mic;
  final QriibConnectionQuality quality;
}

/// A fake [QriibMeetingSession] with a few remote participants whose
/// speaking state rotates, so every tile badge can be seen.
class DemoMeetingSession implements QriibMeetingSession {
  DemoMeetingSession({
    bool cameraEnabled = true,
    bool microphoneEnabled = true,
    this.recordingAvailable = true,
    this.onEvent,
  })  : _camera = cameraEnabled,
        _mic = microphoneEnabled {
    _state = ValueNotifier(_buildState());
    _speakerTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _speakingIndex = (_speakingIndex + 1) % (_remotes.length + 1);
      _emit();
    });
  }

  /// Whether the fake meeting pretends it has a recording tool token.
  final bool recordingAvailable;

  /// Receives a short description of every session call.
  final void Function(String event)? onEvent;

  late final ValueNotifier<QriibMeetingState> _state;
  late final Timer _speakerTimer;
  static const _remotes = [
    _DemoRemote('sara', 'Sara', quality: QriibConnectionQuality.excellent),
    _DemoRemote('omar', 'Omar',
        mic: false, quality: QriibConnectionQuality.good),
    _DemoRemote('lina', 'Lina',
        camera: false, quality: QriibConnectionQuality.poor),
    _DemoRemote('youssef', 'Youssef', quality: QriibConnectionQuality.lost),
  ];

  bool _camera;
  bool _mic;
  bool _screen = false;
  bool _recording = false;
  bool _recordingBusy = false;
  bool _frontCamera = true;
  bool _speakerOn = true;
  String _inputId = _demoInputs.first.id;
  String _outputId = _demoOutputs.first.id;
  int _speakingIndex = 1;
  bool _left = false;

  @override
  ValueListenable<QriibMeetingState> get state => _state;

  QriibMeetingState _buildState() {
    final ids = ['local', ..._remotes.map((remote) => remote.id)];
    final speakingId = ids[_speakingIndex % ids.length];
    return QriibMeetingState(
      participants: [
        QriibMeetingParticipant(
          id: 'local',
          label: 'You',
          isLocal: true,
          isCameraEnabled: _camera,
          isMicrophoneEnabled: _mic,
          isScreenSharing: _screen,
          isSpeaking: _mic && speakingId == 'local',
          connectionQuality: QriibConnectionQuality.excellent,
        ),
        for (final remote in _remotes)
          QriibMeetingParticipant(
            id: remote.id,
            label: remote.label,
            isLocal: false,
            isCameraEnabled: remote.camera,
            isMicrophoneEnabled: remote.mic,
            isSpeaking: remote.mic && speakingId == remote.id,
            connectionQuality: remote.quality,
          ),
      ],
      cameraEnabled: _camera,
      microphoneEnabled: _mic,
      screenShareEnabled: _screen,
      isRecording: _recording,
      canControlRecording: recordingAvailable,
      recordingActionInProgress: _recordingBusy,
      audioInputs: _demoInputs,
      audioOutputs: _demoOutputs,
      selectedAudioInputId: _inputId,
      selectedAudioOutputId: _outputId,
      speakerOn: _speakerOn,
      canSelectSpecificDevice: !_isMobile,
      canToggleSpeakerphone: _isMobile,
      canSwitchCameraPosition: _isMobile,
    );
  }

  void _emit() {
    if (_left) return;
    _state.value = _buildState();
  }

  @override
  Future<void> setCameraEnabled(bool enabled) async {
    onEvent?.call('setCameraEnabled($enabled)');
    _camera = enabled;
    _emit();
  }

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async {
    onEvent?.call('setMicrophoneEnabled($enabled)');
    _mic = enabled;
    _emit();
  }

  @override
  Future<void> setScreenShareEnabled(bool enabled) async {
    onEvent?.call('setScreenShareEnabled($enabled)');
    _screen = enabled;
    _emit();
  }

  @override
  Future<void> setRecordingEnabled(bool enabled) async {
    onEvent?.call('setRecordingEnabled($enabled)');
    if (!recordingAvailable) {
      throw const QriibSessionException(
        'Recording is not available for this meeting.',
      );
    }
    if (_recordingBusy || _recording == enabled) return;
    _recordingBusy = true;
    _emit();
    await Future<void>.delayed(const Duration(milliseconds: 900));
    _recording = enabled;
    _recordingBusy = false;
    _emit();
  }

  @override
  Future<void> switchCamera() async {
    _frontCamera = !_frontCamera;
    onEvent?.call('switchCamera() -> ${_frontCamera ? 'front' : 'back'}');
    _emit();
  }

  @override
  Future<void> selectAudioInput(QriibAudioDevice device) async {
    onEvent?.call('selectAudioInput(${device.label})');
    _inputId = device.id;
    _emit();
  }

  @override
  Future<void> selectAudioOutput(QriibAudioDevice device) async {
    onEvent?.call('selectAudioOutput(${device.label})');
    _outputId = device.id;
    _emit();
  }

  @override
  Future<void> setSpeakerphoneOn(bool enabled) async {
    onEvent?.call('setSpeakerphoneOn($enabled)');
    _speakerOn = enabled;
    _outputId = enabled ? 'out-speaker' : 'out-earpiece';
    _emit();
  }

  @override
  Future<void> leave() async {
    if (_left) return;
    onEvent?.call('leave()');
    _left = true;
    _speakerTimer.cancel();
    _state.dispose();
  }

  @override
  Widget videoViewFor(QriibMeetingParticipant participant) => DemoVideo(
        label: participant.isScreenSharing
            ? '${participant.label} - screen'
            : participant.label,
        icon: participant.isScreenSharing
            ? Icons.desktop_windows_rounded
            : participant.isLocal && !_frontCamera
                ? Icons.camera_rear_rounded
                : Icons.person_rounded,
        seed: participant.id.length,
      );
}

/// A fake [QriibPreJoinSession] for the lobby preview.
class DemoPreJoinSession implements QriibPreJoinSession {
  DemoPreJoinSession({this.onEvent});

  final void Function(String event)? onEvent;

  final _state = ValueNotifier(
    QriibPreJoinState(
      audioInputs: _demoInputs,
      audioOutputs: _demoOutputs,
      selectedAudioInputId: _demoInputs.first.id,
      selectedAudioOutputId: _demoOutputs.first.id,
      canSelectSpecificDevice: !_isMobile,
      canToggleSpeakerphone: _isMobile,
    ),
  );
  bool _disposed = false;

  @override
  ValueListenable<QriibPreJoinState> get state => _state;

  void _update({
    bool? camera,
    bool? mic,
    String? inputId,
    String? outputId,
    bool? speakerOn,
  }) {
    if (_disposed) return;
    final current = _state.value;
    _state.value = QriibPreJoinState(
      cameraEnabled: camera ?? current.cameraEnabled,
      microphoneEnabled: mic ?? current.microphoneEnabled,
      audioInputs: current.audioInputs,
      audioOutputs: current.audioOutputs,
      selectedAudioInputId: inputId ?? current.selectedAudioInputId,
      selectedAudioOutputId: outputId ?? current.selectedAudioOutputId,
      speakerOn: speakerOn ?? current.speakerOn,
      canSelectSpecificDevice: current.canSelectSpecificDevice,
      canToggleSpeakerphone: current.canToggleSpeakerphone,
    );
  }

  @override
  Widget previewVideoView() => const DemoVideo(
        label: 'Camera preview',
        icon: Icons.face_rounded,
        seed: 2,
      );

  @override
  Future<void> setCameraEnabled(bool enabled) async {
    onEvent?.call('preJoin.setCameraEnabled($enabled)');
    _update(camera: enabled);
  }

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async {
    onEvent?.call('preJoin.setMicrophoneEnabled($enabled)');
    _update(mic: enabled);
  }

  @override
  Future<void> selectAudioInput(QriibAudioDevice device) async {
    onEvent?.call('preJoin.selectAudioInput(${device.label})');
    _update(inputId: device.id);
  }

  @override
  Future<void> selectAudioOutput(QriibAudioDevice device) async {
    onEvent?.call('preJoin.selectAudioOutput(${device.label})');
    _update(outputId: device.id);
  }

  @override
  Future<void> setSpeakerphoneOn(bool enabled) async {
    onEvent?.call('preJoin.setSpeakerphoneOn($enabled)');
    _update(
      speakerOn: enabled,
      outputId: enabled ? 'out-speaker' : 'out-earpiece',
    );
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _state.dispose();
  }
}

/// A gradient placeholder standing in for a WebRTC video renderer.
class DemoVideo extends StatelessWidget {
  const DemoVideo({
    super.key,
    required this.label,
    required this.icon,
    required this.seed,
  });

  final String label;
  final IconData icon;
  final int seed;

  static const _palette = [
    Color(0xFF3B2F7A),
    Color(0xFF1F4E6B),
    Color(0xFF5B2A4A),
    Color(0xFF24533F),
    Color(0xFF6B4A1F),
  ];

  @override
  Widget build(BuildContext context) {
    final base = _palette[seed.abs() % _palette.length];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [base, Color.lerp(base, Colors.black, 0.55)!],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Colors.white70),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}
