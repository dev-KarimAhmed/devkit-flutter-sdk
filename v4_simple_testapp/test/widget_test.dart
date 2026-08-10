import 'package:flutter_test/flutter_test.dart';
import 'package:v4_simple_testapp/main.dart';

void main() {
  testWidgets('opens the embedded video meeting tester', (tester) async {
    await tester.pumpWidget(const QriibTestApp());

    expect(find.text('Qriib API playground'), findsOneWidget);
    expect(find.text('Video meeting'), findsOneWidget);
    expect(find.text('Open video meeting'), findsOneWidget);
    expect(find.text('Create rooms'), findsOneWidget);
    expect(find.text('Create quick video room'), findsOneWidget);

    await tester.tap(find.text('Open video meeting'));
    await tester.pumpAndSettle();

    expect(find.text('Final link'), findsOneWidget);
    expect(find.text('Open video meeting'), findsWidgets);
  });
}
