import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v4_simple_testapp/main.dart';

void main() {
  testWidgets('shows every public Qriib resource group', (tester) async {
    await tester.pumpWidget(const QriibTestApp());

    expect(find.text('Qriib API playground'), findsOneWidget);
    expect(find.text('Video meeting'), findsOneWidget);
    expect(find.text('Customized video meeting'), findsOneWidget);
    expect(find.text('Open video meeting'), findsOneWidget);
    expect(find.text('Create rooms'), findsOneWidget);
    expect(find.text('Create quick video room'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Manage a room'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Manage a room'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Inspect rooms'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Inspect rooms'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Analytics'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Analytics'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Projects'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Projects'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Recordings'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Recordings'), findsOneWidget);
  });
}
