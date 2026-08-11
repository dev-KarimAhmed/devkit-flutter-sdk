import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'example_support.dart';

class InvitationLinkExample extends StatelessWidget {
  const InvitationLinkExample({required this.qriib, super.key});
  final QriibMeetClient qriib;
  @override
  Widget build(BuildContext context) => ExampleRequestButton(
    label: 'Create invitation link',
    icon: Icons.link_rounded,
    onRequest: () async {
      final r = await qriib.rooms.createInvitationLink(
        roomId: 'ROOM_ID',
        role: QriibInvitationRole.attendee,
      );
      showExampleResponse(context, r);
    },
  );
}
