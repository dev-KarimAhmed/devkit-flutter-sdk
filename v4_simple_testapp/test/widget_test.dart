import 'package:flutter_test/flutter_test.dart';
import 'package:v4_simple_testapp/main.dart';

void main() {
  testWidgets('shows grouped room endpoint cards', (tester) async {
    await tester.pumpWidget(const VCloudTestApp());

    expect(find.text('Room API playground'), findsOneWidget);
    expect(find.text('Create rooms'), findsOneWidget);
    expect(find.text('Create quick video room'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Manage a room'), 250);
    expect(find.text('Manage a room'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Inspect rooms'), 250);
    expect(find.text('Inspect rooms'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Get room status'), 250);
    expect(find.text('Get room status'), findsOneWidget);
  });
}
