import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'example_support.dart';

class QuickAudioRoom extends StatelessWidget {
  const QuickAudioRoom({required this.qriib, super.key});
  final QriibMeetClient qriib;
  @override
  Widget build(BuildContext context) => ExampleRequestButton(
    label: 'Create quick audio room',
    icon: Icons.graphic_eq_rounded,
    onRequest: () async {
      final r = await qriib.rooms.createQuickAudioRoom(
        projectId: 'PROJECT_ID',
        clientRoomId: newClientRoomId(),
        metadata: const QriibRoomMetadata(roomTitle: 'Audio room'),
      );
      await openMeetingFromResponse(
        context: context,
        qriib: qriib,
        response: r,
      );
    },
  );
}
