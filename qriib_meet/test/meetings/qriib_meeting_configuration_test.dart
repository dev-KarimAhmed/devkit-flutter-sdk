import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

void main() {
  test('default meeting configuration provides a premium theme', () {
    const configuration = QriibMeetingConfiguration();

    expect(configuration.showTopBar, isTrue);
    expect(configuration.theme.primaryColor, const Color(0xFF8B6CFF));
    expect(configuration.theme.leaveIcon, Icons.call_end_rounded);
  });
}
