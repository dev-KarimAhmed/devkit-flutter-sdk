import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

import '../chat/chat_test.dart' show configuration;
import 'meeting_tool_ui_test.dart' show PreviewSession;

class _Preview extends Fake implements QriibPreJoinSession {
  @override
  final state = ValueNotifier(const QriibPreJoinState(cameraEnabled: false));
}

Future<void> mount(WidgetTester tester, Widget region) =>
    tester.pumpWidget(MaterialApp(home: Scaffold(body: region)));

void main() {
  testWidgets('VideoTile labels the participant from the snapshot', (t) async {
    final guest = PreviewSession().state.value.participants.last;
    await mount(t, VideoTile(participant: guest, video: const SizedBox()));
    expect(find.bySemanticsLabel(guest.label), findsWidgets);
  });
  testWidgets('Grid renders tiles from the provided roster', (t) async {
    final roster = PreviewSession().state.value.participants;
    await mount(
        t,
        Grid(
            participants: roster,
            tileBuilder: (context, p, compact) => VideoTile(
                participant: p, video: const SizedBox(), compact: compact)));
    expect(find.bySemanticsLabel('Gallery view'), findsOneWidget);
    expect(find.byType(VideoTile), findsNWidgets(roster.length));
  });
  testWidgets('Toolbar runs the supplied action', (t) async {
    var pressed = false;
    await mount(
        t,
        Toolbar(primary: [
          QriibMeetingControlData(
              id: QriibMeetingControl.microphone,
              label: 'Mute',
              icon: Icons.mic,
              onPressed: () => pressed = true)
        ], secondary: const [], expanded: false, onExpand: () {}));
    expect(find.bySemanticsLabel('Meeting controls'), findsOneWidget);
    await t.tap(find.byIcon(Icons.mic));
    expect(pressed, isTrue);
  });
  testWidgets('ParticipantList observes the shared session', (t) async {
    final session = PreviewSession();
    await mount(t, ParticipantList(session: session));
    expect(find.bySemanticsLabel('Participants'), findsOneWidget);
    expect(
        find.text(session.state.value.participants.last.label), findsOneWidget);
    (session.state as ValueNotifier<QriibMeetingState>).value =
        const QriibMeetingState(participants: []);
    await t.pump();
    expect(find.byType(ListTile), findsNothing);
  });
  testWidgets('ChatPanel labels the supplied chat client view', (t) async {
    final chat = QriibChatClient(configuration: configuration());
    addTearDown(chat.dispose);
    await mount(t, ChatPanel(client: chat, localUserId: 'local'));
    expect(find.bySemanticsLabel('Chat'), findsOneWidget);
    expect(find.byKey(const Key('qriib-chat-input')), findsOneWidget);
  });
  testWidgets('RecordingBadge appears only for a confirmed active status',
      (t) async {
    for (final status in [
      QriibRecordingStatus.unknown,
      QriibRecordingStatus.active,
      QriibRecordingStatus.inactive
    ]) {
      await mount(t, RecordingBadge(status: status));
      expect(
          find.bySemanticsLabel('Recording'),
          status == QriibRecordingStatus.active
              ? findsOneWidget
              : findsNothing);
    }
  });
  testWidgets('Lobby returns the selection to its owner', (t) async {
    final preview = _Preview();
    QriibPreJoinResult? result;
    await mount(
        t,
        Lobby(
            session: preview,
            roomTitle: 'Test',
            onJoin: (value) => result = value));
    expect(find.bySemanticsLabel('Before joining'), findsOneWidget);
    await t.tap(find.byKey(const Key('qriib-prejoin-join')));
    expect(result?.cameraEnabled, false);
  });
  testWidgets('host widget order controls placement within one region',
      (t) async {
    const first =
        RecordingBadge(status: QriibRecordingStatus.active, label: 'First');
    const second =
        RecordingBadge(status: QriibRecordingStatus.active, label: 'Second');
    for (final children in [
      [first, second],
      [second, first]
    ]) {
      await mount(t, Column(children: children));
      final before = t.getTopLeft(find.bySemanticsLabel(children.first.label));
      final after = t.getTopLeft(find.bySemanticsLabel(children.last.label));
      expect(before.dy, lessThan(after.dy));
    }
  });
}
