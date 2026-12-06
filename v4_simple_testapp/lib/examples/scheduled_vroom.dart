import 'package:flutter/material.dart';
import 'package:qriib_wesal/qriib_wesal.dart';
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
        projectId: "a099675b-2fe0-4297-8169-9c9a0bd073aa",
        clientRoomId: newClientRoomId(),
        metadata: const QriibRoomMetadata(
          roomTitle: 'SCH. Video room',
          welcomeMessage: "Hi Kimo",
        ),
        maxParticipants: 20,
        emptyTimeout: 20,
        startAt: '2026-12-31T18:30',
      );
      if (!context.mounted) return;
      showExampleResponse(context, r);
    },
  );
}
