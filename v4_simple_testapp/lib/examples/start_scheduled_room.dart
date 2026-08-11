import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'example_support.dart';

class StartScheduledRoomExample extends StatelessWidget {
  const StartScheduledRoomExample({required this.qriib, super.key});
  final QriibMeetClient qriib;
  @override
  Widget build(BuildContext context) => ExampleRequestButton(
    label: 'Start scheduled room',
    icon: Icons.play_circle_rounded,
    onRequest: () async {
      final r = await qriib.rooms.startScheduledRoom('ROOM_ID', name: 'Karim');
      await openMeetingFromResponse(
        context: context,
        qriib: qriib,
        response: r,
        fallbackRoomId: 'ROOM_ID',
      );
    },
  );
}
