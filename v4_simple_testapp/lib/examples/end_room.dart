import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'example_support.dart';

class EndRoomExample extends StatelessWidget {
  const EndRoomExample({required this.qriib, super.key});
  final QriibMeetClient qriib;
  @override
  Widget build(BuildContext context) => ExampleRequestButton(
    label: 'End room',
    icon: Icons.stop_circle_outlined,
    onRequest: () async =>
        showExampleResponse(context, await qriib.rooms.endRoom('ROOM_ID')),
  );
}
