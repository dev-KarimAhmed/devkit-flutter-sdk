import 'package:flutter/material.dart';

import 'qriib_meet_exception.dart';
import 'qriib_meeting_models.dart';

/// A built-in action that can be represented by a custom meeting control.
enum QriibMeetingControl {
  microphone,
  camera,
  participants,
  whiteboard,
  recording,
  leave
}

/// A terminal meeting action selected by a custom exit UI.
enum QriibMeetingExitIntent { leave, endForAll }

/// Resolves a title from the safe public meeting state.
typedef QriibMeetingTitleBuilder = String Function(QriibMeetingState state);

/// Data-only presentation overrides for the built-in Qriib meeting UI.
class QriibMeetingStyle {
  const QriibMeetingStyle(
      {this.backgroundColor,
      this.surfaceColor,
      this.accentColor,
      this.dangerColor,
      this.textStyle,
      this.appBar,
      this.controls,
      this.participantTile,
      this.participantsPanel,
      this.leaveDialog,
      this.feedback});
  final Color? backgroundColor, surfaceColor, accentColor, dangerColor;
  final TextStyle? textStyle;
  final QriibMeetingAppBarStyle? appBar;
  final QriibMeetingControlsStyle? controls;
  final QriibMeetingParticipantTileStyle? participantTile;
  final QriibMeetingSurfaceStyle? participantsPanel, leaveDialog, feedback;
}

class QriibMeetingAppBarStyle {
  const QriibMeetingAppBarStyle(
      {this.backgroundColor,
      this.foregroundColor,
      this.title,
      this.titleBuilder,
      this.titleTextStyle,
      this.backIcon,
      this.backIconColor,
      this.backTooltip,
      this.showBackButton});
  final Color? backgroundColor, foregroundColor, backIconColor;
  final String? title, backTooltip;
  final QriibMeetingTitleBuilder? titleBuilder;
  final TextStyle? titleTextStyle;
  final IconData? backIcon;
  final bool? showBackButton;
}

class QriibMeetingControlsStyle {
  const QriibMeetingControlsStyle(
      {this.microphone,
      this.camera,
      this.participants,
      this.whiteboard,
      this.recording,
      this.leave,
      this.padding,
      this.alignment});
  final QriibMeetingControlStyle? microphone,
      camera,
      participants,
      whiteboard,
      recording,
      leave;
  final EdgeInsets? padding;
  final MainAxisAlignment? alignment;
}

class QriibMeetingControlStyle {
  const QriibMeetingControlStyle(
      {this.enabledIcon,
      this.disabledIcon,
      this.backgroundColor,
      this.inactiveBackgroundColor,
      this.foregroundColor,
      this.iconSize,
      this.tooltip,
      this.buttonStyle});
  final IconData? enabledIcon, disabledIcon;
  final Color? backgroundColor, inactiveBackgroundColor, foregroundColor;
  final double? iconSize;
  final String? tooltip;
  final ButtonStyle? buttonStyle;
}

class QriibMeetingParticipantTileStyle {
  const QriibMeetingParticipantTileStyle(
      {this.backgroundColor,
      this.border,
      this.borderRadius,
      this.nameTextStyle,
      this.namePadding,
      this.noVideoIcon,
      this.noVideoIconColor});
  final Color? backgroundColor, noVideoIconColor;
  final BorderSide? border;
  final BorderRadius? borderRadius;
  final TextStyle? nameTextStyle;
  final EdgeInsets? namePadding;
  final IconData? noVideoIcon;
}

class QriibMeetingSurfaceStyle {
  const QriibMeetingSurfaceStyle(
      {this.backgroundColor,
      this.foregroundColor,
      this.border,
      this.borderRadius});
  final Color? backgroundColor, foregroundColor;
  final BorderSide? border;
  final BorderRadius? borderRadius;
}

/// The safe meeting operations available to custom meeting UI.
///
/// The package continues to own media permissions, session cleanup, route
/// cleanup, and the end-for-all request. Custom widgets should use this object
/// instead of accessing an underlying media implementation.
abstract class QriibMeetingActions {
  Future<void> setCameraEnabled(bool enabled);
  Future<void> setMicrophoneEnabled(bool enabled);
  Future<void> requestLeave();
  Future<void> requestEndForAll();
  void showParticipants();
  void setWhiteboardOpen(bool open);
  void toggleWhiteboard();
}

/// Optional recording actions exposed by the built-in controls context.
/// Existing custom action implementations remain source-compatible.
abstract class QriibMeetingRecordingActions {
  Future<void> requestStartRecording();
  Future<void> requestStopRecording();
}

/// Builds an icon for a default meeting control.
typedef QriibMeetingControlIconBuilder = Widget Function(
  BuildContext context,
  QriibMeetingControl control,
  QriibMeetingState state,
);

/// Builds a tooltip for a default meeting control.
typedef QriibMeetingControlTooltipBuilder = String Function(
  QriibMeetingControl control,
  QriibMeetingState state,
);

/// Builds the meeting app bar.
typedef QriibMeetingAppBarBuilder = PreferredSizeWidget Function(
  BuildContext context,
  QriibMeetingChromeContext chrome,
);

/// Builds one participant tile.
typedef QriibMeetingParticipantTileBuilder = Widget Function(
  BuildContext context,
  QriibParticipantTileContext tile,
);

