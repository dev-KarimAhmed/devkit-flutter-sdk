import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

void main() {
  test('join accepts an optional meeting UI configuration', () {
    _acceptCustomizableJoin(QriibMeetings().join);
  });
}

void _acceptCustomizableJoin(
  Future<void> Function({
    required BuildContext context,
    required String finalLink,
    String? roomId,
    String? userName,
    String? userImage,
    String? mediaServerUrl,
    QriibMeetingUiConfig? ui,
    VoidCallback? onDisconnected,
  }) join,
) {}
