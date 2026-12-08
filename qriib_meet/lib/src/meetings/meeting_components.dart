import 'package:flutter/material.dart';

import 'qriib_meeting_configuration.dart';
import 'qriib_meeting_texts.dart';
import 'qriib_meeting_ui.dart';

/// Participant gallery with a spotlight and filmstrip during screen sharing.
class Grid extends StatelessWidget {
  const Grid(
      {super.key,
      required this.participants,
      required this.tileBuilder,
      this.ui = const QriibMeetingUi(),
      this.animationDuration = const Duration(milliseconds: 220),
      this.padding = EdgeInsets.zero,
      this.semanticLabel = 'Gallery view'});
  final List<QriibMeetingParticipant> participants;
  final Widget Function(BuildContext context,
      QriibMeetingParticipant participant, bool compact) tileBuilder;
  final QriibMeetingUi ui;
  final Duration animationDuration;
  final EdgeInsets padding;
  final String semanticLabel;
  @override
  Widget build(BuildContext context) => Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: _gallery(context));
  Widget _gallery(BuildContext context) {
    QriibMeetingParticipant? sharing;
    for (final participant in participants) {
      if (participant.isScreenSharing) {
        sharing = participant;
        break;
      }
    }
    if (sharing != null) {
      final others = participants
          .where((participant) => participant.id != sharing!.id)
          .toList(growable: false);
      final insets = padding;
      return AnimatedPadding(
        key: const Key('qriib-gallery-view'),
        duration: animationDuration,
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.only(top: insets.top, bottom: insets.bottom),
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: KeyedSubtree(
                    key: const Key('qriib-screen-share-spotlight'),
                    child: tileBuilder(context, sharing, false)),
              ),
            ),
            if (others.isNotEmpty)
              SizedBox(
                height: 96,
                child: ListView.separated(
                  key: const Key('qriib-screen-share-filmstrip'),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: others.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final participant = others[index];
                    return SizedBox(
                      width: 96,
                      child: KeyedSubtree(
                          key: _participantKey(participant),
                          child: tileBuilder(context, participant, true)),
                    );
                  },
                ),
              ),
          ],
        ),
      );
    }
    return LayoutBuilder(
      key: const Key('qriib-gallery-view'),
      builder: (context, constraints) {
        final columns = ui.galleryColumns ??
            _columnsFor(
              participants: participants.length,
              width: constraints.maxWidth,
            );
        return GridView.builder(
          padding: padding,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: ui.tileGap,
            crossAxisSpacing: ui.tileGap,
            childAspectRatio: ui.galleryAspectRatio,
          ),
          itemCount: participants.length,
          itemBuilder: (context, index) {
            final participant = participants[index];
            return KeyedSubtree(
                key: _participantKey(participant),
                child: tileBuilder(context, participant, false));
          },
        );
      },
    );
  }
}

Key _participantKey(QriibMeetingParticipant participant) => Key(
      participant.isLocal
          ? 'qriib-local-participant'
          : 'qriib-remote-participant-${participant.id}',
    );

int _columnsFor({required int participants, required double width}) {
  if (participants <= 1) return 1;
  if (width >= 1100 && participants >= 3) return 3;
  return 2;
}

/// Indicates a recording confirmed active by the meeting.
class RecordingBadge extends StatelessWidget {
  const RecordingBadge(
      {super.key,
      required this.status,
      this.label = 'Recording',
      this.theme = const QriibMeetingTheme()});
  final QriibRecordingStatus status;
  final String label;
  final QriibMeetingTheme theme;
  @override
  Widget build(BuildContext context) => status == QriibRecordingStatus.active
      ? Semantics(
          container: true,
          liveRegion: true,
          label: label,
          child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                  color: theme.dangerColor, shape: BoxShape.circle)))
      : const SizedBox.shrink();
}

