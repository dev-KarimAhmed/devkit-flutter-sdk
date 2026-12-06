import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

void main() {
  testWidgets(
      'whiteboard controls follow the meeting language without changing tool IDs',
      (tester) async {
    final controller = WhiteboardNativeBridgeController()..setCanEdit(true);
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
        home: QriibMeetingLocalization(
            strings: const QriibMeetingStrings(languageCode: 'ar'),
            child: Scaffold(
                body: WhiteboardDockControls(controller: controller)))));
    await tester.pumpAndSettle();
    expect(find.byTooltip('ممحاة'), findsOneWidget);
    await tester.tap(find.byTooltip('ممحاة'));
    await tester.pumpAndSettle();
    expect(controller.state.activeTool, WhiteboardNativeTool.eraser);
    expect(tester.takeException(), isNull);
  });

  testWidgets('WhiteboardDockControls renders tool buttons and handles taps',
      (tester) async {
    final controller = WhiteboardNativeBridgeController();
    controller.setCanEdit(true);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WhiteboardDockControls(controller: controller),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify creation rail tools exist by keys
    expect(find.byKey(const ValueKey('whiteboard-tool-pen')), findsOneWidget);
    expect(
        find.byKey(const ValueKey('whiteboard-tool-eraser')), findsOneWidget);
    expect(find.byKey(const ValueKey('whiteboard-tool-hand')), findsOneWidget);

    // Tap eraser
    await tester.tap(find.byKey(const ValueKey('whiteboard-tool-eraser')));
    await tester.pumpAndSettle();

    expect(controller.state.activeTool, WhiteboardNativeTool.eraser);

    controller.dispose();
  });
}
