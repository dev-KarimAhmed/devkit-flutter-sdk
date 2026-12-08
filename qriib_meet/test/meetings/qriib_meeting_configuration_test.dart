import 'package:flutter/material.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

void main() {
  test('default meeting configuration provides a premium theme', () {
    const configuration = QriibMeetingConfiguration();

    expect(configuration.showTopBar, isTrue);
    expect(configuration.theme.primaryColor, const Color(0xFF4668E7));
    expect(configuration.theme.leaveIcon, FluentIcons.call_end_28_filled);
  });
}
