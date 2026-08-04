import 'package:flutter/material.dart';

import '../meetings/qriib_meeting_configuration.dart';
import '../meetings/qriib_meeting_session.dart';
import 'meeting_engine.dart';

/// The premium, customizable Qriib meeting presentation.
class QriibMeetingView extends StatefulWidget {
  const QriibMeetingView({
    super.key,
    required this.session,
    this.configuration = const QriibMeetingConfiguration(),
  });

  final QriibMeetingSession session;
  final QriibMeetingConfiguration configuration;

  @override
  State<QriibMeetingView> createState() => _QriibMeetingViewState();
}

class _QriibMeetingViewState extends State<QriibMeetingView> {
  bool _left = false;

  Future<void> _setCameraEnabled(bool enabled) async {
    await widget.session.setCameraEnabled(enabled);
    widget.configuration.onCameraChanged?.call(widget.session, enabled);
  }

  Future<void> _setMicrophoneEnabled(bool enabled) async {
    await widget.session.setMicrophoneEnabled(enabled);
    widget.configuration.onMicrophoneChanged?.call(widget.session, enabled);
  }

  Future<void> _leave() async {
    if (_left) return;
    final allowed = await widget.configuration.onLeaveRequested?.call(
          widget.session,
        ) ??
        true;
    if (!allowed || _left) return;
    _left = true;
    await widget.session.leave();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    if (!_left) widget.session.leave();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final configuration = widget.configuration;
    final theme = configuration.theme;
    return Scaffold(
      backgroundColor: theme.backgroundColor,
      body: SafeArea(
        child: ValueListenableBuilder<QriibMeetingState>(
          valueListenable: widget.session.state,
          builder: (context, state, _) => Column(
            children: [
              if (configuration.showTopBar)
                configuration.topBarBuilder?.call(
                      context,
                      state,
                      widget.session,
                    ) ??
                    _DefaultTopBar(
                      title: configuration.title,
                      participantCount: state.participants.length,
                      theme: theme,
                    ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = _columnsFor(
                      participants: state.participants.length,
                      width: constraints.maxWidth,
                    );
                    return GridView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: columns == 1 ? 0.82 : 0.92,
                      ),
                      itemCount: state.participants.length,
                      itemBuilder: (context, index) {
                        final participant = state.participants[index];
                        final video = widget.session.videoViewFor(participant);
                        return configuration.participantBuilder?.call(
                              context,
                              participant,
                              video,
                              widget.session,
                            ) ??
                            _DefaultParticipantTile(
                              participant: participant,
                              video: video,
                              showName: configuration.showParticipantNames,
                              cameraEnabled: state.cameraEnabled,
                              theme: theme,
                            );
                      },
                    );
                  },
                ),
              ),
              configuration.controlsBuilder?.call(
                    context,
                    state,
                    widget.session,
                  ) ??
                  _DefaultControls(
                    state: state,
                    configuration: configuration,
                    onCameraPressed: _setCameraEnabled,
                    onMicrophonePressed: _setMicrophoneEnabled,
                    onLeavePressed: _leave,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

int _columnsFor({required int participants, required double width}) {
  if (participants <= 1) return 1;
  if (width >= 1100 && participants >= 3) return 3;
  return 2;
}

class _DefaultTopBar extends StatelessWidget {
  const _DefaultTopBar({
    required this.title,
    required this.participantCount,
    required this.theme,
  });

  final String title;
  final int participantCount;
  final QriibMeetingTheme theme;

  @override
  Widget build(BuildContext context) => Padding(
        key: const Key('qriib-meeting-top-bar'),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: theme.primaryColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                      color: theme.primaryColor.withValues(alpha: 0.5),
                      blurRadius: 12),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(title, style: theme.topBarTextStyle)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: theme.surfaceColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.people_alt_rounded,
                      color: Colors.white, size: 16),
                  const SizedBox(width: 6),
                  Text('$participantCount', style: theme.participantNameStyle),
                ],
              ),
            ),
          ],
        ),
      );
}

