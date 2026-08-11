import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:v4_simple_testapp/features/meetings/customized_video_meeting_page.dart';

void main() {
  testWidgets('shows the public meeting customization controls', (
    tester,
  ) async {
    final client = QriibMeetClient.withProjectCredentials(
      apiKey: 'project-key',
      secretKey: 'project-secret',
      enableNetworkLogging: false,
    );
    addTearDown(client.close);

    await tester.pumpWidget(
      MaterialApp(home: CustomizedVideoMeetingPage(client: client)),
    );

    expect(find.text('Customized video meeting'), findsOneWidget);
    expect(find.text('Accent color'), findsOneWidget);
    expect(find.text('Use custom app bar'), findsOneWidget);
    expect(find.text('Use custom controls'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Open customized meeting'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Open customized meeting'), findsOneWidget);
  });
}
