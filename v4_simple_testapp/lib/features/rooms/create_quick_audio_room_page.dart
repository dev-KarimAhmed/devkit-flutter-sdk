// import 'package:flutter/material.dart';
// import 'package:qriib_wesal/qriib_wesal.dart';

// import '../../config.dart';
// import '../meetings/meeting_navigation.dart';
// import '../../ui/endpoint_page.dart';
// import '../../ui/room_form_helpers.dart';

// class CreateQuickAudioRoomPage extends StatefulWidget {
//   const CreateQuickAudioRoomPage({required this.client, super.key});

//   final QriibMeetClient client;

//   @override
//   State<CreateQuickAudioRoomPage> createState() =>
//       _CreateQuickAudioRoomPageState();
// }

// class _CreateQuickAudioRoomPageState extends State<CreateQuickAudioRoomPage> {
//   final _projectId = TextEditingController(text: Config.projectId);
//   final _name = TextEditingController(text: 'Audio room');
//   final _clientRoomId = TextEditingController();
//   final _moderatorId = TextEditingController();
//   final _maxParticipants = TextEditingController(text: '20');
//   final _emptyTimeout = TextEditingController(text: '1000');
//   final _roomTitle = TextEditingController(text: 'Audio room');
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
//     title: 'Create quick audio room',
//     description: 'Create an audio room that starts immediately.',
//     fields: _creationFields(includeModerator: true),
//     action: () => widget.client.rooms.createQuickAudioRoom(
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

//   List<Widget> _creationFields({required bool includeModerator}) => [
//     EndpointTextField(controller: _projectId, label: 'Project ID'),
//     EndpointTextField(controller: _name, label: 'Name'),
//     EndpointTextField(controller: _clientRoomId, label: 'Client room ID'),
//     if (includeModerator)
//       EndpointTextField(controller: _moderatorId, label: 'Moderator ID'),
//     EndpointTextField(
//       controller: _maxParticipants,
//       label: 'Max participants',
//       number: true,
//     ),
//     EndpointTextField(
//       controller: _emptyTimeout,
//       label: 'Empty timeout',
//       number: true,
//     ),
//     EndpointTextField(controller: _roomTitle, label: 'Room title'),
//     EndpointTextField(controller: _welcomeMessage, label: 'Welcome message'),
//     EndpointTextField(
//       controller: _roomDuration,
//       label: 'Room duration (minutes)',
//       number: true,
//     ),
//   ];
// }
