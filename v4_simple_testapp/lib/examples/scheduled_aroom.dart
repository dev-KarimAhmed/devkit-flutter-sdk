import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'example_support.dart';

class ScheduledAudioRoom extends StatelessWidget {
  const ScheduledAudioRoom({required this.qriib, super.key});
  final QriibMeetClient qriib;
  @override
  Widget build(BuildContext context) => ExampleRequestButton(
    label: 'Create scheduled audio room',
    icon: Icons.schedule_rounded,
    onRequest: () async {
      final r = await qriib.rooms.createScheduledAudioRoom(
        projectId: 'PROJECT_ID',
        clientRoomId: newClientRoomId(),
        startAt: '2026-12-31T18:30',
        metadata: const QriibRoomMetadata(roomTitle: 'Scheduled audio room'),
      );
      showExampleResponse(context, r);
    },
  );
}
