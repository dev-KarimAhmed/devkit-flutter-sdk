import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/src/engine/meeting_engine.dart';
import 'package:qriib_wiisaal/src/meetings/qriib_audio_device.dart';
import 'package:qriib_wiisaal/src/meetings/qriib_prejoin_session.dart';

void main() {
  test('session delegates device selection and camera/mic toggles', () async {
    final preview = _FakePreviewSession();
    final session = createQriibPreJoinSession(preview);

    await session.setCameraEnabled(false);
    await session.setMicrophoneEnabled(false);
    const input = QriibAudioDevice(
      id: 'in-1',
      label: 'AirPods Pro',
      kind: QriibAudioDeviceKind.input,
    );
    const output = QriibAudioDevice(
      id: 'out-1',
      label: 'Speaker',
      kind: QriibAudioDeviceKind.output,
    );
    await session.selectAudioInput(input);
    await session.selectAudioOutput(output);
    await session.setSpeakerphoneOn(false);
    await session.dispose();

    expect(preview.cameraCalls, <bool>[false]);
    expect(preview.microphoneCalls, <bool>[false]);
    expect(preview.selectedInputs, <QriibAudioDevice>[input]);
    expect(preview.selectedOutputs, <QriibAudioDevice>[output]);
    expect(preview.speakerCalls, <bool>[false]);
    expect(preview.disposeCalls, 1);
  });

  test('state republishes audio devices from the preview session', () {
    final preview = _FakePreviewSession();
    final session = createQriibPreJoinSession(preview);

    preview.stateNotifier.value = const MeetingPreviewState(
      audioInputs: [
        QriibAudioDevice(
          id: 'in-1',
          label: 'iPhone Microphone',
          kind: QriibAudioDeviceKind.input,
        ),
      ],
      canSelectSpecificDevice: true,
    );

    expect(session.state.value.audioInputs.single.label, 'iPhone Microphone');
    expect(session.state.value.canSelectSpecificDevice, isTrue);
  });
}

class _FakePreviewSession implements MeetingPreviewSession {
  final stateNotifier = ValueNotifier(const MeetingPreviewState());
  final cameraCalls = <bool>[];
  final microphoneCalls = <bool>[];
  final selectedInputs = <QriibAudioDevice>[];
  final selectedOutputs = <QriibAudioDevice>[];
  final speakerCalls = <bool>[];
  int disposeCalls = 0;

  @override
  ValueListenable<MeetingPreviewState> get state => stateNotifier;

  @override
  Widget previewVideoView() => const ColoredBox(color: Colors.black);

  @override
  Future<void> setCameraEnabled(bool enabled) async => cameraCalls.add(enabled);

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async =>
      microphoneCalls.add(enabled);

  @override
  Future<void> selectAudioInput(QriibAudioDevice device) async =>
      selectedInputs.add(device);

  @override
  Future<void> selectAudioOutput(QriibAudioDevice device) async =>
      selectedOutputs.add(device);

  @override
  Future<void> setSpeakerphoneOn(bool enabled) async =>
      speakerCalls.add(enabled);

  @override
  Future<void> dispose() async => disposeCalls++;
}
