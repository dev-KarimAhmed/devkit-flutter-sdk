import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A provider-neutral participant shown in a Qriib meeting.
class QriibMeetingParticipant {
  const QriibMeetingParticipant({
    required this.id,
    required this.label,
    required this.isLocal,
  });

  final String id;
  final String label;
  final bool isLocal;
}

/// Current controls and participant state for a Qriib meeting.
class QriibMeetingState {
  const QriibMeetingState({
    required this.participants,
    this.cameraEnabled = true,
    this.microphoneEnabled = true,
  });

  final List<QriibMeetingParticipant> participants;
  final bool cameraEnabled;
  final bool microphoneEnabled;
}

/// A neutral session supplied to Qriib meeting builders and callbacks.
abstract interface class QriibMeetingSession {
  ValueListenable<QriibMeetingState> get state;

  Future<void> setCameraEnabled(bool enabled);
  Future<void> setMicrophoneEnabled(bool enabled);
  Future<void> leave();

  /// Returns the video widget for [participant].
  Widget videoViewFor(QriibMeetingParticipant participant);
}

/// Replaces the default participant tile while preserving its video widget.
typedef QriibParticipantBuilder = Widget Function(
  BuildContext context,
  QriibMeetingParticipant participant,
  Widget video,
  QriibMeetingSession session,
);

/// Replaces the top region of the default meeting view.
typedef QriibMeetingTopBarBuilder = Widget Function(
  BuildContext context,
  QriibMeetingState state,
  QriibMeetingSession session,
);

/// Replaces the complete controls region of the default meeting view.
typedef QriibMeetingControlsBuilder = Widget Function(
  BuildContext context,
  QriibMeetingState state,
  QriibMeetingSession session,
);

/// Invoked after a camera or microphone state change.
typedef QriibMeetingMediaChanged = void Function(
  QriibMeetingSession session,
  bool enabled,
);

/// Decides whether the default leave operation is allowed to continue.
typedef QriibMeetingLeaveRequested = FutureOr<bool> Function(
  QriibMeetingSession session,
);

/// Visual tokens used by the default premium meeting view.
class QriibMeetingTheme {
  const QriibMeetingTheme({
    this.backgroundColor = const Color(0xFF0B0C10),
    this.surfaceColor = const Color(0xE61A1D27),
    this.primaryColor = const Color(0xFF8B6CFF),
    this.dangerColor = const Color(0xFFFF5D73),
    this.tileColor = const Color(0xFF171923),
    this.participantNameStyle = const TextStyle(
      color: Colors.white,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
    this.topBarTextStyle = const TextStyle(
      color: Colors.white,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    ),
    this.cameraOnIcon = Icons.videocam_rounded,
    this.cameraOffIcon = Icons.videocam_off_rounded,
    this.microphoneOnIcon = Icons.mic_rounded,
    this.microphoneOffIcon = Icons.mic_off_rounded,
    this.leaveIcon = Icons.call_end_rounded,
  });

  final Color backgroundColor;
  final Color surfaceColor;
  final Color primaryColor;
  final Color dangerColor;
  final Color tileColor;
  final TextStyle participantNameStyle;
  final TextStyle topBarTextStyle;
  final IconData cameraOnIcon;
  final IconData cameraOffIcon;
  final IconData microphoneOnIcon;
  final IconData microphoneOffIcon;
  final IconData leaveIcon;
}

/// Controls the default Qriib meeting view and its replacement slots.
class QriibMeetingConfiguration {
  const QriibMeetingConfiguration({
    this.theme = const QriibMeetingTheme(),
    this.title = 'Meeting',
    this.showParticipantNames = true,
    this.showTopBar = true,
    this.showCameraControl = true,
    this.showMicrophoneControl = true,
    this.showLeaveControl = true,
    this.participantBuilder,
    this.topBarBuilder,
    this.controlsBuilder,
    this.onCameraChanged,
    this.onMicrophoneChanged,
    this.onLeaveRequested,
  });

  final QriibMeetingTheme theme;
  final String title;
  final bool showParticipantNames;
  final bool showTopBar;
  final bool showCameraControl;
  final bool showMicrophoneControl;
  final bool showLeaveControl;
  final QriibParticipantBuilder? participantBuilder;
  final QriibMeetingTopBarBuilder? topBarBuilder;
  final QriibMeetingControlsBuilder? controlsBuilder;
  final QriibMeetingMediaChanged? onCameraChanged;
  final QriibMeetingMediaChanged? onMicrophoneChanged;
  final QriibMeetingLeaveRequested? onLeaveRequested;
}
