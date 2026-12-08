import 'package:flutter/material.dart';
import 'qriib_meeting_configuration.dart';

/// The built-in dock actions. Order and placement are application configurable.
enum QriibMeetingControl {
  camera,
  microphone,
  chat,
  raiseHand,
  leave,
  screenShare,
  recording,
  switchCamera,
  audioDevices,
  participants,
  viewMode,
  tools
}

/// A control with its current state and the SDK's guarded action callback.
class QriibMeetingControlData {
  const QriibMeetingControlData(
      {required this.id,
      required this.label,
      required this.icon,
      required this.onPressed,
      this.active = false,
      this.busy = false,
      this.destructive = false,
      this.badge});
  final QriibMeetingControl id;
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool active, busy, destructive;
  final String? badge;
}

typedef QriibMeetingControlBuilder = Widget Function(BuildContext context,
    QriibMeetingControlData control, Widget defaultControl);

/// Replace or decorate a whole region while retaining the default widget and
/// SDK session actions. Return defaultChild to retain the standard presentation.
typedef QriibMeetingRegionBuilder = Widget Function(BuildContext context,
    QriibMeetingState state, QriibMeetingSession session, Widget defaultChild);

/// Placement and geometry of the meeting-tool presentation. Builders in
/// QriibMeetingConfiguration can replace every region independently.
class QriibMeetingUi {
  const QriibMeetingUi({
    this.primaryControls = const [
      QriibMeetingControl.camera,
      QriibMeetingControl.microphone,
      QriibMeetingControl.chat,
      QriibMeetingControl.raiseHand,
      QriibMeetingControl.recording,
      QriibMeetingControl.leave
    ],
    this.secondaryControls = const [
      QriibMeetingControl.screenShare,
      QriibMeetingControl.switchCamera,
      QriibMeetingControl.viewMode,
      QriibMeetingControl.tools
    ],
    this.controlSize = 56,
    this.controlIconSize = 28,
    this.dockMaxWidth = 402,
    this.dockHeight = 88,
    this.tileRadius = 24,
    this.compactTileRadius = 24,
    this.stagePadding = 8,
    this.tileGap = 8,
    this.topBarHeight = 58,
    this.sheetRadius = 28,
    this.showControlLabels = false,
    this.showDockHandle = true,
    this.showPageIndicator = false,
    this.enableDockExpansion = true,
    this.galleryColumns,
    this.galleryAspectRatio = 0.92,
    this.selfViewSize = const Size(112, 156),
  })  : assert(controlSize > 0),
        assert(controlIconSize > 0),
        assert(dockMaxWidth > 0),
        assert(dockHeight >= 56),
        assert(tileRadius >= 0),
        assert(compactTileRadius >= 0),
        assert(stagePadding >= 0),
        assert(tileGap >= 0),
        assert(topBarHeight > 0),
        assert(sheetRadius >= 0),
        assert(galleryColumns == null || galleryColumns > 0),
        assert(galleryAspectRatio > 0);
  final List<QriibMeetingControl> primaryControls, secondaryControls;
  final double controlSize, controlIconSize, dockMaxWidth, dockHeight;
  final double tileRadius, compactTileRadius, stagePadding, tileGap;
  final double topBarHeight, sheetRadius, galleryAspectRatio;
  final bool showControlLabels,
      showDockHandle,
      showPageIndicator,
      enableDockExpansion;
  final int? galleryColumns;
  final Size selfViewSize;
}
