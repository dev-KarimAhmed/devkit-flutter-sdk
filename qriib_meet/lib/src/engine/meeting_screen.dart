import 'package:flutter/material.dart';

import 'meeting_engine.dart';

class MeetingScreen extends StatefulWidget {
  const MeetingScreen({super.key, required this.session});

  final MeetingEngineSession session;

  @override
  State<MeetingScreen> createState() => _MeetingScreenState();
}

class _MeetingScreenState extends State<MeetingScreen> {
  bool _left = false;

  Future<void> _leave() async {
    if (_left) return;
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
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: ValueListenableBuilder<MeetingSessionState>(
            valueListenable: widget.session.state,
            builder: (context, state, _) => Column(
              children: [
                Expanded(
                  child: GridView.count(
                    crossAxisCount: state.participants.length > 1 ? 2 : 1,
                    children: [
                      for (final participant in state.participants)
                        Container(
                          key: Key(participant.isLocal
                              ? 'qriib-local-participant'
                              : 'qriib-remote-participant'),
                          margin: const EdgeInsets.all(4),
                          color: Colors.grey.shade900,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: widget.session.videoViewFor(participant),
                              ),
                              Positioned(
                                left: 12,
                                bottom: 12,
                                child: Text(
                                  participant.label,
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        key: const Key('qriib-toggle-camera'),
                        color: Colors.white,
                        icon: Icon(state.cameraEnabled
                            ? Icons.videocam
                            : Icons.videocam_off),
                        onPressed: () => widget.session
                            .setCameraEnabled(!state.cameraEnabled),
                      ),
                      IconButton(
                        key: const Key('qriib-toggle-microphone'),
                        color: Colors.white,
                        icon: Icon(state.microphoneEnabled
                            ? Icons.mic
                            : Icons.mic_off),
                        onPressed: () => widget.session
                            .setMicrophoneEnabled(!state.microphoneEnabled),
                      ),
                      IconButton(
                        key: const Key('qriib-leave-meeting'),
                        color: Colors.red,
                        icon: const Icon(Icons.call_end),
                        onPressed: _leave,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
