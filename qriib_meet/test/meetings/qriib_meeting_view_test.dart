import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

void main() {
  testWidgets('default meeting view shows premium header and control dock',
      (tester) async {
    await tester.pumpWidget(_app(_FakeMeetingSession()));

    expect(find.text('1 participant'), findsOneWidget);
    expect(find.byTooltip('Mute microphone'), findsOneWidget);
    expect(find.byTooltip('Turn camera off'), findsOneWidget);
    expect(find.byTooltip('Participants'), findsOneWidget);
    expect(find.byTooltip('Leave meeting'), findsOneWidget);
    expect(find.text('Camera off'), findsOneWidget);
  });

  testWidgets('audio-only default omits the camera control', (tester) async {
    await tester.pumpWidget(_app(_FakeMeetingSession(), audioOnly: true));

    expect(find.byTooltip('Turn camera off'), findsNothing);
    expect(find.byTooltip('Mute microphone'), findsOneWidget);
    expect(find.byTooltip('Participants'), findsOneWidget);
    expect(find.byTooltip('Leave meeting'), findsOneWidget);
  });

  testWidgets('leaving a meeting returns to the caller route', (tester) async {
    final session = _FakeMeetingSession();

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (callerContext) => FilledButton(
            onPressed: () => Navigator.of(callerContext).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => QriibMeetingView(
                  session: session,
                  roomId: 'room-1',
                  initialWhiteboardOpen: false,
                  onClosed: () => Navigator.of(callerContext).pop(),
                ),
              ),
            ),
            child: const Text('Open meeting'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open meeting'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Leave meeting'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Leave meeting'));
    await tester.pumpAndSettle();

    expect(find.text('Open meeting'), findsOneWidget);
    expect(find.byType(QriibMeetingView), findsNothing);
    expect(session.leaveCalls, 1);
  });

  testWidgets('custom tile receives only Qriib widgets and participant data',
      (tester) async {
    late QriibParticipantTileContext received;
    final session = _FakeMeetingSession();

    await tester.pumpWidget(_app(
      session,
      ui: QriibMeetingUiConfig(
        participantTileBuilder: (_, tile) {
          received = tile;
          return Text('Tile ${tile.participant.name}');
        },
      ),
    ));

    expect(find.text('Tile Ada'), findsOneWidget);
    expect(received.video, isA<Widget>());
    expect(received.placeholder, isA<Widget>());
    expect(received.hasVideo, isFalse);
    expect(received.participant.name, 'Ada');
  });

  testWidgets('custom microphone control delegates to the meeting session',
      (tester) async {
    final session = _FakeMeetingSession();

    await tester.pumpWidget(_app(
      session,
      ui: QriibMeetingUiConfig(
        controlsBuilder: (_, controls) => ElevatedButton(
          onPressed: () => controls.actions.setMicrophoneEnabled(false),
          child: const Text('Custom mute'),
        ),
      ),
    ));
    await tester.tap(find.text('Custom mute'));
    await tester.pump();

    expect(session.microphoneRequests, [false]);
  });

  testWidgets('custom app bar and controls replace their default regions',
      (tester) async {
    final session = _FakeMeetingSession();

    await tester.pumpWidget(_app(
      session,
      ui: QriibMeetingUiConfig(
        appBarBuilder: (_, __) => AppBar(title: const Text('Brand room')),
        controlsBuilder: (_, __) => const Text('Brand controls'),
      ),
    ));

    expect(find.text('Brand room'), findsOneWidget);
    expect(find.text('Brand controls'), findsOneWidget);
    expect(find.byTooltip('Leave meeting'), findsNothing);
  });

  testWidgets('default controls use custom icons and tooltips', (tester) async {
    final session = _FakeMeetingSession();

    await tester.pumpWidget(_app(
      session,
      ui: QriibMeetingUiConfig(
        controlIconBuilder: (_, control, __) => Icon(
          control == QriibMeetingControl.microphone
              ? Icons.record_voice_over
              : Icons.circle,
        ),
        controlTooltipBuilder: (control, _) => 'Brand ${control.name}',
      ),
    ));

    expect(find.byIcon(Icons.record_voice_over), findsOneWidget);
    expect(find.byTooltip('Brand microphone'), findsOneWidget);
  });

  testWidgets('custom exit builder invokes leave exactly once', (tester) async {
    final session = _FakeMeetingSession();

    await tester.pumpWidget(_app(
      session,
      ui: QriibMeetingUiConfig(
        leaveDialogBuilder: (_, __) async => QriibMeetingExitIntent.leave,
      ),
    ));
    await tester.tap(find.byTooltip('Leave meeting'));
    await tester.pumpAndSettle();

    expect(session.leaveCalls, 1);
  });

  testWidgets('custom participants sheet receives Qriib participant values',
      (tester) async {
    final session = _FakeMeetingSession();

    await tester.pumpWidget(_app(
      session,
      ui: QriibMeetingUiConfig(
        participantsSheetBuilder: (_, details) => Text(
          'People: ${details.participants.single.name}',
        ),
      ),
    ));
    await tester.tap(find.byTooltip('Participants'));
    await tester.pumpAndSettle();

    expect(find.text('People: Ada'), findsOneWidget);
  });

  testWidgets('custom loading builder replaces an empty connecting view',
      (tester) async {
    final session = _FakeMeetingSession(
      connection: QriibMeetingConnection.connecting,
      participants: const [],
    );

    await tester.pumpWidget(_app(
      session,
      ui: QriibMeetingUiConfig(
        loadingBuilder: (_, __) => const Text('Connecting to brand room'),
      ),
    ));

    expect(find.text('Connecting to brand room'), findsOneWidget);
  });

  testWidgets('uses custom background and no-video builder', (tester) async {
    final session = _FakeMeetingSession();

    await tester.pumpWidget(_app(
      session,
      ui: QriibMeetingUiConfig(
        backgroundColor: Colors.purple,
        emptyVideoBuilder: (_, __) => const Text('No branded video'),
      ),
    ));

    expect(find.text('No branded video'), findsOneWidget);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      Colors.purple,
    );
  });

  testWidgets('builder errors keep the meeting session connected',
      (tester) async {
    final session = _FakeMeetingSession();

    await tester.pumpWidget(_app(
      session,
      ui: QriibMeetingUiConfig(
        controlsBuilder: (_, __) => throw StateError('bad host builder'),
      ),
    ));

    expect(find.text('Unable to render meeting controls.'), findsOneWidget);
    expect(session.leaveCalls, 0);
  });

  testWidgets('custom error builder receives neutral action errors',
      (tester) async {
    final session = _FakeMeetingSession(failMicrophone: true);

    await tester.pumpWidget(_app(
      session,
      ui: QriibMeetingUiConfig(
        errorBuilder: (_, error) =>
            Text('Branded error: ${error.error.message}'),
      ),
    ));
    await tester.tap(find.byTooltip('Mute microphone'));
    await tester.pump();

    expect(
      find.text('Branded error: Microphone is unavailable.'),
      findsOneWidget,
    );
    expect(session.leaveCalls, 0);
  });

  testWidgets('default meeting view keeps whiteboard closed by default',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: QriibMeetingView(
          session: _FakeMeetingSession(),
          roomId: 'room-1',
        ),
      ),
    );

    expect(find.byType(QriibWhiteboardView), findsNothing);
  });

  testWidgets('meeting view opens whiteboard when initialWhiteboardOpen is true',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: QriibMeetingView(
          session: _FakeMeetingSession(),
          roomId: 'room-1',
          initialWhiteboardOpen: true,
        ),
      ),
    );

    expect(find.byType(QriibWhiteboardView), findsOneWidget);
  });
}

