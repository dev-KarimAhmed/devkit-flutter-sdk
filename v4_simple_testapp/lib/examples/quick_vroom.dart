import 'package:flutter/material.dart';
import 'package:qriib_wesal/qriib_wesal.dart';

import 'example_support.dart';

class Quickvideo extends StatelessWidget {
  const Quickvideo({required this.qriib, super.key});
  final QriibMeetClient qriib;

  @override
  Widget build(BuildContext context) => ExampleRequestButton(
    label: 'Create quick video room',
    icon: Icons.videocam_rounded,
    onRequest: () async {
      final response = await qriib.rooms.createQuickVideoRoom(
        projectId: "a099675b-2fe0-4297-8169-9c9a0bd073aa",
        clientRoomId: newClientRoomId(),
        metadata: const QriibRoomMetadata(
          roomTitle: 'Video room',
          welcomeMessage: "Hi Kimo",
        ),
        name: "Karim",
        moderatorId: "testoo",
        maxParticipants: 20,
        emptyTimeout: 20,
      );
      if (!context.mounted) return;
      await openMeetingFromResponse(
        context: context,
        qriib: qriib,
        response: response,
        userName: 'Karim',
      );
    },
  );
}