// Same stable palette selection as the meeting tool (global meeting scope).
(Color, Color) _avatarColors(String participantId) {
  const palette = [
    (Color(0xFF222222), Color(0xFFEEEEEE)),
    (Color(0xFF381525), Color(0xFFFDD3E8)),
    (Color(0xFF391714), Color(0xFFFBD3CB)),
    (Color(0xFF2D2305), Color(0xFFF6EEB4)),
    (Color(0xFF0F2E22), Color(0xFFADF0D4)),
    (Color(0xFF082C36), Color(0xFFB6ECF7)),
    (Color(0xFF0D2847), Color(0xFFC2E6FF)),
    (Color(0xFF291F43), Color(0xFFE2DDFE)),
    (Color(0xFF301C3B), Color(0xFFECD9FA)),
  ];
  var hash = 0x811C9DC5;
  for (final unit in 'avatar-v1|global-meeting|$participantId'.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  hash ^= hash >> 16;
  hash = (hash * 0x7FEB352D) & 0xFFFFFFFF;
  hash ^= hash >> 15;
  hash = (hash * 0x846CA68B) & 0xFFFFFFFF;
  hash ^= hash >> 16;
  return palette[(hash & 0x7FFFFFFF) % palette.length];
}

class VideoTile extends StatelessWidget {
  const VideoTile(
      {super.key,
      required this.participant,
      required this.video,
      this.showName = true,
      this.videoAvailable = true,
      this.compact = false,
      this.theme = const QriibMeetingTheme(),
      this.ui = const QriibMeetingUi(),
      this.texts = const QriibMeetingTexts(),
      this.onTap,
      this.onLongPress});
  final QriibMeetingParticipant participant;
  final Widget video;
  final bool showName, videoAvailable, compact;
  final QriibMeetingTheme theme;
  final QriibMeetingUi ui;
  final QriibMeetingTexts texts;
  final VoidCallback? onTap, onLongPress;
  @override
  Widget build(BuildContext context) => Semantics(
      container: true,
      explicitChildNodes: true,
      label: participant.isLocal
          ? texts.localParticipant(participant.label)
          : participant.label,
      child: _content(context));
  Widget _content(BuildContext context) {
    final radius = compact ? ui.compactTileRadius : ui.tileRadius;
    final avatar = !participant.isScreenSharing &&
        (!videoAvailable || !participant.isCameraEnabled);
    final label = participant.isLocal
        ? texts.localParticipant(participant.label)
        : participant.label;
    final poor = participant.connectionQuality == QriibConnectionQuality.poor ||
        participant.connectionQuality == QriibConnectionQuality.lost;
    return GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            decoration: BoxDecoration(
                color: theme.tileColor,
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                    color: participant.isSpeaking
                        ? theme.speakingColor
                        : Colors.transparent,
                    width: participant.isSpeaking ? 2 : 0),
                boxShadow: participant.isSpeaking
                    ? [
                        BoxShadow(
                            color: theme.speakingColor.withValues(alpha: .14),
                            blurRadius: 14,
                            spreadRadius: -5)
                      ]
                    : null),
            child: ClipRRect(
                borderRadius: BorderRadius.circular(radius),
                child: Stack(fit: StackFit.expand, children: [
                  if (!avatar) video,
                  if (avatar)
                    LayoutBuilder(builder: (context, bounds) {
                      final diameter =
                          (bounds.biggest.shortestSide * .4).clamp(64.0, 180.0);
                      final initials = participant.label
                          .trim()
                          .split(RegExp(r'\s+'))
                          .where((s) => s.isNotEmpty)
                          .take(2)
                          .map((s) => s.characters.first)
                          .join()
                          .toUpperCase();
                      return Center(
                          child: Container(
                              width: diameter,
                              height: diameter,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: theme.avatarColor ??
                                      _avatarColors(participant.id).$1,
                                  border: Border.all(
                                      color: Colors.black.withValues(alpha: .3),
                                      width: diameter * .05)),
                              child: Text(initials.isEmpty ? '?' : initials,
                                  style: TextStyle(
                                      fontFamily: theme.fontFamily,
                                      fontFamilyFallback:
                                          theme.avatarFontFamilyFallback,
                                      color: theme.avatarForegroundColor ??
                                          _avatarColors(participant.id).$2,
                                      fontSize: diameter * .4,
                                      fontWeight: FontWeight.w500))));
                    }),
                  if (poor)
                    Positioned(
                        top: 10,
                        right: 10,
                        child: Icon(
                            key: const Key('qriib-connection-quality'),
                            participant.connectionQuality ==
                                    QriibConnectionQuality.lost
                                ? Icons
                                    .signal_cellular_connected_no_internet_0_bar
                                : Icons.signal_cellular_alt_2_bar,
                            size: 16,
                            color: theme.dangerColor)),
                  if (showName || !participant.isMicrophoneEnabled)
                    PositionedDirectional(
                        start: 10,
                        end: 10,
                        bottom: 10,
                        child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Container(
                                height: 24,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 4),
                                decoration: BoxDecoration(
                                    color: theme.nameplateColor,
                                    borderRadius: BorderRadius.circular(999)),
                                child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (!participant.isMicrophoneEnabled) ...[
                                        Icon(theme.microphoneOffIcon,
                                            key: const Key(
                                                'qriib-mic-muted-badge'),
                                            color: theme.dangerColor,
                                            size: 12),
                                        const SizedBox(width: 4)
                                      ],
                                      if (participant.isScreenSharing) ...[
                                        Icon(theme.screenShareOffIcon,
                                            color: theme.foregroundColor,
                                            size: 12),
                                        const SizedBox(width: 4)
                                      ],
                                      if (showName)
                                        Flexible(
                                            child: Text(label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme
                                                    .participantNameStyle
                                                    .copyWith(
                                                        fontFamily:
                                                            theme.fontFamily))),
                                    ])))),
                ]))));
  }
}

