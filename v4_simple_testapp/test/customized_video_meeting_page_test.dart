import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wesal/qriib_wesal.dart';

void main() {
  test('configures the published meeting UI without engine-specific types', () {
    const theme = QriibMeetingTheme(
      primaryColor: Color(0xFF325CFF),
      cameraOnIcon: Icons.camera_alt_rounded,
      leaveIcon: Icons.logout_rounded,
    );
    const configuration = QriibMeetingConfiguration(
      title: 'Support call',
      theme: theme,
      showParticipantNames: false,
      showCameraControl: false,
      videoAvailable: false,
    );

    expect(configuration.title, 'Support call');
    expect(configuration.theme.primaryColor, const Color(0xFF325CFF));
    expect(configuration.theme.cameraOnIcon, Icons.camera_alt_rounded);
    expect(configuration.theme.leaveIcon, Icons.logout_rounded);
    expect(configuration.showParticipantNames, isFalse);
    expect(configuration.showCameraControl, isFalse);
    expect(configuration.videoAvailable, isFalse);
  });
}
