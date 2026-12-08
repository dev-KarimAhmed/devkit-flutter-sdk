import 'dart:io' show File, Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';
import '../chat/chat_test.dart'
    show FakeServiceTransport, configuration, message;

class PreviewSession extends Fake
    implements
        QriibMeetingSession,
        QriibMeetingServices,
        QriibMeetingHandControls {
  PreviewSession({this.chat});
  @override
  final QriibChatClient? chat;
  @override
  QriibPollsClient? get polls => null;
  @override
  Stream<QriibMeetingEvent> get events => const Stream.empty();
  @override
  final state = ValueNotifier(const QriibMeetingState(
      cameraEnabled: false,
      microphoneEnabled: true,
      canToggleSpeakerphone: true,
      canControlRecording: true,
      participants: [
        QriibMeetingParticipant(
            id: 'local',
            label: 'Karim Ahmed',
            isLocal: true,
            isCameraEnabled: false),
        QriibMeetingParticipant(
            id: 'guest',
            label: 'Sara Hassan',
            isLocal: false,
            isCameraEnabled: false,
            isMicrophoneEnabled: false),
      ]));
  @override
  final ValueNotifier<QriibHandState> handState =
      ValueNotifier(const QriibHandState(available: true));
  int leaves = 0, micChanges = 0;
  @override
  Future<void> setHandRaised(bool raised) async {
    handState.value = QriibHandState(available: true, raised: raised);
  }

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async {
    micChanges++;
  }

  @override
  Future<void> leave() async {
    leaves++;
  }

  @override
  Widget videoViewFor(QriibMeetingParticipant participant) => const SizedBox();
}

Future<void> loadFonts() async {
  final material = FontLoader('MaterialIcons');
  material.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await material.load();
  final geist = FontLoader('packages/qriib_wiisaal/Geist');
  geist.addFont(rootBundle.load('assets/fonts/geist/Geist-Regular.ttf'));
  await geist.load();
  for (final font in [
    ('Almarai', 'almarai/Almarai-Regular.ttf'),
    ('ReadexPro', 'readexpro/ReadexPro.ttf')
  ]) {
    final loader = FontLoader('packages/qriib_wiisaal/${font.$1}');
    loader.addFont(rootBundle.load('assets/fonts/${font.$2}'));
    await loader.load();
  }
  final icons =
      FontLoader('packages/fluentui_system_icons/FluentSystemIcons-Filled');
  icons.addFont(rootBundle.load(
      'packages/fluentui_system_icons/fonts/FluentSystemIcons-Filled.ttf'));
  await icons.load();
}

Future<void> pumpPreview(WidgetTester tester, PreviewSession session,
    {Size size = const Size(390, 844),
    TextDirection direction = TextDirection.ltr,
    double textScale = 1,
    QriibMeetingConfiguration config = const QriibMeetingConfiguration(
        title: 'Design review', controlsAutoHideDelay: null)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(
      home: RepaintBoundary(
          key: const Key('capture'),
          child: MediaQuery(
              data: MediaQueryData(
                  size: size,
                  textScaler: TextScaler.linear(textScale),
                  padding: const EdgeInsets.only(top: 24, bottom: 24)),
              child: Directionality(
                  textDirection: direction,
                  child: QriibMeetingView(
                      session: session, configuration: config))))));
  // Stopwatch uses real time, unlike the widget-test scheduler. Freeze the
  // default timer fixture so slower CI hosts capture the same header.
  final timer = find.byKey(const Key('qriib-meeting-timer'));
  if (timer.evaluate().isNotEmpty) {
    final dynamic timerWidget = tester.widget(timer);
    final stopwatch = timerWidget.stopwatch as Stopwatch;
    stopwatch.stop();
    stopwatch.reset();
    await tester.pump(const Duration(seconds: 1));
  }
  await tester.pumpAndSettle();
}

