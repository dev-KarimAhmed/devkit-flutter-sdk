import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:qriib_meet/src/whiteboard/domain/whiteboard_native_bridge_codec.dart';

void main() {
  group('WhiteboardNativeBridgeController', () {
    test('initializes with default preferences and canEdit state', () {
      final controller = WhiteboardNativeBridgeController();
      expect(controller.state.canEdit, isFalse);
      expect(controller.state.activeTool, WhiteboardNativeTool.hand);
      expect(controller.state.viewTheme, 'light');

      controller.setCanEdit(true);
      expect(controller.state.canEdit, isTrue);

      controller.selectTool(WhiteboardNativeTool.pen);
      expect(controller.state.activeTool, WhiteboardNativeTool.pen);

      controller.selectTool(WhiteboardNativeTool.rectangle);
      expect(controller.state.activeTool, WhiteboardNativeTool.rectangle);

      controller.dispose();
    });

    test('generates command on tool switch', () {
      final controller = WhiteboardNativeBridgeController();
      controller.setCanEdit(true);

      controller.selectTool(WhiteboardNativeTool.eraser);
      final command = controller.state.pendingCommand;
      expect(command, isNotNull);
      expect(command!.type, 'setTool');
      expect(command.payload, {'tool': 'eraser', 'locked': false});

      controller.dispose();
    });

    test('buildWhiteboardDispatchJavaScript produces valid JS string', () {
      final js = buildWhiteboardDispatchJavaScript(
        {'type': 'setTool', 'payload': {'tool': 'pen'}},
        failureSequence: 1,
        failureCommand: 'setTool',
      );

      expect(js, contains('window.qriibWhiteboard'));
      expect(js, contains('dispatch'));
      expect(js, contains('setTool'));
    });
  });
}