/// Builds the bottom meeting controls.
typedef QriibMeetingControlsBuilder = Widget Function(
  BuildContext context,
  QriibMeetingControlsContext controls,
);

/// Builds the participants panel contents.
typedef QriibMeetingParticipantsSheetBuilder = Widget Function(
  BuildContext context,
  QriibMeetingParticipantsContext participants,
);

/// Builds an exit confirmation UI and returns the selected terminal action.
typedef QriibMeetingLeaveDialogBuilder = Future<QriibMeetingExitIntent?>
    Function(
  BuildContext context,
  QriibMeetingExitContext exit,
);

/// Builds a meeting loading state.
typedef QriibMeetingLoadingBuilder = Widget Function(
  BuildContext context,
  QriibMeetingChromeContext chrome,
);

/// Builds a neutral meeting error state.
typedef QriibMeetingErrorBuilder = Widget Function(
  BuildContext context,
  QriibMeetingErrorContext error,
);

/// Builds the placeholder shown when a participant has no available video.
typedef QriibMeetingEmptyVideoBuilder = Widget Function(
  BuildContext context,
  QriibParticipantTileContext tile,
);

/// Visual configuration and widget slots for [QriibMeetingView].
///
/// Leave all fields unset to use the Qriib default meeting experience. Builder
/// contexts expose Qriib-owned state and safe actions only; they never expose
/// a media engine room, track, credential, or network client.
class QriibMeetingUiConfig {
  const QriibMeetingUiConfig({
    this.style,
    this.languageCode,
    this.backgroundColor,
    this.surfaceColor,
    this.accentColor,
    this.dangerColor,
    this.textStyle,
    this.initialWhiteboardOpen = false,
    this.showWhiteboardControl = false,
    this.showRecordingControl = true,
    this.controlIconBuilder,
    this.controlTooltipBuilder,
    this.appBarBuilder,
    this.participantTileBuilder,
    this.controlsBuilder,
    this.participantsSheetBuilder,
    this.leaveDialogBuilder,
    this.loadingBuilder,
    this.errorBuilder,
    this.emptyVideoBuilder,
  });

  /// UI language (ar/en). Null follows the surrounding meeting/app locale.
  final String? languageCode;
  final QriibMeetingStyle? style;
  final Color? backgroundColor;
  final Color? surfaceColor;
  final Color? accentColor;
  final Color? dangerColor;
  final TextStyle? textStyle;
  final bool initialWhiteboardOpen;

  /// Whether the default toolbar includes whiteboard. Hidden by default.
  final bool showWhiteboardControl;
  final bool showRecordingControl;
  final QriibMeetingControlIconBuilder? controlIconBuilder;
  final QriibMeetingControlTooltipBuilder? controlTooltipBuilder;
  final QriibMeetingAppBarBuilder? appBarBuilder;
  final QriibMeetingParticipantTileBuilder? participantTileBuilder;
  final QriibMeetingControlsBuilder? controlsBuilder;
  final QriibMeetingParticipantsSheetBuilder? participantsSheetBuilder;
  final QriibMeetingLeaveDialogBuilder? leaveDialogBuilder;
  final QriibMeetingLoadingBuilder? loadingBuilder;
  final QriibMeetingErrorBuilder? errorBuilder;
  final QriibMeetingEmptyVideoBuilder? emptyVideoBuilder;
}

/// Shared information for custom meeting shell and loading UI.
class QriibMeetingChromeContext {
  const QriibMeetingChromeContext({
    required this.state,
    required this.actions,
    required this.defaultAppBar,
  });

  final QriibMeetingState state;
  final QriibMeetingActions actions;
  final PreferredSizeWidget defaultAppBar;

  int get participantCount => state.participants.length;
}

/// Qriib-owned data and renderable widgets for a custom participant tile.
class QriibParticipantTileContext {
  const QriibParticipantTileContext({
    required this.participant,
    required this.isLocal,
    required this.hasVideo,
    required this.video,
    required this.placeholder,
  });

  final QriibMeetingParticipant participant;
  final bool isLocal;
  final bool hasVideo;

  /// A ready-to-place Qriib widget that renders video when one is available.
  final Widget video;

  /// A ready-to-place Qriib widget for the participant's no-video state.
  final Widget placeholder;
}

/// Qriib-owned state and actions for custom bottom controls.
class QriibMeetingControlsContext {
  const QriibMeetingControlsContext({
    required this.state,
    required this.actions,
    required this.defaultControls,
  });

  final QriibMeetingState state;
  final QriibMeetingActions actions;
  final Widget defaultControls;
}

/// Qriib-owned data for a custom participants panel.
class QriibMeetingParticipantsContext {
  const QriibMeetingParticipantsContext({
    required this.participants,
    required this.actions,
  });

  final List<QriibMeetingParticipant> participants;
  final QriibMeetingActions actions;
}

/// Qriib-owned state for a custom leave/end-for-all confirmation UI.
class QriibMeetingExitContext {
  const QriibMeetingExitContext({
    required this.canEndForAll,
    required this.actions,
  });

  /// Whether a room ID was supplied, allowing the end-for-all UI to be shown.
  /// This is not a verified participant role or a server authorization result.
  final bool canEndForAll;
  final QriibMeetingActions actions;
}

/// A neutral meeting UI error and an optional retry action.
class QriibMeetingErrorContext {
  const QriibMeetingErrorContext({
    required this.error,
    this.retry,
  });

  final QriibMeetException error;
  final Future<void> Function()? retry;
}
