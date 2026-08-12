import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'example_support.dart';

class ActiveRoomsInfoExample extends StatelessWidget {
  const ActiveRoomsInfoExample({required this.qriib, super.key});
  final QriibMeetClient qriib;
  @override
  Widget build(BuildContext context) => ExampleRequestButton(
    label: 'Get active rooms info',
    icon: Icons.groups_rounded,
    onRequest: () async =>
        showExampleResponse(context, await qriib.rooms.getActiveRoomsInfo()),
  );
}
