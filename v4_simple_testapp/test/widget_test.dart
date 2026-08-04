import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v4_simple_testapp/main.dart';

void main() {
  testWidgets('shows the quick meeting form', (tester) async {
    await tester.pumpWidget(const VCloudTestApp());

    expect(find.text('Quick meeting'), findsOneWidget);
    expect(find.text('Project ID'), findsOneWidget);
    expect(find.text('Client room ID'), findsOneWidget);
    expect(find.text('Room title'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsOneWidget);
  });
}