// All fixtures contain text/icon glyphs. Keep Windows rasterization baselines
// separate for every view, including the default and expanded meeting dock.
String _platformGolden(String name, {bool? windows}) =>
    'goldens/${(windows ?? Platform.isWindows) ? "windows/" : ""}$name.png';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);

  test('every meeting golden has both platform baselines', () {
    for (final name in [
      'meeting_tool_default',
      'meeting_tool_expanded',
      'meeting_tool_chat',
      'meeting_tool_custom',
    ]) {
      for (final windows in [false, true]) {
        final path = 'test/ui/${_platformGolden(name, windows: windows)}';
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    }
  });

  testWidgets('narrow phones, landscape and RTL remain usable', (tester) async {
    for (final size in [const Size(320, 568), const Size(844, 390)]) {
      await pumpPreview(tester, PreviewSession(),
          size: size,
          textScale: 1.3,
          direction: TextDirection.rtl,
          config: const QriibMeetingConfiguration(
              title: 'اجتماع فريق التصميم ومراجعة الواجهة',
              controlsAutoHideDelay: null));
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('qriib-dock-handle')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('meeting-tool default layout and functional hand control',
      (tester) async {
    final session = PreviewSession();
    await pumpPreview(tester, session);
    final camera = tester.getRect(find.byKey(const Key('qriib-toggle-camera')));
    final mic =
        tester.getRect(find.byKey(const Key('qriib-toggle-microphone')));
    expect(find.byKey(const Key('qriib-open-chat')), findsNothing);
    final hand = tester.getRect(find.byKey(const Key('qriib-raise-hand')));
    final recording =
        tester.getRect(find.byKey(const Key('qriib-toggle-recording')));
    final leave = tester.getRect(find.byKey(const Key('qriib-leave-meeting')));
    expect(camera.size, const Size(56, 56));
    expect(
        camera.left < mic.left &&
            mic.left < hand.left &&
            hand.left < recording.left &&
            recording.left < leave.left,
        isTrue);
    expect(
        tester
            .getRect(find.byKey(const Key('qriib-participants-badge')))
            .bottom,
        lessThan(100));
    expect(find.text('Mute'), findsNothing,
        reason: 'Compact dock uses icon buttons with tooltips');
    await expectLater(find.byKey(const Key('capture')),
        matchesGoldenFile(_platformGolden('meeting_tool_default')));
    await tester.tap(find.byKey(const Key('qriib-raise-hand')));
    await tester.pumpAndSettle();
    expect(session.handState.value.raised, isTrue);
    expect(find.byTooltip('Lower hand'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('expanded dock retains share and recording controls',
      (tester) async {
    final session = PreviewSession();
    await pumpPreview(tester, session);
    await tester.tap(find.byKey(const Key('qriib-dock-handle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('qriib-toggle-recording')), findsOneWidget);
    expect(find.byKey(const Key('qriib-toggle-screen-share')), findsOneWidget);
    await expectLater(find.byKey(const Key('capture')),
        matchesGoldenFile(_platformGolden('meeting_tool_expanded')));
    (session.state as ValueNotifier<QriibMeetingState>).value =
        const QriibMeetingState(participants: [], canShareScreen: false);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('qriib-toggle-screen-share')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'chat uses the meeting theme and retains public/private messaging',
      (tester) async {
    final transport = FakeServiceTransport();
    final client = QriibChatClient(
        configuration: configuration(), transportFactory: (_, __) => transport);
    await client.connect();
    transport.receive('new-message', {
      ...message('1',
          user: 'guest',
          time: DateTime(2026, 1, 1, 10, 30).millisecondsSinceEpoch),
      'userName': 'Sara Hassan',
      'content': 'Shall we review the new meeting screen?'
    });
    transport.receive('new-message', {
      ...message('2',
          user: 'local',
          time: DateTime(2026, 1, 1, 10, 31).millisecondsSinceEpoch),
      'userName': 'Karim Ahmed',
      'content': 'Yes, sharing my screen now.'
    });
    final session = PreviewSession(chat: client);
    await pumpPreview(tester, session);
    await tester.tap(find.byKey(const Key('qriib-open-chat')));
    await tester.pumpAndSettle();
    await expectLater(find.byKey(const Key('capture')),
        matchesGoldenFile(_platformGolden('meeting_tool_chat')));
    // Back closes the chat panel, keeping the meeting session alive.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('qriib-chat-send')), findsNothing);
    expect(session.leaves, 0);
    await tester.pumpWidget(const SizedBox());
    client.dispose();
  });

  testWidgets(
      'developers can change theme, geometry, order and individual controls',
      (tester) async {
    final session = PreviewSession();
    await pumpPreview(tester, session,
        config: QriibMeetingConfiguration(
          title: 'Custom brand',
          controlsAutoHideDelay: null,
          theme: const QriibMeetingTheme(
              backgroundColor: Color(0xFF102F30),
              activeControlColor: Color(0xFF24D0B2),
              avatarColor: Color(0xFFE4C090),
              avatarForegroundColor: Color(0xFF473014)),
          ui: const QriibMeetingUi(
              controlSize: 48,
              tileRadius: 8,
              compactTileRadius: 8,
              showControlLabels: true,
              primaryControls: [
                QriibMeetingControl.microphone,
                QriibMeetingControl.leave
              ]),
          controlBuilder: (context, data, child) =>
              KeyedSubtree(key: Key('custom-${data.id.name}'), child: child),
          viewBuilder: (context, state, session, child) => Stack(children: [
            child,
            const Positioned(top: 92, left: 24, child: Text('Custom overlay'))
          ]),
        ));
    expect(find.byKey(const Key('qriib-toggle-camera')), findsNothing);
    expect(tester.getSize(find.byKey(const Key('qriib-toggle-microphone'))),
        const Size(48, 48));
    expect(find.byKey(const Key('custom-microphone')), findsOneWidget);
    await tester.tap(find.byKey(const Key('qriib-toggle-microphone')));
    await tester.pumpAndSettle();
    expect(session.micChanges, 1);
    await expectLater(find.byKey(const Key('capture')),
        matchesGoldenFile(_platformGolden('meeting_tool_custom')));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('stage, participants, audio and leave regions can be replaced',
      (tester) async {
    final session = PreviewSession();
    await pumpPreview(tester, session,
        config: QriibMeetingConfiguration(
          controlsAutoHideDelay: null,
          stageBuilder: (_, __, ___, ____) =>
              const Center(child: Text('Custom stage')),
          participantsBuilder: (context, __, ___, child) {
            expect(
                Theme.of(context).colorScheme.primary, const Color(0xFF4668E7));
            return Column(
                mainAxisSize: MainAxisSize.min,
                children: [const Text('Custom participants'), child]);
          },
          audioDevicesBuilder: (_, __, ___, child) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [const Text('Custom audio'), Flexible(child: child)]),
          leaveConfirmationBuilder: (_, __, ___, child) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [const Text('Custom leave'), child]),
        ));
    expect(find.text('Custom stage'), findsOneWidget);
    for (final pair in [
      ('qriib-participants-badge', 'Custom participants'),
      ('qriib-toggle-audio-route', 'Custom audio'),
      ('qriib-leave-meeting', 'Custom leave')
    ]) {
      await tester.tap(find.byKey(Key(pair.$1)));
      await tester.pumpAndSettle();
      expect(find.text(pair.$2), findsOneWidget);
      Navigator.of(tester.element(find.text(pair.$2))).pop();
      await tester.pumpAndSettle();
    }
    await tester.pumpWidget(const SizedBox());
  });
}
