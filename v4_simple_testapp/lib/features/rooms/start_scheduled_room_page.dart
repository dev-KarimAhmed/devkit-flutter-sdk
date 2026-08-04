import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';

import '../../ui/endpoint_page.dart';
import '../../ui/room_form_helpers.dart';

class StartScheduledRoomPage extends StatefulWidget {
  const StartScheduledRoomPage({required this.client, super.key});

  final QriibMeetClient client;

  @override
  State<StartScheduledRoomPage> createState() => _StartScheduledRoomPageState();
}

class _StartScheduledRoomPageState extends State<StartScheduledRoomPage> {
  final _roomId = TextEditingController();
  final _name = TextEditingController();

  @override
  void dispose() {
    _roomId.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EndpointPage(
    title: 'Start scheduled room',
    description: 'Start a previously scheduled room now.',
    fields: [
      EndpointTextField(controller: _roomId, label: 'Room ID'),
      EndpointTextField(controller: _name, label: 'Name'),
    ],
    action: () => widget.client.rooms.startScheduledRoom(
      requiredText(_roomId, 'Room ID'),
      name: optionalText(_name),
    ),
    onSuccess: (context, response) async {
      final finalLink = response['final_link'];
      if (finalLink is! String || finalLink.isEmpty) {
        throw const QriibMeetException(
          'The started-room response has no meeting link.',
        );
      }
      await widget.client.meetings.join(context: context, finalLink: finalLink);
    },
  );
}
