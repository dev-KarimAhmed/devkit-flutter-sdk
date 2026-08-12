import 'package:flutter_test/flutter_test.dart';
import 'package:v4_simple_testapp/main.dart';

void main() {
  testWidgets('shows standalone room examples', (tester) async {
    await tester.pumpWidget(const QriibTestApp());
    expect(find.text('Qriib room examples'), findsOneWidget);
    expect(find.text('Create quick video room'), findsOneWidget);
    expect(find.text('Create quick audio room'), findsOneWidget);
  });
}
