import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'example_support.dart';

class PastRoomsExample extends StatelessWidget {
  const PastRoomsExample({required this.qriib, super.key});
  final QriibMeetClient qriib;
  @override
  Widget build(BuildContext context) => ExampleRequestButton(
    label: 'Fetch past rooms',
    icon: Icons.history_rounded,
    onRequest: () async => showExampleResponse(
      context,
      await qriib.rooms.fetchPastRooms(
        projectId: 'PROJECT_ID',
        from: 0,
        limit: 10,
        orderBy: QriibPastRoomsOrder.desc,
      ),
    ),
  );
}
