import 'package:flutter/material.dart';
import '../qriibkit/qriibkit_client.dart' as engine;
import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'qriib_meeting_models.dart';
import 'qriib_meeting_ui.dart';
import 'qriib_meeting_localization.dart';

/// The default responsive meeting toolbar surface; child order is preserved.
class QriibMeetingToolbar extends StatelessWidget {
  const QriibMeetingToolbar({
    this.surfaceColor = const Color(0xff1a1d25),
    this.padding = const EdgeInsets.all(8),
    required this.child,
    super.key,
  });

  final Color surfaceColor;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
      container: true,
      label: QriibMeetingStrings.of(context).text('Meeting controls'),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xff343842)),
          boxShadow: const [
            BoxShadow(
                color: Colors.black38, blurRadius: 24, offset: Offset(0, 10)),
          ],
        ),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ));
}

class QriibParticipantTile extends StatelessWidget {
  const QriibParticipantTile({
    required this.participant,
    this.video,
    this.placeholder,
    this.surfaceColor = const Color(0xff1a1d25),
    this.textStyle,
    this.style,
    super.key,
  });

  final QriibMeetingParticipant participant;
  final Widget? video;
  final Widget? placeholder;
  final Color surfaceColor;
  final TextStyle? textStyle;
  final QriibMeetingParticipantTileStyle? style;

  @override
  Widget build(BuildContext context) {
    final renderedVideo = video ??
        (participant.videoTrack == null
            ? null
            : QriibParticipantVideo(track: participant.videoTrack!));
    return Semantics(
        container: true,
        label: participant.name.trim().isEmpty
            ? QriibMeetingStrings.of(context).text('Guest')
            : participant.name,
        child: ClipRRect(
          borderRadius: style?.borderRadius ?? BorderRadius.circular(28),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: surfaceColor,
              border: style?.border == null
                  ? Border.all(color: const Color(0xff343842))
                  : Border.fromBorderSide(style!.border!),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                renderedVideo ??
                    placeholder ??
                    Center(
                        child: Text(QriibMeetingStrings.of(context)
                            .text('Camera off'))),
                if (renderedVideo != null)
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0x99000000)],
                        stops: [0.55, 1],
                      ),
                    ),
                  ),
                Align(
                  alignment: AlignmentDirectional.bottomStart,
                  child: Padding(
                    padding: style?.namePadding ?? const EdgeInsets.all(14),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xb3000000),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        child: Text(
                          participant.name.trim().isEmpty
                              ? QriibMeetingStrings.of(context).text('Guest')
                              : participant.name,
                          style: textStyle ??
                              const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ));
  }
}

/// Gallery layout shared by the full meeting view and custom compositions.
class QriibVideoGrid extends StatelessWidget {
  const QriibVideoGrid(
      {required this.participants, required this.itemBuilder, super.key});
  final List<QriibMeetingParticipant> participants;
  final Widget Function(BuildContext, QriibMeetingParticipant, int) itemBuilder;
  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        label: QriibMeetingStrings.of(context).text('Meeting video grid'),
        child: LayoutBuilder(builder: (context, constraints) {
          if (constraints.maxWidth <= 32) return const SizedBox.shrink();
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 420,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 0.74),
            itemCount: participants.length,
            itemBuilder: (context, index) =>
                itemBuilder(context, participants[index], index),
          );
        }),
      );
}

/// Participant roster. The caller owns placement, visibility and actions.
class QriibParticipantList extends StatelessWidget {
  const QriibParticipantList(
      {required this.participants,
      this.foregroundColor = Colors.white,
      this.accentColor = const Color(0xff8b5cf6),
      super.key});
  final List<QriibMeetingParticipant> participants;
  final Color foregroundColor, accentColor;
  @override
  Widget build(BuildContext context) {
    final strings = QriibMeetingStrings.of(context);
    return Semantics(
        container: true,
        label: strings.text('Participants'),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Center(
                child: Container(
                    height: 4,
                    width: 40,
                    decoration: BoxDecoration(
                        color: const Color(0xff707582),
                        borderRadius: BorderRadius.circular(99)))),
            const SizedBox(height: 20),
            Text(strings.participantsTitle(participants.length),
                style: TextStyle(
                    color: foregroundColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final participant in participants)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                    backgroundColor: accentColor.withValues(alpha: 0.24),
                    foregroundColor: Colors.white,
                    child: Text((participant.name.trim().isEmpty
                            ? strings.text('Guest')
                            : participant.name.trim())
                        .characters
                        .first
                        .toUpperCase())),
                title: Text(
                    participant.name.trim().isEmpty
                        ? strings.text('Guest')
                        : participant.name.trim(),
                    style: TextStyle(
                        color: foregroundColor, fontWeight: FontWeight.w600)),
              ),
          ],
        ));
  }
}

