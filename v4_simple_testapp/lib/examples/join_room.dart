import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';

import 'example_support.dart';

class JoinRoomExample extends StatefulWidget {
  const JoinRoomExample({required this.qriib, super.key});

  final QriibMeetClient qriib;

  @override
  State<JoinRoomExample> createState() => _JoinRoomExampleState();
}

class _JoinRoomExampleState extends State<JoinRoomExample> {
  final _roomId = TextEditingController();

  @override
  void dispose() {
    _roomId.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final roomId = _roomId.text.trim();
    if (roomId.isEmpty) {
      throw const QriibMeetException('Room ID is required.');
    }
    final response = await widget.qriib.rooms.joinRoom(
      roomId: roomId,
      userInfo: const QriibUserInfo(
        name: 'Karim',
        role: 'attendee',
        isAdmin: false,
        isHidden: false,
      ),
    );
    if (!mounted) return;
    await openMeetingFromResponse(
      context: context,
      qriib: widget.qriib,
      response: response,
      fallbackRoomId: roomId,
    );
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Join room', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          TextField(
            controller: _roomId,
            decoration: const InputDecoration(
              labelText: 'Room ID',
              hintText: 'Paste the room ID to join',
            ),
          ),
          const SizedBox(height: 16),
          ExampleRequestButton(
            label: 'Join room',
            icon: Icons.login_rounded,
            onRequest: _join,
          ),
        ],
      ),
    ),
  );
}
