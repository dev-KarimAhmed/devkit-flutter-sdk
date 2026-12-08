import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

import 'package:qriib_meet_example/main.dart';

void main() {
  testWidgets('renders every playground section', (tester) async {
    await tester.pumpWidget(const QriibMeetExampleApp());

    expect(find.text('Qriib Wiisaal Playground'), findsOneWidget);
    expect(find.text('1. Client'), findsOneWidget);
    expect(find.text('Create client'), findsOneWidget);
    expect(find.text('Open demo meeting'), findsOneWidget);
    expect(find.text('Join meeting'), findsOneWidget);
  });

  testWidgets('opens and leaves the offline demo meeting', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const QriibMeetExampleApp());

    await tester.tap(find.text('Open demo meeting'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byType(QriibMeetingView), findsOneWidget);

    Navigator.of(tester.element(find.byType(QriibMeetingView))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(QriibMeetingView), findsNothing);
    expect(find.text('Meeting view closed.'), findsOneWidget);
  });
}