/// Displays observed recording state; command acceptance is a separate notice.
class QriibRecordingBadge extends StatelessWidget {
  const QriibRecordingBadge(
      {required this.isRecording,
      this.notice,
      this.showInactive = false,
      super.key});
  final bool isRecording, showInactive;
  final String? notice;
  @override
  Widget build(BuildContext context) {
    final strings = QriibMeetingStrings.of(context);
    if (!isRecording && notice == null && !showInactive) {
      return const SizedBox.shrink();
    }
    return Semantics(
        liveRegion: true,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (isRecording || showInactive)
            Text(strings.text(isRecording ? 'Recording' : 'Recording off'),
                style: TextStyle(
                    color: isRecording ? const Color(0xffef4444) : null)),
          if (notice != null)
            Text(strings.text(notice!), textAlign: TextAlign.center),
        ]));
  }
}

/// Default control buttons, shared with QriibMeetingView. Caller order/layout is
/// owned by the surrounding toolbar. Actions must handle their asynchronous
/// failures, as the full view's QriibMeetingActions implementation does.
class QriibMeetingControls extends StatelessWidget {
  const QriibMeetingControls(
      {required this.state,
      required this.actions,
      this.ui = const QriibMeetingUiConfig(),
      this.audioOnly = false,
      this.isWhiteboardOpen = false,
      this.recordingBusy = false,
      this.recordingAvailable = false,
      super.key});
  final QriibMeetingState state;
  final QriibMeetingActions actions;
  final QriibMeetingUiConfig ui;
  final bool audioOnly, isWhiteboardOpen, recordingBusy, recordingAvailable;
  static const _inactiveControl = Color(0xff343842);
  static const _controlDimension = 56.0;
  QriibMeetingStyle? get _style => ui.style;
  Color get _accentColor =>
      _style?.accentColor ?? ui.accentColor ?? const Color(0xff8b5cf6);
  Color get _dangerColor =>
      _style?.dangerColor ?? ui.dangerColor ?? const Color(0xffef4444);
  @override
  Widget build(BuildContext context) => Wrap(
        alignment: switch (_style?.controls?.alignment) {
          MainAxisAlignment.start => WrapAlignment.start,
          MainAxisAlignment.end => WrapAlignment.end,
          MainAxisAlignment.center => WrapAlignment.center,
          MainAxisAlignment.spaceBetween => WrapAlignment.spaceBetween,
          MainAxisAlignment.spaceAround => WrapAlignment.spaceAround,
          _ => WrapAlignment.spaceEvenly,
        },
        spacing: 4,
        runSpacing: 8,
        children: [
          _controlButton(
            context,
            control: QriibMeetingControl.microphone,
            state: state,
            onPressed: () =>
                actions.setMicrophoneEnabled(!state.isMicrophoneEnabled),
            icon: _iconFor(
                QriibMeetingControl.microphone,
                state.isMicrophoneEnabled,
                state.isMicrophoneEnabled ? Icons.mic : Icons.mic_off),
            backgroundColor: _accentColor,
            isEnabled: state.isMicrophoneEnabled,
            defaultTooltip: state.isMicrophoneEnabled
                ? QriibMeetingStrings.of(context).text('Mute microphone')
                : QriibMeetingStrings.of(context).text('Unmute microphone'),
          ),
          if (!audioOnly)
            _controlButton(
              context,
              control: QriibMeetingControl.camera,
              state: state,
              onPressed: () => actions.setCameraEnabled(!state.isCameraEnabled),
              icon: _iconFor(QriibMeetingControl.camera, state.isCameraEnabled,
                  state.isCameraEnabled ? Icons.videocam : Icons.videocam_off),
              backgroundColor: _accentColor,
              isEnabled: state.isCameraEnabled,
              defaultTooltip: state.isCameraEnabled
                  ? QriibMeetingStrings.of(context).text('Turn camera off')
                  : QriibMeetingStrings.of(context).text('Turn camera on'),
            ),
          _controlButton(
            context,
            control: QriibMeetingControl.participants,
            state: state,
            onPressed: actions.showParticipants,
            icon: _iconFor(
                QriibMeetingControl.participants, true, Icons.people_outline),
            backgroundColor: _inactiveControl,
            defaultTooltip:
                QriibMeetingStrings.of(context).text('Participants'),
          ),
          if (ui.showWhiteboardControl)
            _controlButton(
              context,
              control: QriibMeetingControl.whiteboard,
              state: state,
              onPressed: actions.toggleWhiteboard,
              icon: _iconFor(
                QriibMeetingControl.whiteboard,
                isWhiteboardOpen,
                isWhiteboardOpen
                    ? FluentIcons.whiteboard_24_filled
                    : FluentIcons.whiteboard_24_regular,
              ),
              backgroundColor:
                  isWhiteboardOpen ? _accentColor : _inactiveControl,
              defaultTooltip: isWhiteboardOpen
                  ? QriibMeetingStrings.of(context).text('Close whiteboard')
                  : QriibMeetingStrings.of(context).text('Whiteboard'),
            ),
          if (ui.showRecordingControl)
            _controlButton(
              context,
              control: QriibMeetingControl.recording,
              state: state,
              onPressed: state.canControlRecording &&
                      !state.isRecordingPending &&
                      !recordingBusy &&
                      recordingAvailable &&
                      actions is QriibMeetingRecordingActions
                  ? () => state.isRecording
                      ? (actions as QriibMeetingRecordingActions)
                          .requestStopRecording()
                      : (actions as QriibMeetingRecordingActions)
                          .requestStartRecording()
                  : null,
              icon: _iconFor(
                  QriibMeetingControl.recording,
                  state.isRecording,
                  state.isRecording
                      ? Icons.stop_circle
                      : Icons.fiber_manual_record),
              backgroundColor:
                  state.isRecording ? _dangerColor : _inactiveControl,
              defaultTooltip: state.isRecordingPending
                  ? (state.isRecordingRequestAccepted
                      ? (state.isRecording
                          ? QriibMeetingStrings.of(context)
                              .text('Stop requested')
                          : QriibMeetingStrings.of(context)
                              .text('Start requested'))
                      : QriibMeetingStrings.of(context)
                          .text('Sending recording request'))
                  : (!state.canControlRecording ||
                          (!recordingAvailable ||
                              actions is! QriibMeetingRecordingActions))
                      ? (state.recordingUnavailableReason == null
                              ? null
                              : QriibMeetingStrings.of(context)
                                  .text(state.recordingUnavailableReason!)) ??
                          QriibMeetingStrings.of(context)
                              .text('Recording unavailable for this session')
                      : state.isRecording
                          ? QriibMeetingStrings.of(context)
                              .text('Stop recording')
                          : QriibMeetingStrings.of(context)
                              .text('Start recording'),
            ),
          _controlButton(
            context,
            control: QriibMeetingControl.leave,
            state: state,
            onPressed: () => actions.requestLeave(),
            icon: _iconFor(QriibMeetingControl.leave, true, Icons.call_end),
            defaultTooltip:
                QriibMeetingStrings.of(context).text('Leave meeting'),
            backgroundColor: _dangerColor,
          ),
        ],
      );

