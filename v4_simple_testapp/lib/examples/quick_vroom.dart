import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';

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
        projectId: 'PROJECT_ID',
        clientRoomId: newClientRoomId(),
        metadata: const QriibRoomMetadata(roomTitle: 'Video room'),
      );
      if (!context.mounted) return;
      await openMeetingFromResponse(
        context: context,
        qriib: qriib,
        response: response,
      );
    },
  );
}