/// Renders the primary and secondary meeting actions in the supplied order.
class Toolbar extends StatelessWidget {
  const Toolbar(
      {super.key,
      this.semanticLabel = "Meeting controls",
      this.configuration = const QriibMeetingConfiguration(),
      required this.primary,
      required this.secondary,
      required this.expanded,
      required this.onExpand});
  final String semanticLabel;
  final QriibMeetingConfiguration configuration;
  final List<QriibMeetingControlData> primary, secondary;
  final bool expanded;
  final VoidCallback onExpand;

  Widget _button(BuildContext context, QriibMeetingControlData data,
      {bool label = false}) {
    final child = _ControlButton(
        data: data,
        theme: configuration.theme,
        ui: configuration.ui,
        showLabel: label || configuration.ui.showControlLabels);
    return configuration.controlBuilder?.call(context, data, child) ?? child;
  }

  @override
  Widget build(BuildContext context) => Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: _content(context));
  Widget _content(BuildContext context) {
    final ui = configuration.ui, theme = configuration.theme;
    final canExpand = ui.enableDockExpansion && secondary.isNotEmpty;
    return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: ui.dockMaxWidth),
        child: Material(
            color: expanded ? theme.dockColor : Colors.transparent,
            borderRadius: BorderRadius.circular(ui.sheetRadius),
            child: Column(
                key: const Key('qriib-meeting-controls'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (canExpand && ui.showDockHandle)
                    Semantics(
                        button: true,
                        label: expanded
                            ? configuration.texts.close
                            : configuration.texts.more,
                        child: GestureDetector(
                            key: const Key('qriib-dock-handle'),
                            behavior: HitTestBehavior.opaque,
                            onTap: onExpand,
                            onVerticalDragEnd: (details) {
                              if ((details.primaryVelocity ?? 0).abs() > 50) {
                                if ((details.primaryVelocity! < 0) !=
                                    expanded) {
                                  onExpand();
                                }
                              }
                            },
                            child: SizedBox(
                                height: 20,
                                width: double.infinity,
                                child: Center(
                                    child: Container(
                                        width: 32,
                                        height: 4,
                                        decoration: BoxDecoration(
                                            color: theme
                                                .secondaryForegroundColor
                                                .withValues(alpha: .35),
                                            borderRadius: BorderRadius.circular(
                                                999))))))),
                  SizedBox(
                      height: ui.dockHeight -
                          (canExpand && ui.showDockHandle ? 20 : 0) +
                          (ui.showControlLabels ? 20 : 0),
                      child: LayoutBuilder(builder: (context, constraints) {
                        final minimumWidth =
                            primary.length * ui.controlSize + 32;
                        final row = Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              for (final action in primary)
                                _button(context, action)
                            ]);
                        return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: minimumWidth > constraints.maxWidth
                                ? SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: SizedBox(
                                        width: minimumWidth - 32, child: row))
                                : row);
                      })),
                  if (expanded && canExpand)
                    ConstrainedBox(
                        key: const Key('qriib-expanded-actions'),
                        constraints: BoxConstraints(
                            maxHeight: MediaQuery.sizeOf(context).height * .28),
                        child: SingleChildScrollView(
                            child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 12, 16, 20),
                                child: Wrap(
                                    spacing: 16,
                                    runSpacing: 16,
                                    alignment: WrapAlignment.center,
                                    children: [
                                      for (final action in secondary)
                                        SizedBox(
                                            width: 88,
                                            child: _button(context, action,
                                                label: true))
                                    ])))),
                ])));
  }
}

String _controlKey(QriibMeetingControl id) => switch (id) {
      QriibMeetingControl.camera => 'qriib-toggle-camera',
      QriibMeetingControl.microphone => 'qriib-toggle-microphone',
      QriibMeetingControl.chat => 'qriib-open-chat',
      QriibMeetingControl.raiseHand => 'qriib-raise-hand',
      QriibMeetingControl.leave => 'qriib-leave-meeting',
      QriibMeetingControl.screenShare => 'qriib-toggle-screen-share',
      QriibMeetingControl.recording => 'qriib-toggle-recording',
      QriibMeetingControl.switchCamera => 'qriib-switch-camera',
      QriibMeetingControl.audioDevices => 'qriib-toggle-audio-route',
      QriibMeetingControl.participants => 'qriib-participants-badge',
      QriibMeetingControl.viewMode => 'qriib-toggle-view-mode',
      QriibMeetingControl.tools => 'qriib-meeting-tools',
    };

