import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/src/engine/meeting_engine.dart';
import 'package:qriib_wiisaal/src/engine/prejoin_screen.dart';
import 'package:qriib_wiisaal/src/meetings/qriib_audio_device.dart';
import 'package:qriib_wiisaal/src/meetings/qriib_meeting_configuration.dart';
import 'package:qriib_wiisaal/src/meetings/qriib_prejoin_configuration.dart';
import 'package:qriib_wiisaal/src/meetings/qriib_prejoin_session.dart';

void main() {
  testWidgets('selected preview camera is returned when joining',
      (tester) async {
    final session = createQriibPreJoinSession(_FakePreviewSession(
      initialState: const MeetingPreviewState(
          videoInputs: {'front': 'Front', 'back': 'Back'}),
    ));
    addTearDown(session.dispose);
    QriibPreJoinResult? result;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Lobby(
      session: session,
      roomTitle: 'QA',
      onJoin: (selection) => result = selection,
    ))));
    await tester.tap(find.byKey(const Key('qriib-prejoin-camera-device')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Join meeting'));
    expect(result?.selectedVideoInputId, 'back');
  });
  testWidgets('prejoin text and colors are configurable', (tester) async {
    final preview = _FakePreviewSession(
      initialState: const MeetingPreviewState(
        cameraEnabled: false,
        canSelectSpecificDevice: true,
      ),
    );
    final session = createQriibPreJoinSession(preview);
    await tester.pumpWidget(MaterialApp(
      home: QriibPreJoinView(
        session: session,
        roomTitle: 'room',
        configuration: const QriibPreJoinConfiguration(
          joinButtonText: 'Enter',
          microphoneLabel: 'Input',
          speakerLabel: 'Output',
          inactiveControlColor: Colors.orange,
          theme: QriibMeetingTheme(
            topBarTextStyle: TextStyle(color: Colors.green),
            primaryColor: Colors.purple,
          ),
        ),
      ),
    ));
    expect(find.text('Enter'), findsOneWidget);
    expect(find.text('Input'), findsOneWidget);
    expect(find.text('Output'), findsOneWidget);
    final camera = find.byKey(const Key('qriib-prejoin-toggle-camera'));
    expect(
        tester
            .widget<Material>(find
                .descendant(of: camera, matching: find.byType(Material))
                .first)
            .color,
        Colors.orange);
    final button = tester
        .widget<ElevatedButton>(find.byKey(const Key('qriib-prejoin-join')));
    expect(button.style!.foregroundColor!.resolve({}), Colors.green);
    expect(button.style!.backgroundColor!.resolve({}), Colors.purple);
  });

  testWidgets('prejoin foreground color applies to controls and device picker',
      (tester) async {
    final session = createQriibPreJoinSession(_FakePreviewSession(
      initialState: const MeetingPreviewState(
        canSelectSpecificDevice: true,
        audioInputs: [
          QriibAudioDevice(
            id: 'in-1',
            label: 'Test microphone',
            kind: QriibAudioDeviceKind.input,
          ),
        ],
      ),
    ));
    await tester.pumpWidget(MaterialApp(
      home: QriibPreJoinView(
        session: session,
        roomTitle: 'room',
        configuration: const QriibPreJoinConfiguration(
          theme: QriibMeetingTheme(
              foregroundColor: Colors.yellow,
              onActiveControlColor: Colors.yellow),
        ),
      ),
    ));
    expect(tester.widget<Icon>(find.byIcon(Icons.arrow_back)).color,
        Colors.yellow);
    final camera = find.byKey(const Key('qriib-prejoin-toggle-camera'));
    expect(
      tester
          .widget<Icon>(
              find.descendant(of: camera, matching: find.byType(Icon)))
          .color,
      Colors.yellow,
    );
    expect(tester.widget<Text>(find.text('Microphone')).style!.color,
        Colors.yellow);
    await tester.tap(find.byKey(const Key('qriib-prejoin-audio-input')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.text('Test microphone')).style!.color,
        Colors.yellow);
  });

  testWidgets('prejoin default labels remain unchanged', (tester) async {
    final session = createQriibPreJoinSession(_FakePreviewSession(
      initialState: const MeetingPreviewState(canSelectSpecificDevice: true),
    ));
    await tester.pumpWidget(MaterialApp(
      home: QriibPreJoinView(session: session, roomTitle: 'room'),
    ));
    expect(find.text('Join meeting'), findsOneWidget);
    expect(find.text('Microphone'), findsOneWidget);
    expect(find.text('Speaker'), findsOneWidget);
  });

  testWidgets('toggling camera/microphone delegates to the session',
      (tester) async {
    final preview = _FakePreviewSession();
    final session = createQriibPreJoinSession(preview);

    await tester.pumpWidget(
      MaterialApp(
        home: QriibPreJoinView(session: session, roomTitle: 'room01'),
      ),
    );

    await tester.tap(find.byKey(const Key('qriib-prejoin-toggle-camera')));
    await tester.tap(
      find.byKey(const Key('qriib-prejoin-toggle-microphone')),
    );

    expect(preview.cameraCalls, <bool>[false]);
    expect(preview.microphoneCalls, <bool>[false]);
  });

  testWidgets('join button pops with the current camera/mic state',
      (tester) async {
    final preview = _FakePreviewSession();
    final session = createQriibPreJoinSession(preview);
    QriibPreJoinResult? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              result = await Navigator.of(context).push<QriibPreJoinResult>(
                MaterialPageRoute<QriibPreJoinResult>(
                  builder: (_) => QriibPreJoinView(
                    session: session,
                    roomTitle: 'room01',
                  ),
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('qriib-prejoin-toggle-camera')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('qriib-prejoin-join')));
    await tester.pumpAndSettle();

    expect(result?.cameraEnabled, isFalse);
    expect(result?.microphoneEnabled, isTrue);
  });

  testWidgets('device picker chips list the fake devices and select one',
      (tester) async {
    final preview = _FakePreviewSession(
      initialState: const MeetingPreviewState(
        canSelectSpecificDevice: true,
        audioInputs: [
          QriibAudioDevice(
            id: 'in-1',
            label: 'AirPods Pro',
            kind: QriibAudioDeviceKind.input,
          ),
        ],
        audioOutputs: [
          QriibAudioDevice(
            id: 'out-1',
            label: 'MacBook Speakers',
            kind: QriibAudioDeviceKind.output,
          ),
        ],
      ),
    );
    final session = createQriibPreJoinSession(preview);

    await tester.pumpWidget(
      MaterialApp(
        home: QriibPreJoinView(session: session, roomTitle: 'room01'),
      ),
    );

    await tester.tap(find.byKey(const Key('qriib-prejoin-audio-input')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AirPods Pro'));
    await tester.pumpAndSettle();

    expect(
      preview.selectedInputs,
      <QriibAudioDevice>[
        const QriibAudioDevice(
          id: 'in-1',
          label: 'AirPods Pro',
          kind: QriibAudioDeviceKind.input,
        ),
      ],
    );
  });
}

class _FakePreviewSession
    implements MeetingPreviewSession, QriibCameraSelector {
  _FakePreviewSession({MeetingPreviewState? initialState})
      : stateNotifier =
            ValueNotifier(initialState ?? const MeetingPreviewState());

  final ValueNotifier<MeetingPreviewState> stateNotifier;
  final cameraCalls = <bool>[];
  final microphoneCalls = <bool>[];
  final selectedInputs = <QriibAudioDevice>[];
  final selectedOutputs = <QriibAudioDevice>[];

  @override
  Future<void> selectVideoInput(String id) async {
    stateNotifier.value = MeetingPreviewState(
      videoInputs: stateNotifier.value.videoInputs,
      selectedVideoInputId: id,
    );
  }

  @override
  ValueListenable<MeetingPreviewState> get state => stateNotifier;

  @override
  Widget previewVideoView() => const ColoredBox(color: Colors.black);

  @override
  Future<void> setCameraEnabled(bool enabled) async {
    cameraCalls.add(enabled);
    stateNotifier.value = _withCamera(enabled);
  }

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async {
    microphoneCalls.add(enabled);
    stateNotifier.value = _withMicrophone(enabled);
  }

  @override
  Future<void> selectAudioInput(QriibAudioDevice device) async =>
      selectedInputs.add(device);

  @override
  Future<void> selectAudioOutput(QriibAudioDevice device) async =>
      selectedOutputs.add(device);

  @override
  Future<void> setSpeakerphoneOn(bool enabled) async {}

  @override
  Future<void> dispose() async {}

  MeetingPreviewState _withCamera(bool enabled) {
    final old = stateNotifier.value;
    return MeetingPreviewState(
      cameraEnabled: enabled,
      microphoneEnabled: old.microphoneEnabled,
      audioInputs: old.audioInputs,
      audioOutputs: old.audioOutputs,
      selectedAudioInputId: old.selectedAudioInputId,
      selectedAudioOutputId: old.selectedAudioOutputId,
      speakerOn: old.speakerOn,
      canSelectSpecificDevice: old.canSelectSpecificDevice,
      canToggleSpeakerphone: old.canToggleSpeakerphone,
    );
  }

  MeetingPreviewState _withMicrophone(bool enabled) {
    final old = stateNotifier.value;
    return MeetingPreviewState(
      cameraEnabled: old.cameraEnabled,
      microphoneEnabled: enabled,
      audioInputs: old.audioInputs,
      audioOutputs: old.audioOutputs,
      selectedAudioInputId: old.selectedAudioInputId,
      selectedAudioOutputId: old.selectedAudioOutputId,
      speakerOn: old.speakerOn,
      canSelectSpecificDevice: old.canSelectSpecificDevice,
      canToggleSpeakerphone: old.canToggleSpeakerphone,
    );
  }
}
