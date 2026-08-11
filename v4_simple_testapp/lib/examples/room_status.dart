import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'example_support.dart';

class RoomStatusExample extends StatelessWidget {
  const RoomStatusExample({required this.qriib, super.key});
  final QriibMeetClient qriib;
  @override
  Widget build(BuildContext context) => ExampleRequestButton(
    label: 'Get room status',
    icon: Icons.radar_rounded,
    onRequest: () async => showExampleResponse(
      context,
      await qriib.rooms.getRoomStatus('ROOM_ID'),
    ),
  );
}
