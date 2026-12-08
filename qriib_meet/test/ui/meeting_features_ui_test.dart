import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';
import 'meeting_tool_ui_test.dart' show PreviewSession, pumpPreview;
import '../meetings/meeting_features_test.dart' show person, expectCommand;
import '../chat/chat_test.dart' show FakeServiceTransport, configuration;

class FeaturePreview extends PreviewSession
    implements QriibMeetingFeatureServices {
  final commands = <(int, Map<int, Object>)>[];
  final cameraChanges = <bool>[];
  @override
  Future<void> setCameraEnabled(bool enabled) async =>
      cameraChanges.add(enabled);
  FeaturePreview(
      {QriibMeetingFeatures config = const QriibMeetingFeatures(
          persistSettings: false, pictureInPicture: false)}) {
    features = QriibMeetingFeatureController(
        configuration: config,
        localUserId: 'me',
        roomId: 'r',
        roomSid: 's',
        events: const Stream.empty(),
        sendCommand: (frame, fields) => commands.add((frame, fields)),
        sendMessage: (_, __) {},
        toolToken: () => null);
    features.seed([
      person('me', 'host'),
      person('guest', 'attendee'),
      QriibMeetingEvent(QriibEventChannel.renewal, 'connected')
    ]);
    systemSession = QriibSystemSessionCoordinator(
        microphoneEnabled: true,
        cameraEnabled: false,
        microphone: (_) async {},
        camera: (_) async {},
        playback: (_) async {},
        stopShare: () async {},
        leave: leave,
        allowed: (_) => true);
  }
  @override
  late final QriibMeetingFeatureController features;
  @override
  late final QriibSystemSessionCoordinator systemSession;
}

class DisposingFeaturePreview extends FeaturePreview {
  bool closed = false;
  @override
  Future<void> leave() async {
    if (closed) return;
    closed = true;
    leaves++;
    features.dispose();
    systemSession.dispose();
    (state as ValueNotifier<QriibMeetingState>).dispose();
    handState.dispose();
  }
}

