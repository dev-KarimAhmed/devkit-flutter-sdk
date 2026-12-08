import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet_example/join_meeting_example.dart';

void main() {
  testWidgets('missing link explains setup without starting a session',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: JoinMeetingPage()));
    await tester.tap(find.text('Join meeting'));
    await tester.pump();
    expect(find.text('Supply a fresh meeting link first.'), findsOneWidget);
  });
}
