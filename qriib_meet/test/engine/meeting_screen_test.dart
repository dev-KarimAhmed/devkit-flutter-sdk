import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';
import '../chat/chat_test.dart' show FakeServiceTransport, configuration;

const _local =
    QriibMeetingParticipant(id: 'local', label: 'You', isLocal: true);
const _remote = QriibMeetingParticipant(
  id: 'remote',
  label: 'Presenter',
  isLocal: false,
);

Future<void> _pumpMeeting(
  WidgetTester tester,
  _FakeSession session, {
  QriibMeetingConfiguration configuration = const QriibMeetingConfiguration(),
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Center(
          child: TextButton(
            key: const Key('open-meeting'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => QriibMeetingView(
                  session: session,
                  configuration: configuration,
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(const Key('open-meeting')));
  await tester.pumpAndSettle();
}

/// Disposes the tree so the view's timers are cancelled.
Future<void> _teardown(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
}

Future<void> _openDock(WidgetTester tester) async {
  if (find.byKey(const Key('qriib-expanded-actions')).evaluate().isEmpty) {
    await tester.tap(find.byKey(const Key('qriib-dock-handle')));
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets(
      'recording stop message waits for observed stop and ignores duplicate states',
      (tester) async {
    final session = _FakeSession();
    session.stateNotifier.value = const QriibMeetingState(
        participants: [_local],
        canControlRecording: true,
        recordingStatus: QriibRecordingStatus.inactive);
    await _pumpMeeting(tester, session);
    expect(find.text('Recording stopped.'), findsNothing);
    session.stateNotifier.value = const QriibMeetingState(
        participants: [_local],
        canControlRecording: true,
        recordingStatus: QriibRecordingStatus.active);
    await tester.pump();
    await tester.tap(find.byKey(const Key('qriib-toggle-recording')));
    await tester.pumpAndSettle();
    expect(session.recordingCalls, [false]);
    expect(find.text('Recording stopped.'), findsNothing);
    // Losing known status while reconnecting is not a stop confirmation.
    session.stateNotifier.value = const QriibMeetingState(
        participants: [_local], recordingStatus: QriibRecordingStatus.unknown);
    await tester.pumpAndSettle();
    expect(find.text('Recording stopped.'), findsNothing);
    session.stateNotifier.value = const QriibMeetingState(
        participants: [_local], recordingStatus: QriibRecordingStatus.inactive);
    await tester.pumpAndSettle();
    expect(find.text('Recording stopped.'), findsOneWidget);
    ScaffoldMessenger.of(tester.element(find.text('Recording stopped.')))
        .removeCurrentSnackBar();
    await tester.pumpAndSettle();
    session.stateNotifier.value = const QriibMeetingState(
        participants: [_local, _remote],
        recordingStatus: QriibRecordingStatus.inactive);
    await tester.pumpAndSettle();
    expect(find.text('Recording stopped.'), findsNothing);
    await _teardown(tester);
  });

  for (final enabled in [true, false]) {
    testWidgets('recording stopped notification customization: $enabled',
        (tester) async {
      final session = _FakeSession();
      session.stateNotifier.value = const QriibMeetingState(
          participants: [_local], recordingStatus: QriibRecordingStatus.active);
      await _pumpMeeting(tester, session,
          configuration: QriibMeetingConfiguration(
              showRecordingStoppedMessage: enabled,
              texts: const QriibMeetingTexts(
                  recordingStopped: 'تم إيقاف التسجيل.')));
      session.stateNotifier.value = const QriibMeetingState(
          participants: [_local],
          recordingStatus: QriibRecordingStatus.inactive);
      await tester.pumpAndSettle();
      expect(find.text('تم إيقاف التسجيل.'),
          enabled ? findsOneWidget : findsNothing);
      await _teardown(tester);
    });
  }

  testWidgets(
      'disconnect does not show a stale recording stop message on the previous route',
      (tester) async {
    final session = _FakeSession();
    session.stateNotifier.value = const QriibMeetingState(
        participants: [_local], recordingStatus: QriibRecordingStatus.active);
    await _pumpMeeting(tester, session);
    session.stateNotifier.value = const QriibMeetingState(
        participants: [_local],
        recordingStatus: QriibRecordingStatus.inactive,
        isDisconnected: true);
    await tester.pumpAndSettle();
    expect(find.byType(QriibMeetingView), findsNothing);
    expect(find.text('Recording stopped.'), findsNothing);
    expect(tester.takeException(), isNull);
    await _teardown(tester);
  });

  testWidgets(
      'default recording is visible but disabled without recording access',
      (tester) async {
    final session = _FakeSession();
    await _pumpMeeting(tester, session);
    expect(find.byKey(const Key('qriib-toggle-recording')), findsOneWidget);
    expect(find.byTooltip('Recording is not available in this meeting'),
        findsOneWidget);
    await tester.tap(find.byKey(const Key('qriib-toggle-recording')));
    await tester.pump();
    expect(session.recordingCalls, isEmpty);
    await _teardown(tester);
  });

  testWidgets(
      'recording visibility, placement and custom button keep SDK actions',
      (tester) async {
    final session = _FakeSession();
    session.stateNotifier.value = const QriibMeetingState(
        participants: [_local], canControlRecording: true);
    await _pumpMeeting(tester, session,
        configuration:
            const QriibMeetingConfiguration(showRecordingControl: false));
    expect(find.byKey(const Key('qriib-toggle-recording')), findsNothing);
    await _teardown(tester);
    await _pumpMeeting(tester, session,
        configuration: QriibMeetingConfiguration(
            ui: const QriibMeetingUi(primaryControls: [
              QriibMeetingControl.microphone,
              QriibMeetingControl.leave
            ], secondaryControls: [
              QriibMeetingControl.recording
            ]),
            texts: const QriibMeetingTexts(record: 'Capture meeting'),
            controlBuilder: (context, action, child) =>
                action.id == QriibMeetingControl.recording
                    ? IconButton(
                        tooltip: action.label,
                        onPressed: action.onPressed,
                        icon: const Icon(Icons.save))
                    : child));
    expect(find.byTooltip('Capture meeting'), findsNothing);
    expect(session.recordingCalls, isEmpty);
    await _openDock(tester);
    await tester.tap(find.byTooltip('Capture meeting'));
    await tester.pump();
    expect(session.recordingCalls, [true]);
    await _teardown(tester);
  });

  testWidgets('server disconnect dismisses an open meeting sheet and its route',
      (tester) async {
    final session = _FakeSession();
    await _pumpMeeting(tester, session);
    await tester.tap(find.byKey(const Key('qriib-participants-badge')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('qriib-participants-sheet')), findsOneWidget);
    session.stateNotifier.value =
        const QriibMeetingState(participants: [_local], isDisconnected: true);
    await tester.pumpAndSettle();
    expect(find.byType(QriibMeetingView), findsNothing);
    expect(find.byKey(const Key('qriib-participants-sheet')), findsNothing);
    expect(session.leaveCalls, 1);
    await _teardown(tester);
  });

  testWidgets(
      'configured chat opens and a remote disconnect closes the meeting and chat',
      (tester) async {
    final transport = FakeServiceTransport();
    final chat = QriibChatClient(
        configuration: configuration(), transportFactory: (_, __) => transport);
    final session = _ChatSession(chat);
    await chat.connect();
    await _pumpMeeting(tester, session);
    await tester.tap(find.byKey(const Key('qriib-open-chat')));
    await tester.pumpAndSettle();
    expect(find.byType(QriibChatView), findsOneWidget);
    session.stateNotifier.value =
        const QriibMeetingState(participants: [_local], isDisconnected: true);
    await tester.pumpAndSettle();
    expect(find.byType(QriibMeetingView), findsNothing);
    expect(find.byType(QriibChatView), findsNothing);
    expect(transport.disposed, isTrue);
    expect(session.leaveCalls, 1);
    await _teardown(tester);
  });
  testWidgets('missing chat credentials hide the action and open no transport',
      (tester) async {
    var token = '   ';
    var transports = 0;
    final transport = FakeServiceTransport();
    final chat = QriibChatClient(
      configuration: configuration(provider: () async => token),
      transportFactory: (_, __) {
        transports++;
        return transport;
      },
    );
    final session = _ChatSession(chat);
    await _pumpMeeting(tester, session);
    final action = find.byKey(const Key('qriib-open-chat'));
    expect(action, findsNothing);
    await expectLater(chat.connect(), throwsA(isA<QriibServiceException>()));
    await tester.pump();
    expect(action, findsNothing);
    expect(find.byType(QriibChatView), findsNothing);
    expect(transports, 0);

    token = 'test-chat-credential';
    await chat.connect();
    await tester.pumpAndSettle();
    expect(transports, 1);
    await tester.tap(action);
    await tester.pumpAndSettle();
    transport.receive('disconnect');
    await tester.pump();
    expect(find.byType(QriibChatView), findsOneWidget);
    expect(find.text(const QriibMeetingTexts().chatDisconnected),
        findsOneWidget);
    await _teardown(tester);
    await session.leave();
  });

  testWidgets('foreground theme colors apply to controls and sheets',
      (tester) async {
    expect(const QriibMeetingTheme().foregroundColor, Colors.white);
    expect(const QriibMeetingTheme().secondaryForegroundColor, Colors.white70);
    final session = _FakeSession();
    await _pumpMeeting(tester, session,
        configuration: const QriibMeetingConfiguration(
          theme: QriibMeetingTheme(
            foregroundColor: Colors.black,
            secondaryForegroundColor: Colors.blueGrey,
          ),
        ));
    final mute = tester
        .widget<Icon>(find.byIcon(const QriibMeetingTheme().microphoneOnIcon));
    expect(mute.color, Colors.black);
    await tester.tap(find.byKey(const Key('qriib-leave-meeting')));
    await tester.pumpAndSettle();
    final message = tester
        .widget<Text>(find.text('You can rejoin later using the same link.'));
    expect(message.style?.color, Colors.blueGrey);
    final cancel = tester.widget<Text>(find.text('Cancel'));
    expect(cancel.style?.color, Colors.black);
    await _teardown(tester);
  });

  testWidgets('custom text appears in controls and sheets', (tester) async {
    final session = _FakeSession();
    await _pumpMeeting(tester, session,
        configuration: const QriibMeetingConfiguration(
          texts: QriibMeetingTexts(
            mute: 'Silence',
            participants: 'Attendees',
            leave: 'Exit',
            leaveMeetingTitle: 'Exit now?',
            cancel: 'Stay',
          ),
        ));
    expect(find.byTooltip('Silence'), findsOneWidget);
    await tester.tap(find.byKey(const Key('qriib-participants-badge')));
    await tester.pumpAndSettle();
    expect(find.text('Attendees (1)'), findsOneWidget);
    Navigator.of(
            tester.element(find.byKey(const Key('qriib-participants-sheet'))))
        .pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('qriib-leave-meeting')));
    await tester.pumpAndSettle();
    expect(find.text('Exit now?'), findsOneWidget);
    expect(find.text('Stay'), findsOneWidget);
    await _teardown(tester);
  });

  testWidgets('default view delegates camera, microphone and share controls',
      (tester) async {
    final session = _FakeSession();
    await _pumpMeeting(tester, session);

    await tester.tap(find.byKey(const Key('qriib-toggle-camera')));
    await tester.tap(find.byKey(const Key('qriib-toggle-microphone')));
    await _openDock(tester);
    await tester.tap(find.byKey(const Key('qriib-toggle-screen-share')));

    expect(session.cameraCalls, <bool>[false]);
    expect(session.microphoneCalls, <bool>[false]);
    expect(session.screenShareCalls, <bool>[true]);
    expect(find.byKey(const Key('qriib-meeting-top-bar')), findsOneWidget);
    expect(find.byKey(const Key('qriib-meeting-controls')), findsOneWidget);
    expect(find.byKey(const Key('qriib-meeting-timer')), findsOneWidget);
    await _teardown(tester);
  });

  testWidgets('recording failure shows configured safe message',
      (tester) async {
    final session = _FakeSession()..failRecording = true;
    session.stateNotifier.value = const QriibMeetingState(
      participants: [_local],
      canControlRecording: true,
    );
    await _pumpMeeting(tester, session,
        configuration: const QriibMeetingConfiguration(
          texts: QriibMeetingTexts(recordingError: 'Check status first'),
        ));
    await tester.tap(find.byKey(const Key('qriib-toggle-recording')));
    await tester.pump();
    expect(find.text('Check status first'), findsOneWidget);
    expect(find.textContaining('sensitive server details'), findsNothing);
    expect(tester.takeException(), isNull);
    await _teardown(tester);
  });

  testWidgets('recording status tooltip and pending action are configurable',
      (tester) async {
    final session = _FakeSession();
    session.stateNotifier.value = const QriibMeetingState(
      participants: [_local],
      canControlRecording: true,
      recordingAwaitingConfirmation: true,
    );
    await _pumpMeeting(tester, session,
        configuration: const QriibMeetingConfiguration(
          texts: QriibMeetingTexts(
            recordingAwaitingConfirmation: 'Awaiting status',
            recordingOutcomeUnconfirmed: 'Status uncertain',
          ),
        ));
    expect(find.byTooltip('Awaiting status'), findsOneWidget);
    await tester.tap(find.byKey(const Key('qriib-toggle-recording')));
    expect(session.recordingCalls, isEmpty);
    session.stateNotifier.value = const QriibMeetingState(
      participants: [_local],
      canControlRecording: true,
      recordingOutcomeUnconfirmed: true,
      isRecording: true,
    );
    await tester.pump();
    expect(find.byTooltip('Status uncertain'), findsOneWidget);
    expect(find.byTooltip('Stop Recording'), findsNothing);
    await tester.tap(find.byKey(const Key('qriib-toggle-recording')));
    expect(session.recordingCalls, isEmpty);
    session.stateNotifier.value = const QriibMeetingState(
      participants: [_local],
      canControlRecording: true,
      recordingStatus: QriibRecordingStatus.active,
    );
    await tester.pump();
    expect(find.byTooltip('Stop Recording'), findsOneWidget);
    await tester.tap(find.byKey(const Key('qriib-toggle-recording')));
    expect(session.recordingCalls, [false]);
    await _teardown(tester);
  });

  testWidgets('observed active recording can be stopped on join',
      (tester) async {
    final session = _FakeSession();
    session.stateNotifier.value = const QriibMeetingState(
      participants: [_local],
      canControlRecording: true,
      recordingStatus: QriibRecordingStatus.active,
    );
    await _pumpMeeting(tester, session);
    expect(find.byTooltip('Stop Recording'), findsOneWidget);
    await tester.tap(find.byKey(const Key('qriib-toggle-recording')));
    expect(session.recordingCalls, [false]);
    await _teardown(tester);
  });

  testWidgets('shows and delegates the recording control when available',
      (tester) async {
    final session = _FakeSession();
    session.stateNotifier.value = const QriibMeetingState(
      participants: [_local],
      canControlRecording: true,
    );
    await _pumpMeeting(tester, session);

    expect(find.byKey(const Key('qriib-toggle-recording')), findsOneWidget);
    await tester.tap(find.byKey(const Key('qriib-toggle-recording')));

    expect(session.recordingCalls, <bool>[true]);
    session.stateNotifier.value = const QriibMeetingState(
      participants: [_local],
      canControlRecording: true,
      isRecording: true,
    );
    await tester.pump();
    expect(find.byTooltip('Stop Recording'), findsOneWidget);
    await tester.tap(find.byKey(const Key('qriib-toggle-recording')));
    expect(session.recordingCalls, <bool>[true, false]);
    session.stateNotifier.value = const QriibMeetingState(
      participants: [_local],
      canControlRecording: true,
    );
    await tester.pump();
    expect(find.byTooltip('Record'), findsOneWidget);
    await _teardown(tester);
  });

  testWidgets('uses supplied participant and controls builders',
      (tester) async {
    final session = _FakeSession();
    await _pumpMeeting(
      tester,
      session,
      configuration: QriibMeetingConfiguration(
        participantBuilder: (_, participant, __, ___) =>
            Text('tile:${participant.label}'),
        controlsBuilder: (_, __, ___) => const Text('custom controls'),
      ),
    );

    expect(find.text('tile:You'), findsOneWidget);
    expect(find.text('custom controls'), findsOneWidget);
    await _teardown(tester);
  });

  testWidgets('leave callback can cancel the default leave action',
      (tester) async {
    final session = _FakeSession();
    await _pumpMeeting(
      tester,
      session,
      configuration: QriibMeetingConfiguration(
        onLeaveRequested: (_) async => false,
      ),
    );

    await tester.tap(find.byKey(const Key('qriib-leave-meeting')));
    await tester.pump();

    expect(session.leaveCalls, 0);
    await _teardown(tester);
  });

  testWidgets('defaults mirror a standard conferencing toolbar',
      (tester) async {
    final session = _FakeSession(participants: const [_local, _remote]);
    await _pumpMeeting(tester, session);

    expect(find.byKey(const Key('qriib-toggle-microphone')), findsOneWidget);
    expect(find.byKey(const Key('qriib-toggle-camera')), findsOneWidget);
    expect(find.byKey(const Key('qriib-toggle-screen-share')), findsNothing);
    expect(find.byKey(const Key('qriib-open-chat')), findsNothing);
    expect(find.byKey(const Key('qriib-raise-hand')), findsOneWidget);
    expect(find.byKey(const Key('qriib-participants-badge')), findsOneWidget);
    expect(find.byKey(const Key('qriib-meeting-timer')), findsOneWidget);
    expect(find.byTooltip('Leave'), findsOneWidget);
    expect(find.byKey(const Key('qriib-toggle-view-mode')), findsNothing);

    // Leaving asks first.
    await tester.tap(find.byKey(const Key('qriib-leave-meeting')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('qriib-leave-sheet')), findsOneWidget);
    await tester.tap(find.byKey(const Key('qriib-cancel-leave')));
    await tester.pumpAndSettle();
    expect(session.leaveCalls, 0);
    await _teardown(tester);
  });

  testWidgets('hiding the top bar moves leave into the bottom bar',
      (tester) async {
    final session = _FakeSession();
    await _pumpMeeting(
      tester,
      session,
      configuration: const QriibMeetingConfiguration(
        showTopBar: false,
        confirmLeave: false,
      ),
    );

    expect(find.byKey(const Key('qriib-meeting-top-bar')), findsNothing);
    await tester.tap(find.byKey(const Key('qriib-leave-meeting')));
    await tester.pumpAndSettle();
    expect(session.leaveCalls, 1);
    await _teardown(tester);
  });

  testWidgets('a full control bar fits a narrow phone without overflowing',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final session = _FakeSession();
    session.stateNotifier.value = const QriibMeetingState(
      participants: [_local],
      canSwitchCameraPosition: true,
      canToggleSpeakerphone: true,
    );
    await _pumpMeeting(tester, session);

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('qriib-leave-meeting')), findsOneWidget);
    await _teardown(tester);
  });

  testWidgets('leave asks for confirmation when enabled and leaves on confirm',
      (tester) async {
    final session = _FakeSession();
    await _pumpMeeting(tester, session);

    await tester.tap(find.byKey(const Key('qriib-leave-meeting')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('qriib-leave-sheet')), findsOneWidget);

    await tester.tap(find.byKey(const Key('qriib-cancel-leave')));
    await tester.pumpAndSettle();
    expect(session.leaveCalls, 0);

    await tester.tap(find.byKey(const Key('qriib-leave-meeting')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('qriib-confirm-leave')));
    await tester.pumpAndSettle();

    expect(session.leaveCalls, 1);
    expect(find.byType(QriibMeetingView), findsNothing);
    await _teardown(tester);
  });

  testWidgets('switch camera control only shows when supported and delegates',
      (tester) async {
    final session = _FakeSession();
    await _pumpMeeting(tester, session);
    expect(find.byKey(const Key('qriib-switch-camera')), findsNothing);

    session.stateNotifier.value = const QriibMeetingState(
      participants: [_local],
      canSwitchCameraPosition: true,
    );
    await tester.pump();

    await _openDock(tester);
    await tester.tap(find.byKey(const Key('qriib-switch-camera')));

    expect(session.switchCameraCalls, 1);
    await _teardown(tester);
  });

  testWidgets('speaker view stages the remote and shows a self-view',
      (tester) async {
    final session = _FakeSession(participants: const [_local, _remote]);
    await _pumpMeeting(tester, session);

    expect(find.byKey(const Key('qriib-speaker-view')), findsOneWidget);
    expect(find.byKey(const Key('qriib-stage-remote')), findsOneWidget);
    expect(find.byKey(const Key('qriib-self-view')), findsOneWidget);
    expect(find.byKey(const Key('qriib-local-participant')), findsOneWidget);
    await _teardown(tester);
  });

  testWidgets('top bar toggles between speaker and gallery views',
      (tester) async {
    final session = _FakeSession(participants: const [_local, _remote]);
    await _pumpMeeting(
      tester,
      session,
      configuration: const QriibMeetingConfiguration(showViewModeToggle: true),
    );

    await _openDock(tester);
    await tester.tap(find.byKey(const Key('qriib-toggle-view-mode')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('qriib-remote-participant-remote')),
        findsOneWidget);
    expect(find.byKey(const Key('qriib-stage-remote')), findsNothing);
    await _teardown(tester);
  });

  testWidgets('gallery view spotlights the screen sharer with a filmstrip',
      (tester) async {
    final session = _FakeSession(
      participants: const [
        _local,
        QriibMeetingParticipant(
          id: 'remote',
          label: 'Presenter',
          isLocal: false,
          isScreenSharing: true,
        ),
      ],
    );
    await _pumpMeeting(
      tester,
      session,
      configuration: const QriibMeetingConfiguration(
        initialViewMode: QriibMeetingViewMode.gallery,
      ),
    );

    expect(
        find.byKey(const Key('qriib-screen-share-spotlight')), findsOneWidget);
    expect(
        find.byKey(const Key('qriib-screen-share-filmstrip')), findsOneWidget);
    expect(find.byKey(const Key('qriib-local-participant')), findsOneWidget);
    await _teardown(tester);
  });

  testWidgets('tiles show mic-muted badge, camera-off avatar and quality',
      (tester) async {
    final session = _FakeSession(
      participants: const [
        QriibMeetingParticipant(
          id: 'remote',
          label: 'Presenter',
          isLocal: false,
          isMicrophoneEnabled: false,
          isCameraEnabled: false,
          connectionQuality: QriibConnectionQuality.poor,
        ),
      ],
    );
    await _pumpMeeting(tester, session);

    expect(find.byKey(const Key('qriib-mic-muted-badge')), findsOneWidget);
    expect(find.byKey(const Key('qriib-connection-quality')), findsOneWidget);
    expect(find.text('P'), findsOneWidget);
    await _teardown(tester);
  });

  testWidgets('participants badge opens a sheet listing everyone',
      (tester) async {
    final session = _FakeSession(participants: const [_local, _remote]);
    await _pumpMeeting(
      tester,
      session,
      configuration:
          const QriibMeetingConfiguration(showParticipantsList: true),
    );

    await tester.tap(find.byKey(const Key('qriib-participants-badge')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('qriib-participants-sheet')), findsOneWidget);
    expect(
        find.byKey(const Key('qriib-participant-row-local')), findsOneWidget);
    expect(
        find.byKey(const Key('qriib-participant-row-remote')), findsOneWidget);
    await _teardown(tester);
  });

  testWidgets('controls auto-hide and come back on tap', (tester) async {
    final session = _FakeSession();
    await _pumpMeeting(
      tester,
      session,
      configuration: const QriibMeetingConfiguration(
        controlsAutoHideDelay: Duration(seconds: 1),
      ),
    );

    Offset controlsOffset() =>
        tester.getTopLeft(find.byKey(const Key('qriib-meeting-controls')));
    double stageHeight() =>
        tester.getSize(find.byKey(const Key('qriib-stage-local'))).height;
    final visibleOffset = controlsOffset();
    final stageWithChrome = stageHeight();

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(controlsOffset().dy, greaterThan(visibleOffset.dy));
    // The video grows into the space the bars vacated.
    expect(stageHeight(), greaterThan(stageWithChrome));

    await tester.tap(find.byKey(const Key('qriib-stage-local')));
    await tester.pumpAndSettle();
    expect(controlsOffset(), visibleOffset);
    await _teardown(tester);
  });

  testWidgets('automatically pops route when session becomes disconnected',
      (tester) async {
    final session = _FakeSession();
    await _pumpMeeting(tester, session);

    expect(find.byType(QriibMeetingView), findsOneWidget);

    session.stateNotifier.value = const QriibMeetingState(
      participants: [_local],
      isDisconnected: true,
    );
    await tester.pumpAndSettle();

    expect(find.byType(QriibMeetingView), findsNothing);
    expect(session.leaveCalls, 1,
        reason:
            'Remote disconnection must also release the session resources.');
    await _teardown(tester);
  });

  testWidgets('system back navigation triggers leave confirmation',
      (tester) async {
    final session = _FakeSession();
    await _pumpMeeting(tester, session);

    // Simulate back button via didPopRoute on Navigator
    final dynamic widgetsAppState = tester.state(find.byType(WidgetsApp));
    await widgetsAppState.didPopRoute();
    await tester.pumpAndSettle();

    // Leave confirmation sheet should be visible
    expect(find.byKey(const Key('qriib-leave-sheet')), findsOneWidget);
    await _teardown(tester);
  });
}

