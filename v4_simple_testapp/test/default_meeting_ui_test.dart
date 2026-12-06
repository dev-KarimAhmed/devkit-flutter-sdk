import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wesal/qriib_wesal.dart';
import 'package:v4_simple_testapp/meeting_configuration.dart';

class PreviewSession extends Fake implements QriibMeetingSession {
  @override
  final state = ValueNotifier(
    const QriibMeetingState(
      participants: [
        QriibMeetingParticipant(
          id: 'local',
          label: 'Karim',
          isLocal: true,
          isCameraEnabled: false,
        ),
      ],
    ),
  );
  @override
  Widget videoViewFor(QriibMeetingParticipant participant) => const SizedBox();
  @override
  Future<void> leave() async {}
}

void main() {
  testWidgets('test app renders the Wesal dock including chat and hand', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: QriibMeetingView(
          session: PreviewSession(),
          configuration: meetingConfiguration(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final key in [
      'qriib-toggle-camera',
      'qriib-toggle-microphone',
      'qriib-open-chat',
      'qriib-raise-hand',
      'qriib-toggle-recording',
      'qriib-leave-meeting',
    ]) {
      expect(find.byKey(Key(key)), findsOneWidget);
      expect(tester.getSize(find.byKey(Key(key))), const Size(56, 56));
    }
    expect(find.byKey(const Key('qriib-dock-handle')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
