import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'example_support.dart';

class ScheduledVideoRoom extends StatelessWidget {
  const ScheduledVideoRoom({required this.qriib, super.key});
  final QriibMeetClient qriib;
  @override
  Widget build(BuildContext context) => ExampleRequestButton(
    label: 'Create scheduled video room',
    icon: Icons.schedule_rounded,
    onRequest: () async {
      final r = await qriib.rooms.createScheduledVideoRoom(
        projectId: 'PROJECT_ID',
        clientRoomId: newClientRoomId(),
        startAt: '2026-12-31T18:30',
        metadata: const QriibRoomMetadata(roomTitle: 'Scheduled video room'),
      );
      showExampleResponse(context, r);
    },
  );
}
