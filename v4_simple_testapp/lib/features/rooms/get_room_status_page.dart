import 'package:flutter/material.dart';
import 'package:qriib_wesal/qriib_wesal.dart';

import '../../ui/endpoint_page.dart';
import '../../ui/room_form_helpers.dart';

class GetRoomStatusPage extends StatefulWidget {
  const GetRoomStatusPage({required this.client, super.key});

  final QriibMeetClient client;

  @override
  State<GetRoomStatusPage> createState() => _GetRoomStatusPageState();
}

class _GetRoomStatusPageState extends State<GetRoomStatusPage> {
  final _roomId = TextEditingController();

  @override
  void dispose() {
    _roomId.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EndpointPage(
    title: 'Get room status',
    description: 'Retrieve the current status for one room.',
    fields: [EndpointTextField(controller: _roomId, label: 'Room ID')],
    action: () =>
        widget.client.rooms.getRoomStatus(requiredText(_roomId, 'Room ID')),
  );
}