void main() {
  testWidgets(
      'disconnect disposes a session safely with nested tools and an input dialog',
      (tester) async {
    final session = DisposingFeaturePreview();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: Builder(
              builder: (context) => TextButton(
                    onPressed: () =>
                        Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => QriibMeetingView(
                          session: session,
                          configuration: const QriibMeetingConfiguration(
                              controlsAutoHideDelay: null)),
                    )),
                    child: const Text('Join'),
                  ))),
    ));
    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('qriib-dock-handle')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('qriib-meeting-tools')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Participants').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsOneWidget);
    (session.state as ValueNotifier<QriibMeetingState>).value =
        const QriibMeetingState(participants: [], isDisconnected: true);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Join'), findsOneWidget);
    expect(find.byType(QriibMeetingToolsPanel), findsNothing);
    expect(session.leaves, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'confirmed leave detaches meeting listeners before session disposal',
      (tester) async {
    final session = DisposingFeaturePreview();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: Builder(
              builder: (context) => TextButton(
                    onPressed: () =>
                        Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => QriibMeetingView(
                          session: session,
                          configuration: const QriibMeetingConfiguration(
                              controlsAutoHideDelay: null)),
                    )),
                    child: const Text('Join'),
                  ))),
    ));
    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('qriib-leave-meeting')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('qriib-confirm-leave')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Join'), findsOneWidget);
    expect(session.leaves, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'tools sheet survives removal of its opening widget and a metrics change',
      (tester) async {
    final session = FeaturePreview();
    final showOpener = ValueNotifier(true);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ValueListenableBuilder<bool>(
      valueListenable: showOpener,
      builder: (_, show, __) => show
          ? Theme(
              data: ThemeData.dark(),
              child: Builder(
                  builder: (context) => TextButton(
                      onPressed: () => showQriibMeetingTools(
                          context, session, session.features),
                      child: const Text('Open tools'))))
          : const SizedBox(),
    ))));
    await tester.tap(find.text('Open tools'));
    await tester.pumpAndSettle();
    showOpener.value = false;
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1000, 700);
    addTearDown(tester.view.resetPhysicalSize);
    ModalRoute.of(tester.element(find.text('Meeting tools')))!
        .changedExternalState();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    showOpener.dispose();
    session.features.dispose();
    session.systemSession.dispose();
  });

  Future<void> panel(
      WidgetTester tester, FeaturePreview session, String title) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: QriibMeetingToolsPanel(
                session: session,
                controller: session.features,
                panel: title))));
    await tester.pumpAndSettle();
    addTearDown(() {
      session.features.dispose();
      session.systemSession.dispose();
    });
  }

  testWidgets('permission controls follow observed locks and role changes',
      (tester) async {
    final session = FeaturePreview();
    await panel(tester, session, 'Permissions:guest');
    expect(find.text('Permissions:guest'), findsNothing);
    expect(find.text('Permissions'), findsOneWidget);
    await tester.tap(find.byTooltip('Lock').first);
    await tester.pumpAndSettle();
    expect(session.commands.single.$1, 10);
    expect(find.text('Locked'), findsNothing);
    session.features
        .receive(person('guest', 'attendee', locks: {'lock_microphone': true}));
    await tester.pump();
    expect(find.text('Locked'), findsOneWidget);
    session.features.receive(person('me', 'attendee'));
    await tester.pump();
    expect(
        tester
            .widget<IconButton>(find
                .byWidgetPredicate((widget) =>
                    widget is IconButton && widget.tooltip == 'Unlock')
                .first)
            .onPressed,
        isNull);
  });

  testWidgets(
      'waiting-room approval is sent without removing the pending participant',
      (tester) async {
    final session = FeaturePreview();
    session.features.receive(person('waiting', 'attendee', waiting: true));
    await panel(tester, session, 'Waiting room');
    await tester.tap(find.text('waiting'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();
    expectCommand(session.commands.single, 8, {1: 'r', 2: 'waiting'});
    expect(session.features.participants.last.waiting, true);
    session.features.receive(person('waiting', 'attendee'));
    await tester.pumpAndSettle();
    expect(find.text('waiting'), findsNothing);
  });

  testWidgets('share link rejects unsafe input and sends a valid URL',
      (tester) async {
    final session = FeaturePreview();
    await panel(tester, session, 'Meeting tools');
    await tester.tap(find.text('Share link'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'javascript:alert(1)');
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(session.commands, isEmpty);
    expect(find.text('Action unavailable or rejected.'), findsOneWidget);
    await tester.tap(find.text('Share link'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextFormField), 'https://example.com/slides');
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expectCommand(session.commands.single, 7,
        {1: 0, 2: 'https://example.com/slides', 4: 'r', 5: 'me'});
  });

  testWidgets('end-for-all requires confirmation and disconnect disables it',
      (tester) async {
    final session = FeaturePreview();
    await panel(tester, session, 'Meeting tools');
    await tester.ensureVisible(find.text('End meeting for everyone'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('End meeting for everyone'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(session.commands, isEmpty);
    await tester.tap(find.text('End meeting for everyone'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expectCommand(session.commands.single, 4, {1: 'r'});
    session.features.receive(
        QriibMeetingEvent(QriibEventChannel.media, 'RoomReconnectingEvent'));
    await tester.pump();
    final tile = find.ancestor(
        of: find.text('End meeting for everyone'),
        matching: find.byType(ListTile));
    expect(tester.widget<ListTile>(tile).enabled, false);
  });

  testWidgets('settings switches and Arabic labels update immediately',
      (tester) async {
    final session = FeaturePreview();
    await panel(tester, session, 'Settings');
    await tester.tap(find.text('Join muted next time'));
    await tester.pump();
    expect(session.features.joinMuted, true);
    await tester.tap(find.text('Chat previews'));
    await tester.pump();
    expect(session.features.chatPreviews, false);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية').last);
    await tester.pumpAndSettle();
    expect(session.features.language, 'ar');
    expect(find.text('الإعدادات'), findsOneWidget);
  });

  testWidgets('subtitles toggle and history use received captions',
      (tester) async {
    final session = FeaturePreview();
    session.features.receive(QriibToolMessageEvent(
        typeCode: 16,
        message: '{"type":"final","from":"Sara","result":{"en":"Hello"}}'));
    await panel(tester, session, 'Subtitles');
    expect(find.text('Hello'), findsOneWidget);
    await tester.tap(find.text('Show captions'));
    await tester.pump();
    expect(session.features.captionsVisible, true);
  });

  testWidgets('livestream is unavailable without a configured service',
      (tester) async {
    final session = FeaturePreview();
    await panel(tester, session, 'Livestream');
    expect(find.text('Service unavailable'), findsOneWidget);
    final tile =
        find.ancestor(of: find.text('Start'), matching: find.byType(ListTile));
    expect(tester.widget<ListTile>(tile).onTap, isNull);
  });

  testWidgets(
      'car mode disables camera and closes tools to show the audio stage',
      (tester) async {
    final session = FeaturePreview();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => QriibFeatureStage(
                    controller: session.features,
                    session: session,
                    child: TextButton(
                        onPressed: () => showQriibMeetingTools(
                            context, session, session.features),
                        child: const Text('Tools')))))));
    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Car mode'));
    await tester.tap(find.text('Car mode'));
    await tester.pumpAndSettle();
    expect(session.cameraChanges, [false]);
    expect(find.text('Meeting tools'), findsNothing);
    expect(find.text('Audio only'), findsOneWidget);
    await tester.tap(find.text('Exit car mode'));
    await tester.pumpAndSettle();
    expect(session.cameraChanges, [false]);
    expect(find.text('Tools'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    session.features.dispose();
    session.systemSession.dispose();
  });

  testWidgets('tools exposed in default expanded dock, excluded UIs absent',
      (tester) async {
    final session = FeaturePreview();
    await pumpPreview(tester, session);
    await tester.tap(find.byKey(const Key('qriib-dock-handle')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('qriib-meeting-tools')));
    await tester.pumpAndSettle();
    expect(find.text('Meeting tools'), findsWidgets);
    expect(find.text('Participants'), findsWidgets);
    expect(find.text('Polls'), findsNothing);
    expect(find.text('Whiteboard'), findsNothing);
    expect(find.text('Shared Notepad'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    session.features.dispose();
    session.systemSession.dispose();
  });
  testWidgets('feature panel replacement receives default panel and controller',
      (tester) async {
    String? requested;
    final session = FeaturePreview(
        config: QriibMeetingFeatures(
            persistSettings: false,
            pictureInPicture: false,
            panelBuilder: (context, panel, controller, child) {
              requested = panel;
              return const Center(child: Text('Custom tools'));
            }));
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () => showQriibMeetingTools(
                        context, session, session.features),
                    child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(requested, 'Meeting tools');
    expect(find.text('Custom tools'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    session.features.dispose();
    session.systemSession.dispose();
  });
  testWidgets('waiting room replaces media and Arabic changes labels',
      (tester) async {
    final session = FeaturePreview();
    session.features.receive(person('me', 'attendee', waiting: true));
    session.features.updateSettings(language: 'ar');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: QriibFeatureStage(
                controller: session.features,
                session: session,
                child: const Text('Media stage')))));
    expect(find.text('Media stage'), findsNothing);
    expect(find.text('في انتظار موافقة المضيف'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    session.features.dispose();
    session.systemSession.dispose();
  });
  test('chat API enforces private/file/message locks outside the default UI',
      () async {
    final transport = FakeServiceTransport();
    final client = QriibChatClient(
        configuration: configuration(), transportFactory: (_, __) => transport);
    await client.connect();
    client.isLocked = (service) => service == 'privateChat';
    expect(() => client.sendMessage(content: 'private', targetId: 'other'),
        throwsA(isA<QriibServiceException>()));
    client.sendMessage(content: 'public');
    expect(transport.sent.where((m) => m.$1 == 'send-message').length, 1);
    client.isLocked = (service) => service == 'sendChatMsg';
    expect(() => client.sendMessage(content: 'blocked'),
        throwsA(isA<QriibServiceException>()));
    client.dispose();
  });
}