Widget _app(
  _FakeMeetingSession session, {
  QriibMeetingUiConfig? ui,
  bool audioOnly = false,
  bool? initialWhiteboardOpen,
}) =>
    MaterialApp(
      home: QriibMeetingView(
        session: session,
        roomId: 'room-1',
        ui: ui,
        audioOnly: audioOnly,
        initialWhiteboardOpen: initialWhiteboardOpen,
      ),
    );

class _FakeMeetingSession implements QriibMeetingSession {
  _FakeMeetingSession({
    QriibMeetingConnection connection = QriibMeetingConnection.connected,
    List<QriibMeetingParticipant> participants = const [
      QriibMeetingParticipant(id: 'ada', name: 'Ada'),
    ],
    this.failMicrophone = false,
  }) : _state = QriibMeetingState(
          connection: connection,
          isCameraEnabled: true,
          isMicrophoneEnabled: true,
          participants: participants,
        );

  final QriibMeetingState _state;
  final StreamController<QriibMeetingState> _states =
      StreamController<QriibMeetingState>.broadcast();
  final List<bool> microphoneRequests = [];
  final bool failMicrophone;
  int leaveCalls = 0;

  @override
  QriibMeetingState get state => _state;

  @override
  Stream<QriibMeetingState> get states => _states.stream;

  @override
  String? get roomId => 'room-1';

  @override
  String? get localParticipantId => 'ada';

  @override
  String? get localParticipantName => 'Ada';

  @override
  Future<void> endForAll({required String roomId}) => leave();

  @override
  Future<void> leave() async {
    leaveCalls += 1;
  }

  @override
  Future<void> setCameraEnabled(bool enabled) async {}

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async {
    if (failMicrophone) {
      throw const QriibSessionException('Microphone is unavailable.');
    }
    microphoneRequests.add(enabled);
  }
}
