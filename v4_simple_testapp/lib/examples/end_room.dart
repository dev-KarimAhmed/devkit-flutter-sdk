import 'package:flutter/material.dart';
import 'package:qriib_wesal/qriib_wesal.dart';

import 'example_support.dart';

class EndRoomExample extends StatefulWidget {
  const EndRoomExample({required this.qriib, super.key});

  final QriibMeetClient qriib;

  @override
  State<EndRoomExample> createState() => _EndRoomExampleState();
}

class _EndRoomExampleState extends State<EndRoomExample> {
  final _roomId = TextEditingController();

  @override
  void dispose() {
    _roomId.dispose();
    super.dispose();
  }

  Future<void> _endRoom() async {
    final roomId = _roomId.text.trim();
    if (roomId.isEmpty) {
      throw const QriibMeetException('Room ID is required.');
    }
    final response = await widget.qriib.rooms.endRoom(roomId);
    if (!mounted) return;
    showExampleResponse(context, response);
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('End room', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          TextField(
            controller: _roomId,
            decoration: const InputDecoration(
              labelText: 'Room ID',
              hintText: 'Paste the active room ID',
            ),
          ),
          const SizedBox(height: 16),
          ExampleRequestButton(
            label: 'End room',
            icon: Icons.stop_circle_outlined,
            onRequest: _endRoom,
          ),
        ],
      ),
    ),
  );
}