class _ChatSession extends _FakeSession implements QriibMeetingServices {
  _ChatSession(this.chat);
  @override
  final QriibChatClient chat;
  @override
  QriibPollsClient? get polls => null;
  @override
  Stream<QriibMeetingEvent> get events => chat.events;
  @override
  void renewToken() {}
  @override
  void sendToolMessage(QriibToolMessageType type, String message,
      {List<String> sendTo = const []}) {}
  @override
  Future<void> leave() async {
    chat.dispose();
    await super.leave();
  }
}

class _FakeSession implements QriibMeetingSession {
  _FakeSession({
    List<QriibMeetingParticipant> participants = const [_local],
  }) : stateNotifier =
            ValueNotifier(QriibMeetingState(participants: participants));

  final ValueNotifier<QriibMeetingState> stateNotifier;
  final cameraCalls = <bool>[];
  final microphoneCalls = <bool>[];
  final screenShareCalls = <bool>[];
  final recordingCalls = <bool>[];
  bool failRecording = false;
  int switchCameraCalls = 0;
  int leaveCalls = 0;

  @override
  ValueListenable<QriibMeetingState> get state => stateNotifier;

  @override
  Future<void> leave() async => leaveCalls++;

  @override
  Future<void> setCameraEnabled(bool enabled) async => cameraCalls.add(enabled);

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async =>
      microphoneCalls.add(enabled);

  @override
  Future<void> setScreenShareEnabled(bool enabled) async =>
      screenShareCalls.add(enabled);

  @override
  Future<void> setRecordingEnabled(bool enabled) async {
    recordingCalls.add(enabled);
    if (failRecording) throw Exception('sensitive server details');
  }

  @override
  Future<void> switchCamera() async => switchCameraCalls++;

  @override
  Future<void> selectAudioInput(QriibAudioDevice device) async {}

  @override
  Future<void> selectAudioOutput(QriibAudioDevice device) async {}

  @override
  Future<void> setSpeakerphoneOn(bool enabled) async {}

  @override
  Widget videoViewFor(QriibMeetingParticipant participant) =>
      const ColoredBox(color: Colors.black);
}