  Widget _controlButton(
    BuildContext context, {
    required QriibMeetingControl control,
    required QriibMeetingState state,
    required VoidCallback? onPressed,
    required IconData icon,
    required String defaultTooltip,
    Color? backgroundColor,
    bool isEnabled = true,
  }) {
    final style = _controlStyle(control);
    final iconBuilder = ui.controlIconBuilder;
    final tooltipBuilder = ui.controlTooltipBuilder;
    Widget iconWidget;
    String tooltip;
    try {
      iconWidget = iconBuilder?.call(context, control, state) ??
          Icon(icon, size: style?.iconSize, color: style?.foregroundColor);
    } catch (_) {
      iconWidget = Icon(icon);
    }
    try {
      tooltip = tooltipBuilder?.call(control, state) ??
          style?.tooltip ??
          defaultTooltip;
    } catch (_) {
      tooltip = defaultTooltip;
    }
    final resolvedBackgroundColor = style?.backgroundColor ??
        (!isEnabled
            ? style?.inactiveBackgroundColor ?? _inactiveControl
            : backgroundColor ?? _accentColor);
    final buttonStyle = style?.buttonStyle ??
        IconButton.styleFrom(
          minimumSize: const Size.square(_controlDimension),
          maximumSize: const Size.square(_controlDimension),
          backgroundColor: resolvedBackgroundColor,
          foregroundColor: style?.foregroundColor ?? Colors.white,
          padding: const EdgeInsets.all(14),
        );
    return IconButton.filled(
      tooltip: tooltip,
      style: buttonStyle,
      onPressed: onPressed,
      icon: control == QriibMeetingControl.recording && state.isRecordingPending
          ? SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: state.isRecording ? _dangerColor : _accentColor))
          : iconWidget,
    );
  }

  QriibMeetingControlStyle? _controlStyle(QriibMeetingControl control) =>
      switch (control) {
        QriibMeetingControl.microphone => _style?.controls?.microphone,
        QriibMeetingControl.camera => _style?.controls?.camera,
        QriibMeetingControl.participants => _style?.controls?.participants,
        QriibMeetingControl.whiteboard => _style?.controls?.whiteboard,
        QriibMeetingControl.recording => _style?.controls?.recording,
        QriibMeetingControl.leave => _style?.controls?.leave,
      };

  IconData _iconFor(
          QriibMeetingControl control, bool enabled, IconData fallback) =>
      (enabled
          ? _controlStyle(control)?.enabledIcon
          : _controlStyle(control)?.disabledIcon) ??
      fallback;
}

/// Renders a Qriib video handle without exposing engine types to the caller.
class QriibParticipantVideo extends StatelessWidget {
  const QriibParticipantVideo({required this.track, super.key});
  final QriibVideoTrackHandle track;
  @override
  Widget build(BuildContext context) =>
      engine.VideoTrackRenderer(track.engineTrack as engine.VideoTrack,
          fit: engine.VideoViewFit.cover);
}
