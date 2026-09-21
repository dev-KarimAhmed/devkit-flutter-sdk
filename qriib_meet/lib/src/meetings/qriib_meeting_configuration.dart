import 'package:flutter/material.dart';

/// A lightweight, public description of a meeting's visual theme.
///
/// Exposes only plain data so consuming apps can configure a meeting's
/// look without depending on engine-specific types.
class QriibMeetingTheme {
  const QriibMeetingTheme({
    required this.primaryColor,
    required this.cameraOnIcon,
    required this.leaveIcon,
  });

  final Color primaryColor;
  final IconData cameraOnIcon;
  final IconData leaveIcon;
}

/// A lightweight, public configuration for the Qriib meeting UI facade.
class QriibMeetingConfiguration {
  const QriibMeetingConfiguration({
    required this.title,
    required this.theme,
    this.showParticipantNames = true,
    this.showCameraControl = true,
    this.videoAvailable = true,
  });

  final String title;
  final QriibMeetingTheme theme;
  final bool showParticipantNames;
  final bool showCameraControl;
  final bool videoAvailable;
}
