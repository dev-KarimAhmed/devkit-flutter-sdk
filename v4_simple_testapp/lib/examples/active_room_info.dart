import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'example_support.dart';

class ActiveRoomInfoExample extends StatelessWidget {
  const ActiveRoomInfoExample({required this.qriib, super.key});
  final QriibMeetClient qriib;
  @override
  Widget build(BuildContext context) => ExampleRequestButton(
    label: 'Get active room info',
    icon: Icons.info_outline,
    onRequest: () async => showExampleResponse(
      context,
      await qriib.rooms.getActiveRoomInfo('ROOM_ID'),
    ),
  );
}
