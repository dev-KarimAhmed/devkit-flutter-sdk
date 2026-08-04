import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

void main() {
  test('join no longer accepts the retired meeting configuration', () {
    _acceptToolBackedJoin(QriibMeetings().join);
  });
}

void _acceptToolBackedJoin(
  Future<void> Function({
    required BuildContext context,
    required String finalLink,
    String? userName,
    String? userImage,
    VoidCallback? onDisconnected,
  }) join,
) {}
