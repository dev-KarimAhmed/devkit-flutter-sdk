import 'package:flutter/material.dart';
import 'package:qriib_wesal/qriib_wesal.dart';

import '../../ui/endpoint_page.dart';
import '../../ui/room_form_helpers.dart';

class GetActiveRoomInfoPage extends StatefulWidget {
  const GetActiveRoomInfoPage({required this.client, super.key});

  final QriibMeetClient client;

  @override
  State<GetActiveRoomInfoPage> createState() => _GetActiveRoomInfoPageState();
}

class _GetActiveRoomInfoPageState extends State<GetActiveRoomInfoPage> {
  final _roomId = TextEditingController();

  @override
  void dispose() {
    _roomId.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EndpointPage(
    title: 'Get active room info',
    description: 'Read details for one active room.',
    fields: [EndpointTextField(controller: _roomId, label: 'Room ID')],
    action: () =>
        widget.client.rooms.getActiveRoomInfo(requiredText(_roomId, 'Room ID')),
  );
}
