import 'package:flutter/material.dart';
import 'package:qriib_wesal/qriib_wesal.dart';

import '../../ui/endpoint_page.dart';
import '../../ui/room_form_helpers.dart';

class EndRoomPage extends StatefulWidget {
  const EndRoomPage({required this.client, super.key});

  final QriibMeetClient client;

  @override
  State<EndRoomPage> createState() => _EndRoomPageState();
}

class _EndRoomPageState extends State<EndRoomPage> {
  final _roomId = TextEditingController();

  @override
  void dispose() {
    _roomId.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EndpointPage(
    title: 'End room',
    description: 'End an active room using its room ID.',
    fields: [EndpointTextField(controller: _roomId, label: 'Room ID')],
    action: () => widget.client.rooms.endRoom(requiredText(_roomId, 'Room ID')),
  );
}