class _DefaultParticipantTile extends StatelessWidget {
  const _DefaultParticipantTile({
    required this.participant,
    required this.video,
    required this.showName,
    required this.cameraEnabled,
    required this.theme,
  });

  final QriibMeetingParticipant participant;
  final Widget video;
  final bool showName;
  final bool cameraEnabled;
  final QriibMeetingTheme theme;

  @override
  Widget build(BuildContext context) => Container(
        key: Key(participant.isLocal
            ? 'qriib-local-participant'
            : 'qriib-remote-participant-${participant.id}'),
        decoration: BoxDecoration(
          color: theme.tileColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(23),
          child: Stack(
            fit: StackFit.expand,
            children: [
              video,
              if (participant.isLocal && !cameraEnabled)
                Center(
                  child: CircleAvatar(
                    radius: 34,
                    backgroundColor: theme.primaryColor.withValues(alpha: 0.22),
                    child: Text(
                      participant.label.isEmpty
                          ? '?'
                          : participant.label.characters.first.toUpperCase(),
                      style: TextStyle(
                        color: theme.primaryColor,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xB8000000)],
                    stops: [0.52, 1],
                  ),
                ),
              ),
              if (showName)
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 12,
                  child: Text(
                    participant.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.participantNameStyle,
                  ),
                ),
            ],
          ),
        ),
      );
}

class _DefaultControls extends StatelessWidget {
  const _DefaultControls({
    required this.state,
    required this.configuration,
    required this.onCameraPressed,
    required this.onMicrophonePressed,
    required this.onLeavePressed,
  });

  final QriibMeetingState state;
  final QriibMeetingConfiguration configuration;
  final ValueChanged<bool> onCameraPressed;
  final ValueChanged<bool> onMicrophonePressed;
  final VoidCallback onLeavePressed;

  @override
  Widget build(BuildContext context) {
    final theme = configuration.theme;
    return Padding(
      key: const Key('qriib-meeting-controls'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.surfaceColor,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (configuration.showCameraControl)
                _ControlButton(
                  key: const Key('qriib-toggle-camera'),
                  icon: state.cameraEnabled
                      ? theme.cameraOnIcon
                      : theme.cameraOffIcon,
                  color:
                      state.cameraEnabled ? theme.primaryColor : Colors.white24,
                  onPressed: () => onCameraPressed(!state.cameraEnabled),
                ),
              if (configuration.showMicrophoneControl) ...[
                if (configuration.showCameraControl) const SizedBox(width: 10),
                _ControlButton(
                  key: const Key('qriib-toggle-microphone'),
                  icon: state.microphoneEnabled
                      ? theme.microphoneOnIcon
                      : theme.microphoneOffIcon,
                  color: state.microphoneEnabled
                      ? theme.primaryColor
                      : Colors.white24,
                  onPressed: () =>
                      onMicrophonePressed(!state.microphoneEnabled),
                ),
              ],
              if (configuration.showLeaveControl) ...[
                if (configuration.showCameraControl ||
                    configuration.showMicrophoneControl)
                  const SizedBox(width: 10),
                _ControlButton(
                  key: const Key('qriib-leave-meeting'),
                  icon: theme.leaveIcon,
                  color: theme.dangerColor,
                  onPressed: onLeavePressed,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({
    super.key,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 54,
            height: 54,
            child: Icon(icon, color: Colors.white),
          ),
        ),
      );
}

/// Backwards-compatible internal route while QriibMeetings is migrated.
class MeetingScreen extends StatelessWidget {
  MeetingScreen({super.key, required MeetingEngineSession session})
      : _session = createQriibMeetingSession(session);

  final QriibMeetingSession _session;

  @override
  Widget build(BuildContext context) => QriibMeetingView(session: _session);
}
