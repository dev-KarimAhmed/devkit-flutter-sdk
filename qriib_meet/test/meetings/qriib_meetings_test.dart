import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

void main() {
  test('join exposes an optional meeting configuration', () {
    _acceptJoinWithConfiguration(QriibMeetings().join);
  });
}

void _acceptJoinWithConfiguration(
  Future<void> Function({
    required BuildContext context,
    required String finalLink,
    String? userName,
    String? userImage,
    QriibMeetingConfiguration? configuration,
    VoidCallback? onDisconnected,
  }) join,
) {}
