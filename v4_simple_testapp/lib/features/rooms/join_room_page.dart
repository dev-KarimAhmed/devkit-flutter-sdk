// import 'package:flutter/material.dart';
// import 'package:qriib_wesal/qriib_wesal.dart';

// import '../meetings/meeting_navigation.dart';
// import '../../ui/endpoint_page.dart';
// import '../../ui/room_form_helpers.dart';

// class JoinRoomPage extends StatefulWidget {
//   const JoinRoomPage({required this.client, super.key});

//   final QriibMeetClient client;

//   @override
//   State<JoinRoomPage> createState() => _JoinRoomPageState();
// }

// class _JoinRoomPageState extends State<JoinRoomPage> {
//   final _roomId = TextEditingController();
//   final _userName = TextEditingController(text: 'Test user');

//   @override
//   void dispose() {
//     _roomId.dispose();
//     _userName.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) => EndpointPage(
//     title: 'Join room',
//     description: 'Join an existing room with a participant name.',
//     fields: [
//       EndpointTextField(controller: _roomId, label: 'Room ID'),
//       EndpointTextField(controller: _userName, label: 'User name'),
//     ],
//     action: () => widget.client.rooms.joinRoom(
//       roomId: requiredText(_roomId, 'Room ID'),
//       userInfo: QriibUserInfo(
//         name: requiredText(_userName, 'User name'),
//         role: 'attendee',
//         isAdmin: false,
//         isHidden: false,
//       ),
//     ),
//     onSuccess: (context, response) async {
//       await openMeetingFromResponse(
//         context: context,
//         client: widget.client,
//         response: response,
//         fallbackRoomId: _roomId.text,
//         userName: _userName.text,
//       );
//     },
//   );
// }
