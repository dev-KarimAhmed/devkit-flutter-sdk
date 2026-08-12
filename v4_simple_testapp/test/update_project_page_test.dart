import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:v4_simple_testapp/features/projects/update_project_page.dart';

void main() {
  testWidgets('shows every documented project update control', (tester) async {
    final client = QriibMeetClient.withCredentials(
      organization: const QriibOrganizationCredentials(
        apiKey: 'organization-key',
        secretKey: 'organization-secret',
      ),
    );
    addTearDown(client.close);

    await tester.pumpWidget(_TestApp(child: UpdateProjectPage(client: client)));

    expect(find.text('Default project'), findsOneWidget);
    expect(find.text('Webhook URL'), findsOneWidget);
    expect(find.text('Logout URL'), findsOneWidget);
    expect(find.text('Room features JSON'), findsOneWidget);
    expect(find.text('Default lock settings JSON'), findsOneWidget);
  });
}

class _TestApp extends StatelessWidget {
  const _TestApp({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MaterialApp(home: child);
}
