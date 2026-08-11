import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'example_support.dart';

class JoinRoomExample extends StatelessWidget {
  const JoinRoomExample({required this.qriib, super.key});
  final QriibMeetClient qriib;
  @override
  Widget build(BuildContext context) => ExampleRequestButton(
    label: 'Join room',
    icon: Icons.login_rounded,
    onRequest: () async {
      final r = await qriib.rooms.joinRoom(
        roomId: 'ROOM_ID',
        userInfo: const QriibUserInfo(
          name: 'Karim',
          role: 'attendee',
          isAdmin: false,
          isHidden: false,
        ),
      );
      await openMeetingFromResponse(
        context: context,
        qriib: qriib,
        response: r,
        fallbackRoomId: 'ROOM_ID',
      );
    },
  );
}
