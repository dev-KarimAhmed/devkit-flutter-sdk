import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';

import 'example_support.dart';

class StartScheduledRoomExample extends StatefulWidget {
  const StartScheduledRoomExample({required this.qriib, super.key});

  final QriibMeetClient qriib;

  @override
  State<StartScheduledRoomExample> createState() =>
      _StartScheduledRoomExampleState();
}

class _StartScheduledRoomExampleState extends State<StartScheduledRoomExample> {
  final _roomId = TextEditingController();

  @override
  void dispose() {
    _roomId.dispose();
    super.dispose();
  }

  Future<void> _start({required bool audioOnly}) async {
    final roomId = _roomId.text.trim();
    if (roomId.isEmpty) {
      throw const QriibMeetException('Room ID is required.');
    }
    final response = await widget.qriib.rooms.startScheduledRoom(
      roomId,
      name: 'Karim',
    );
    if (!mounted) return;
    await openMeetingFromResponse(
      context: context,
      qriib: widget.qriib,
      response: response,
      fallbackRoomId: roomId,
      audioOnly: audioOnly,
    );
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Start scheduled room',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _roomId,
            decoration: const InputDecoration(
              labelText: 'Scheduled room ID',
              hintText: 'Paste the room ID before starting video or audio',
            ),
          ),
          const SizedBox(height: 16),
          ExampleRequestButton(
            label: 'Start scheduled video room',
            icon: Icons.play_circle_rounded,
            onRequest: () => _start(audioOnly: false),
          ),
          const SizedBox(height: 12),
          ExampleRequestButton(
            label: 'Start scheduled audio room',
            icon: Icons.headphones_rounded,
            onRequest: () => _start(audioOnly: true),
          ),
        ],
      ),
    ),
  );
}
