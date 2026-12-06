import 'package:flutter/material.dart';
import 'package:qriib_wesal/qriib_wesal.dart';

import 'example_support.dart';

class RoomStatusExample extends StatefulWidget {
  const RoomStatusExample({required this.qriib, super.key});
  final QriibMeetClient qriib;

  @override
  State<RoomStatusExample> createState() => _RoomStatusExampleState();
}

class _RoomStatusExampleState extends State<RoomStatusExample> {
  final _roomId = TextEditingController();

  @override
  void dispose() {
    _roomId.dispose();
    super.dispose();
  }

  Future<void> _getStatus() async {
    final roomId = _roomId.text.trim();
    if (roomId.isEmpty) {
      throw const QriibMeetException('Room ID is required.');
    }

    final response = await widget.qriib.rooms.getRoomStatus(roomId);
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
          Text(
            'Get room status',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _roomId,
            decoration: const InputDecoration(
              labelText: 'Room ID',
              hintText: 'Paste the room ID',
            ),
          ),
          const SizedBox(height: 16),
          ExampleRequestButton(
            label: 'Get room status',
            icon: Icons.radar_rounded,
            onRequest: _getStatus,
          ),
        ],
      ),
    ),
  );
}
