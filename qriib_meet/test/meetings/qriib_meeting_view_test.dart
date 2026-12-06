import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

void main() {
  testWidgets('language switches in place without leaving the meeting',
      (tester) async {
    final session = _FakeMeetingSession();
    await tester.pumpWidget(
        _app(session, ui: const QriibMeetingUiConfig(languageCode: 'en')));
    expect(find.byType(QriibVideoGrid), findsOneWidget);
    expect(find.byType(QriibParticipantTile), findsOneWidget);
    expect(find.byType(QriibMeetingToolbar), findsOneWidget);
    await tester.pumpWidget(
        _app(session, ui: const QriibMeetingUiConfig(languageCode: 'ar')));
    expect(find.text('1 مشارك'), findsOneWidget);
    expect(find.byTooltip('كتم الميكروفون'), findsOneWidget);
    expect(find.text('الكاميرا مغلقة'), findsOneWidget);
    expect(Directionality.of(tester.element(find.byType(QriibVideoGrid))),
        TextDirection.rtl);
    await tester.tap(find.byTooltip('كتم الميكروفون'));
    expect(session.microphoneRequests, [false]);
    expect(session.leaveCalls, 0);
    await tester.tap(find.byTooltip('المشاركون'));
    await tester.pumpAndSettle();
    expect(find.byType(QriibParticipantList), findsOneWidget);
    expect(find.text('المشاركون (1)'), findsOneWidget);
    Navigator.of(tester.element(find.byType(QriibParticipantList))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('مغادرة الاجتماع'));
    await tester.pumpAndSettle();
    expect(find.text('مغادرة الاجتماع؟'), findsOneWidget);
    expect(Directionality.of(tester.element(find.byType(AlertDialog))),
        TextDirection.rtl);
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(
        _app(session, ui: const QriibMeetingUiConfig(languageCode: 'en')));
    expect(find.byTooltip('Mute microphone'), findsOneWidget);
    expect(Directionality.of(tester.element(find.byType(QriibVideoGrid))),
        TextDirection.ltr);
    expect(session.leaveCalls, 0);
    await tester.pumpWidget(const SizedBox());
    await session._states.close();
  });

  testWidgets('custom labels retain priority in Arabic', (tester) async {
    final session = _FakeMeetingSession();
    await tester.pumpWidget(_app(session,
        ui: QriibMeetingUiConfig(
            languageCode: 'ar',
            controlTooltipBuilder: (control, _) => 'custom-${control.name}',
            style: const QriibMeetingStyle(
                appBar: QriibMeetingAppBarStyle(title: 'My meeting')))));
    expect(find.text('My meeting'), findsOneWidget);
    expect(find.byTooltip('custom-microphone'), findsOneWidget);
    expect(find.text('الكاميرا مغلقة'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await session._states.close();
  });

  testWidgets('renewal callback reports status transitions only',
      (tester) async {
    final session = _FakeMeetingSession();
    final statuses = <QriibToolRenewalStatus>[];
    await tester.pumpWidget(MaterialApp(
      home: QriibMeetingView(
        session: session,
        onToolRenewalStatusChanged: statuses.add,
      ),
    ));
    final state = QriibMeetingState(
      connection: QriibMeetingConnection.connected,
      isCameraEnabled: true,
      isMicrophoneEnabled: true,
      participants: const [],
      toolRenewalStatus: QriibToolRenewalStatus.connecting,
    );
    session._states.add(state);
    session._states.add(state);
    await tester.pump();
    expect(statuses, [QriibToolRenewalStatus.connecting]);
    await tester.pumpWidget(const SizedBox());
    await session._states.close();
  });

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

  testWidgets('cancelled or throwing exit builders do not disconnect',
      (tester) async {
    for (final throws in [false, true]) {
      final session = _FakeMeetingSession();
      await tester.pumpWidget(_app(
        session,
        ui: QriibMeetingUiConfig(
          leaveDialogBuilder: (_, __) async {
            if (throws) throw StateError('bad exit builder');
            return null;
          },
        ),
      ));
      await tester.tap(find.byTooltip('Leave meeting'));
      await tester.pumpAndSettle();
      expect(session.leaveCalls, 0);
      expect(session.endedRoomIds, isEmpty);
      if (throws) {
        expect(find.text('Unable to render the meeting exit confirmation.'),
            findsOneWidget);
      }
    }
  });

  for (final intent in QriibMeetingExitIntent.values) {
    testWidgets('$intent ignores duplicate exits while disconnecting',
        (tester) async {
      final pendingExit = Completer<void>();
      final session = _FakeMeetingSession(exitCompletion: pendingExit);
      var closedCalls = 0;
      await tester.pumpWidget(_app(
        session,
        onClosed: () => closedCalls++,
        ui: QriibMeetingUiConfig(leaveDialogBuilder: (_, details) async {
          expect(details.canEndForAll, isTrue);
          return intent;
        }),
      ));
      await tester.tap(find.byTooltip('Leave meeting'));
      await tester.pump();
      await tester.tap(find.byTooltip('Leave meeting'));
      await tester.pump();
      expect(
          session.leaveCalls, intent == QriibMeetingExitIntent.leave ? 1 : 0);
      expect(session.endedRoomIds,
          intent == QriibMeetingExitIntent.endForAll ? ['room-1'] : isEmpty);
      expect(closedCalls, 0);
      pendingExit.complete();
      await tester.pumpAndSettle();
      expect(closedCalls, 1);
    });
  }

  testWidgets('default exit dialog without a room id cannot end for everyone',
      (tester) async {
    final session = _FakeMeetingSession();
    await tester.pumpWidget(_app(session, roomId: null));
    await tester.tap(find.byTooltip('Leave meeting'));
    await tester.pumpAndSettle();
    expect(find.text('End for everyone'), findsNothing);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(session.leaveCalls, 0);
    expect(session.endedRoomIds, isEmpty);
  });

  testWidgets('failed exit displays an error and allows retry', (tester) async {
    final session = _FakeMeetingSession()..failExit = true;
    var closedCalls = 0;
    await tester.pumpWidget(_app(
      session,
      onClosed: () => closedCalls++,
      ui: QriibMeetingUiConfig(
        leaveDialogBuilder: (_, __) async => QriibMeetingExitIntent.leave,
      ),
    ));
    await tester.tap(find.byTooltip('Leave meeting'));
    await tester.pumpAndSettle();
    expect(find.text('Unable to leave the meeting.'), findsOneWidget);
    expect(closedCalls, 0);
    session.failExit = false;
    await tester.tap(find.byTooltip('Leave meeting'));
    await tester.pumpAndSettle();
    expect(session.leaveCalls, 2);
    expect(closedCalls, 1);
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
    expect(find.byTooltip('Whiteboard'), findsNothing);
    expect(find.byTooltip('Participants'), findsOneWidget);
    expect(find.byTooltip('Leave meeting'), findsOneWidget);
  });

  for (final audioOnly in [false, true]) {
    for (final uiOpen in [false, true]) {
      for (final override in <bool?>[null, false, true]) {
        testWidgets(
            'whiteboard precedence audioOnly=$audioOnly ui=$uiOpen override=$override',
            (tester) async {
          await tester.pumpWidget(_app(
            _FakeMeetingSession(),
            audioOnly: audioOnly,
            initialWhiteboardOpen: override,
            ui: QriibMeetingUiConfig(initialWhiteboardOpen: uiOpen),
          ));
          expect(find.byType(QriibWhiteboardView),
              (override ?? uiOpen) ? findsOneWidget : findsNothing);
        });
      }
    }

    testWidgets('whiteboard toggles open and closed audioOnly=$audioOnly',
        (tester) async {
      await tester.pumpWidget(_app(
        _FakeMeetingSession(),
        audioOnly: audioOnly,
        ui: const QriibMeetingUiConfig(showWhiteboardControl: true),
      ));
      await tester.tap(find.byTooltip('Whiteboard'));
      await tester.pump();
      expect(find.byType(QriibWhiteboardView), findsOneWidget);
      tester
          .widget<QriibWhiteboardView>(find.byType(QriibWhiteboardView))
          .onClose!();
      await tester.pump();
      expect(find.byType(QriibWhiteboardView), findsNothing);
      expect(find.byTooltip('Whiteboard'), findsOneWidget);
      expect(find.byTooltip('Turn camera off'),
          audioOnly ? findsNothing : findsOneWidget);
    });
  }

  testWidgets(
      'meeting view opens whiteboard when initialWhiteboardOpen is true',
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
  String? roomId = 'room-1',
  VoidCallback? onClosed,
  bool? initialWhiteboardOpen,
}) =>
    MaterialApp(
      home: QriibMeetingView(
        session: session,
        roomId: roomId,
        onClosed: onClosed,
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
    this.exitCompletion,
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
  final Completer<void>? exitCompletion;
  final List<String> endedRoomIds = [];
  bool failExit = false;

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
  Future<void> endForAll({required String roomId}) async {
    endedRoomIds.add(roomId);
    await exitCompletion?.future;
    if (failExit) throw StateError('exit failed');
  }

  @override
  Future<void> leave() async {
    leaveCalls += 1;
    await exitCompletion?.future;
    if (failExit) throw StateError('exit failed');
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
