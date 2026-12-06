// import 'package:flutter/material.dart';
// import 'package:qriib_wesal/qriib_wesal.dart';

// import '../../config.dart';
// import '../meetings/meeting_navigation.dart';
// import '../../ui/endpoint_page.dart';
// import '../../ui/room_form_helpers.dart';

// class CreateQuickVideoRoomPage extends StatefulWidget {
//   const CreateQuickVideoRoomPage({required this.client, super.key});

//   final QriibMeetClient client;

//   @override
//   State<CreateQuickVideoRoomPage> createState() =>
//       _CreateQuickVideoRoomPageState();
// }

// class _CreateQuickVideoRoomPageState extends State<CreateQuickVideoRoomPage> {
//   final _projectId = TextEditingController(text: Config.projectId);
//   final _name = TextEditingController(text: 'Video room');
//   final _clientRoomId = TextEditingController();
//   final _moderatorId = TextEditingController();
//   final _maxParticipants = TextEditingController(text: '20');
//   final _emptyTimeout = TextEditingController(text: '1000');
//   final _roomTitle = TextEditingController(text: 'Video room');
//   final _welcomeMessage = TextEditingController(text: 'Welcome to the room');
//   final _roomDuration = TextEditingController(text: '60');

//   @override
//   void dispose() {
//     for (final controller in [
//       _projectId,
//       _name,
//       _clientRoomId,
//       _moderatorId,
//       _maxParticipants,
//       _emptyTimeout,
//       _roomTitle,
//       _welcomeMessage,
//       _roomDuration,
//     ]) {
//       controller.dispose();
//     }
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) => EndpointPage(
//     title: 'Create quick video room',
//     description: 'Create a video room, then open the meeting when it succeeds.',
//     fields: [
//       EndpointTextField(controller: _projectId, label: 'Project ID'),
//       EndpointTextField(controller: _name, label: 'Name'),
//       EndpointTextField(controller: _clientRoomId, label: 'Client room ID'),
//       EndpointTextField(controller: _moderatorId, label: 'Moderator ID'),
//       EndpointTextField(
//         controller: _maxParticipants,
//         label: 'Max participants',
//         number: true,
//       ),
//       EndpointTextField(
//         controller: _emptyTimeout,
//         label: 'Empty timeout',
//         number: true,
//       ),
//       EndpointTextField(controller: _roomTitle, label: 'Room title'),
//       EndpointTextField(controller: _welcomeMessage, label: 'Welcome message'),
//       EndpointTextField(
//         controller: _roomDuration,
//         label: 'Room duration (minutes)',
//         number: true,
//       ),
//     ],
//     action: () => widget.client.rooms.createQuickVideoRoom(
//       projectId: requiredText(_projectId, 'Project ID'),
//       name: optionalText(_name),
//       clientRoomId: requiredText(_clientRoomId, 'Client room ID'),
//       moderatorId: optionalText(_moderatorId),
//       maxParticipants: optionalText(_maxParticipants),
//       emptyTimeout: optionalText(_emptyTimeout),
//       metadata: roomMetadata(
//         title: _roomTitle,
//         welcomeMessage: _welcomeMessage,
//         duration: _roomDuration,
//       ),
//     ),
//     onSuccess: (context, response) async {
//       await openMeetingFromResponse(
//         context: context,
//         client: widget.client,
//         response: response,
//       );
//     },
//   );
// }
