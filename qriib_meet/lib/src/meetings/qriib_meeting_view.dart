import 'package:flutter/material.dart';

import '../qriibkit/qriibkit_client.dart' as engine;
import 'qriib_meeting_models.dart';
import 'qriib_meeting_session.dart';
import 'qriib_meeting_ui.dart';

/// The embedded Qriib meeting experience.
class QriibMeetingView extends StatefulWidget {
  const QriibMeetingView({
    required this.session,
    this.roomId,
    this.ui,
    this.onClosed,
    super.key,
  });

  final QriibMeetingSession session;
  final String? roomId;
  final QriibMeetingUiConfig? ui;
  final VoidCallback? onClosed;

  @override
  State<QriibMeetingView> createState() => _QriibMeetingViewState();
}

class _QriibMeetingViewState extends State<QriibMeetingView> {
  var _closed = false;

  Future<void> _leave({bool endForAll = false}) async {
    if (_closed) return;
    _closed = true;
    if (endForAll && widget.roomId != null) {
      await widget.session.endForAll(roomId: widget.roomId!);
    } else {
      await widget.session.leave();
    }
    if (!mounted) return;
    widget.onClosed?.call();
  }

  Future<void> _confirmLeave() async {
    final action = await showDialog<_QriibExitAction>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave meeting?'),
        content: const Text('Your camera and microphone will disconnect.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          if (widget.roomId != null)
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, _QriibExitAction.endForAll),
              child: const Text('End for everyone'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(context, _QriibExitAction.leave),
            child: const Text('Leave meeting'),
          ),
        ],
      ),
    );
    if (action != null) {
      await _leave(endForAll: action == _QriibExitAction.endForAll);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (_, __) => _confirmLeave(),
        child: StreamBuilder<QriibMeetingState>(
          stream: widget.session.states,
          initialData: widget.session.state,
          builder: (context, snapshot) {
            final state = snapshot.data!;
            return Scaffold(
              backgroundColor: const Color(0xff101216),
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                foregroundColor: Colors.white,
                title: Text(
                    '${state.participants.length} participant${state.participants.length == 1 ? '' : 's'}'),
              ),
              body: GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 360,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.78,
                ),
                itemCount: state.participants.length,
                itemBuilder: (context, index) => _ParticipantTile(
                  participant: state.participants[index],
                ),
              ),
              bottomNavigationBar: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton.filled(
                        tooltip: state.isMicrophoneEnabled
                            ? 'Mute microphone'
                            : 'Unmute microphone',
                        onPressed: () => widget.session
                            .setMicrophoneEnabled(!state.isMicrophoneEnabled),
                        icon: Icon(state.isMicrophoneEnabled
                            ? Icons.mic
                            : Icons.mic_off),
                      ),
                      IconButton.filled(
                        tooltip: state.isCameraEnabled
                            ? 'Turn camera off'
                            : 'Turn camera on',
                        onPressed: () => widget.session
                            .setCameraEnabled(!state.isCameraEnabled),
                        icon: Icon(state.isCameraEnabled
                            ? Icons.videocam
                            : Icons.videocam_off),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Participants',
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          builder: (_) => ListView(
                            children: state.participants
                                .map((participant) =>
                                    ListTile(title: Text(participant.name)))
                                .toList(),
                          ),
                        ),
                        icon: const Icon(Icons.people_outline),
                      ),
                      IconButton.filled(
                        tooltip: 'Leave meeting',
                        style:
                            IconButton.styleFrom(backgroundColor: Colors.red),
                        onPressed: _confirmLeave,
                        icon: const Icon(Icons.call_end),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
}

enum _QriibExitAction { leave, endForAll }

class _ParticipantTile extends StatelessWidget {
  const _ParticipantTile({required this.participant});

  final QriibMeetingParticipant participant;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: ColoredBox(
          color: const Color(0xff21242a),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (participant.videoTrack case final video?)
                engine.VideoTrackRenderer(
                  video.engineTrack as engine.VideoTrack,
                  fit: engine.VideoViewFit.cover,
                )
              else
                Center(
                  child: CircleAvatar(
                    radius: 42,
                    child: Text(participant.name.isEmpty
                        ? '?'
                        : participant.name[0].toUpperCase()),
                  ),
                ),
              Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(participant.name,
                      style: const TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      );
}