class _ControlButton extends StatelessWidget {
  const _ControlButton(
      {required this.data,
      required this.theme,
      required this.ui,
      this.showLabel = false});
  final QriibMeetingControlData data;
  final QriibMeetingTheme theme;
  final QriibMeetingUi ui;
  final bool showLabel;
  @override
  Widget build(BuildContext context) {
    final foreground = data.active && !data.destructive
        ? theme.onActiveControlColor
        : theme.foregroundColor;
    final background = data.destructive
        ? theme.dangerColor
        : data.active
            ? theme.activeControlColor
            : theme.controlColor;
    final enabled = data.onPressed != null && !data.busy;
    return Tooltip(
        message: data.label,
        child: Semantics(
            label: data.label,
            button: true,
            enabled: enabled,
            toggled: data.active,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Stack(clipBehavior: Clip.none, children: [
                Material(
                    color: background,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                        key: Key(_controlKey(data.id)),
                        onTap: enabled ? data.onPressed : null,
                        child: SizedBox.square(
                            dimension: ui.controlSize,
                            child:
                                Stack(alignment: Alignment.center, children: [
                              Opacity(
                                  opacity: enabled ? 1 : .46,
                                  child: Icon(data.icon,
                                      color: foreground,
                                      size: ui.controlIconSize)),
                              if (data.busy)
                                SizedBox.square(
                                    dimension: ui.controlSize - 14,
                                    child: CircularProgressIndicator(
                                        color: foreground, strokeWidth: 2)),
                            ])))),
                if (data.badge != null)
                  Positioned(
                      top: -1,
                      right: -1,
                      child: CircleAvatar(
                          radius: 6, backgroundColor: theme.dangerColor)),
              ]),
              if (showLabel)
                Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(data.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 11, color: theme.foregroundColor))),
            ])));
  }
}

/// Lists everyone in the meeting with their live mic/camera state.
class ParticipantList extends StatelessWidget {
  const ParticipantList(
      {super.key,
      required this.session,
      this.theme = const QriibMeetingTheme(),
      this.texts = const QriibMeetingTexts()});

  final QriibMeetingSession session;
  final QriibMeetingTheme theme;
  final QriibMeetingTexts texts;

  static Future<void> show(BuildContext context, QriibMeetingSession session,
          QriibMeetingTheme theme, QriibMeetingTexts texts,
          {QriibMeetingConfiguration? configuration}) =>
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: theme.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(configuration?.ui.sheetRadius ?? 28)),
        ),
        isScrollControlled: true,
        builder: (context) {
          final child =
              ParticipantList(session: session, theme: theme, texts: texts);
          return Theme(
              data: theme.materialTheme,
              child: Material(
                  type: MaterialType.transparency,
                  child: Builder(
                      builder: (context) =>
                          configuration?.participantsBuilder?.call(
                              context, session.state.value, session, child) ??
                          child)));
        },
      );

  @override
  Widget build(BuildContext context) => Semantics(
      container: true,
      explicitChildNodes: true,
      label: texts.participants,
      child: _content(context));
  Widget _content(BuildContext context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.6,
          ),
          child: ValueListenableBuilder<QriibMeetingState>(
            valueListenable: session.state,
            builder: (context, state, _) => ListView(
              key: const Key('qriib-participants-sheet'),
              shrinkWrap: true,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Text(
                    texts.participantsCount(state.participants.length),
                    style: theme.topBarTextStyle,
                  ),
                ),
                for (final participant in state.participants)
                  ListTile(
                    key: Key('qriib-participant-row-${participant.id}'),
                    leading: CircleAvatar(
                      backgroundColor:
                          theme.primaryColor.withValues(alpha: 0.22),
                      child: Text(
                        participant.label.isEmpty
                            ? '?'
                            : participant.label.characters.first.toUpperCase(),
                        style: TextStyle(
                          color: theme.primaryColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    title: Text(
                      participant.isLocal
                          ? texts.localParticipant(participant.label)
                          : participant.label,
                      style: TextStyle(color: theme.foregroundColor),
                    ),
                    subtitle: participant.isScreenSharing
                        ? Text(texts.sharingScreen,
                            style: TextStyle(color: theme.primaryColor))
                        : null,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          participant.isMicrophoneEnabled
                              ? theme.microphoneOnIcon
                              : theme.microphoneOffIcon,
                          size: 20,
                          color: participant.isMicrophoneEnabled
                              ? theme.secondaryForegroundColor
                              : theme.dangerColor,
                        ),
                        const SizedBox(width: 12),
                        Icon(
                          participant.isCameraEnabled
                              ? theme.cameraOnIcon
                              : theme.cameraOffIcon,
                          size: 20,
                          color: participant.isCameraEnabled
                              ? theme.secondaryForegroundColor
                              : theme.dangerColor,
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      );
}
