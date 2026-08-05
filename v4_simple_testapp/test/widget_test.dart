import 'package:flutter_test/flutter_test.dart';
import 'package:v4_simple_testapp/main.dart';

void main() {
  testWidgets('shows grouped Qriib endpoint cards', (tester) async {
    await tester.pumpWidget(const QriibTestApp());

    expect(find.text('Qriib API playground'), findsOneWidget);
    expect(find.text('Create rooms'), findsOneWidget);
    expect(find.text('Create quick video room'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Manage a room'), 250);
    expect(find.text('Manage a room'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Inspect rooms'), 250);
    expect(find.text('Inspect rooms'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Get room status'), 250);
    expect(find.text('Get room status'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Analytics'), 250);
    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('Get analytics'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Projects'), 250);
    expect(find.text('Projects'), findsOneWidget);
    expect(find.text('Create project'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Recordings'), 250);
    expect(find.text('Recordings'), findsOneWidget);
    expect(find.text('Get recording link'), findsOneWidget);
  });
}
