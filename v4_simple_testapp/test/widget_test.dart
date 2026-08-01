import 'package:flutter_test/flutter_test.dart';
import 'package:v4_simple_testapp/main.dart';

void main() {
  testWidgets('shows only the create and end room controls', (tester) async {
    await tester.pumpWidget(const VCloudTestApp());

    expect(find.text('Create Quick Video Room'), findsOneWidget);
    expect(find.text('End Room'), findsOneWidget);
    expect(find.text('Get Active Room Info'), findsNothing);
    expect(find.text('Get All Active Rooms'), findsNothing);
  });
}
