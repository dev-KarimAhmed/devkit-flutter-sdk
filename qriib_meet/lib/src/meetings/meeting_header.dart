import 'dart:async';
import 'package:flutter/material.dart';
import 'meeting_components.dart';
import 'qriib_meeting_configuration.dart';

String _formatElapsed(Duration duration) {
  String two(int value) => value.toString().padLeft(2, '0');
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  final seconds = duration.inSeconds.remainder(60);
  return hours > 0
      ? '${two(hours)}:${two(minutes)}:${two(seconds)}'
      : '${two(minutes)}:${two(seconds)}';
}

/// Ticks once a second and rebuilds only itself, so the meeting clock never
/// forces the video tree to rebuild.
class _ElapsedTimer extends StatefulWidget {
  const _ElapsedTimer(
      {super.key, required this.stopwatch, required this.style});

  final Stopwatch stopwatch;
  final TextStyle style;

  @override
  State<_ElapsedTimer> createState() => _ElapsedTimerState();
}

class _ElapsedTimerState extends State<_ElapsedTimer> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Text(_formatElapsed(widget.stopwatch.elapsed), style: widget.style);
}

/// Slides chrome off-screen and ignores its pointer events while hidden.
/// Header used by the ready-made screen and by custom meeting layouts.
class MeetingHeader extends StatelessWidget {
  const MeetingHeader(
      {super.key,
      required this.state,
      required this.configuration,
      this.elapsed,
      required this.onParticipantsPressed,
      required this.onAudioPressed});
  final QriibMeetingState state;
  final QriibMeetingConfiguration configuration;
  final Stopwatch? elapsed;
  final VoidCallback onParticipantsPressed, onAudioPressed;

  @override
  Widget build(BuildContext context) {
    final theme = configuration.theme;
    return SizedBox(
        height: configuration.ui.topBarHeight,
        child: Padding(
            key: const Key('qriib-meeting-top-bar'),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: theme.chromeColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(
                              start: 8, end: 8),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.info_outline,
                                size: 16, color: theme.foregroundColor),
                            const SizedBox(width: 6),
                            Flexible(
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 190),
                                child: Text(configuration.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.topBarTextStyle.copyWith(
                                        fontFamily: theme.fontFamily,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600)),
                              ),
                            ),
                          ]),
                        ),
                      ),
                      if (elapsed == null &&
                          state.recordingStatus == QriibRecordingStatus.active)
                        RecordingBadge(
                            status: state.recordingStatus,
                            theme: theme,
                            label: configuration.texts.recordingInProgress),
                      if (elapsed != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 6),
                          decoration: BoxDecoration(
                            color: (state.recordingStatus ==
                                        QriibRecordingStatus.active
                                    ? theme.dangerColor
                                    : theme.foregroundColor)
                                .withValues(alpha: .06),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            if (state.recordingStatus ==
                                QriibRecordingStatus.active) ...[
                              RecordingBadge(
                                  status: state.recordingStatus,
                                  theme: theme,
                                  label:
                                      configuration.texts.recordingInProgress),
                              const SizedBox(width: 6),
                            ],
                            _ElapsedTimer(
                                key: const Key('qriib-meeting-timer'),
                                stopwatch: elapsed!,
                                style: theme.participantNameStyle.copyWith(
                                    fontFamily: theme.fontFamily,
                                    color: theme.secondaryForegroundColor,
                                    fontSize: 11)),
                          ]),
                        ),
                    ]),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (configuration.showAudioDeviceControl &&
                  (state.canSelectSpecificDevice ||
                      state.canToggleSpeakerphone)) ...[
                Tooltip(
                    message: configuration.texts.audio,
                    child: Material(
                        color: state.speakerOn
                            ? theme.foregroundColor.withValues(alpha: .28)
                            : theme.chromeColor,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: IconButton(
                            key: const Key('qriib-toggle-audio-route'),
                            constraints: const BoxConstraints.tightFor(
                                width: 32, height: 32),
                            padding: EdgeInsets.zero,
                            style: IconButton.styleFrom(
                                minimumSize: const Size(32, 32),
                                tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap),
                            onPressed: onAudioPressed,
                            icon: Icon(theme.audioIcon,
                                color: theme.foregroundColor, size: 16)))),
                const SizedBox(width: 8),
              ],
              if (configuration.showParticipantsList)
                Tooltip(
                    message: configuration.texts.participants,
                    child: Material(
                        color: theme.chromeColor,
                        borderRadius: BorderRadius.circular(999),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                            key: const Key('qriib-participants-badge'),
                            onTap: onParticipantsPressed,
                            child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 7),
                                child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(theme.participantsIcon,
                                          size: 16,
                                          color: theme.foregroundColor),
                                      const SizedBox(width: 6),
                                      Text('${state.participants.length}',
                                          style: TextStyle(
                                              color: theme.foregroundColor,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700)),
                                    ]))))),
            ])));
  }
}
