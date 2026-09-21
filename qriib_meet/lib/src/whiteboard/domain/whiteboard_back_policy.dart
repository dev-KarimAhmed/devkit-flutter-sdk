enum WhiteboardBackAction {
  collapseMeetingDock,
  closeWhiteboardSheet,
  showPropertyIndex,
  closePropertyShelf,
  finalizeEditing,
  clearSelection,
  leaveWhiteboardFocus,
  showDisconnect,
}

class WhiteboardBackContext {
  final bool isWhiteboardFocus;
  final bool normalMeetingDockExpanded;
  final bool whiteboardSheetOpen;
  final bool propertyFocused;
  final bool propertyShelfOpen;
  final bool editing;
  final bool hasSelection;

  const WhiteboardBackContext({
    this.isWhiteboardFocus = false,
    this.normalMeetingDockExpanded = false,
    this.whiteboardSheetOpen = false,
    this.propertyFocused = false,
    this.propertyShelfOpen = false,
    this.editing = false,
    this.hasSelection = false,
  });

  WhiteboardBackContext copyWith({
    bool? isWhiteboardFocus,
    bool? normalMeetingDockExpanded,
    bool? whiteboardSheetOpen,
    bool? propertyFocused,
    bool? propertyShelfOpen,
    bool? editing,
    bool? hasSelection,
  }) {
    return WhiteboardBackContext(
      isWhiteboardFocus: isWhiteboardFocus ?? this.isWhiteboardFocus,
      normalMeetingDockExpanded:
          normalMeetingDockExpanded ?? this.normalMeetingDockExpanded,
      whiteboardSheetOpen: whiteboardSheetOpen ?? this.whiteboardSheetOpen,
      propertyFocused: propertyFocused ?? this.propertyFocused,
      propertyShelfOpen: propertyShelfOpen ?? this.propertyShelfOpen,
      editing: editing ?? this.editing,
      hasSelection: hasSelection ?? this.hasSelection,
    );
  }
}

WhiteboardBackAction resolveWhiteboardBackAction(
  WhiteboardBackContext context,
) {
  if (!context.isWhiteboardFocus) {
    return WhiteboardBackAction.showDisconnect;
  }
  if (context.normalMeetingDockExpanded) {
    return WhiteboardBackAction.collapseMeetingDock;
  }
  if (context.whiteboardSheetOpen) {
    return WhiteboardBackAction.closeWhiteboardSheet;
  }
  if (context.propertyFocused) {
    return WhiteboardBackAction.showPropertyIndex;
  }
  if (context.propertyShelfOpen) {
    return WhiteboardBackAction.closePropertyShelf;
  }
  if (context.editing) {
    return WhiteboardBackAction.finalizeEditing;
  }
  if (context.hasSelection) {
    return WhiteboardBackAction.clearSelection;
  }
  return WhiteboardBackAction.leaveWhiteboardFocus;
}
