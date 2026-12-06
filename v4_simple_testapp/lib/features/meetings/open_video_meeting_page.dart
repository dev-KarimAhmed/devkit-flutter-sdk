// import 'package:flutter/material.dart';
// import 'package:qriib_wesal/qriib_wesal.dart';

// import '../../config.dart';
// import '../../ui/room_form_helpers.dart';
// import 'meeting_navigation.dart';

// /// A standalone way to demonstrate the embedded Qriib video meeting UI.
// class OpenVideoMeetingPage extends StatefulWidget {
//   const OpenVideoMeetingPage({required this.client, super.key});

//   final QriibMeetClient client;

//   @override
//   State<OpenVideoMeetingPage> createState() => _OpenVideoMeetingPageState();
// }

// class _OpenVideoMeetingPageState extends State<OpenVideoMeetingPage> {
//   final _finalLink = TextEditingController();
//   final _roomId = TextEditingController(text: Config.roomId);
//   final _userName = TextEditingController(text: 'Test user');
//   var _joining = false;

//   @override
//   void dispose() {
//     _finalLink.dispose();
//     _roomId.dispose();
//     _userName.dispose();
//     super.dispose();
//   }

//   Future<void> _open() async {
//     if (_joining) return;
//     setState(() => _joining = true);
//     try {
//       await openMeetingFromDetails(
//         context: context,
//         client: widget.client,
//         finalLink: requiredText(_finalLink, 'Final link'),
//         roomId: optionalText(_roomId),
//         userName: optionalText(_userName),
//       );
//     } on QriibMeetException catch (error) {
//       if (mounted) {
//         ScaffoldMessenger.of(
//           context,
//         ).showSnackBar(SnackBar(content: Text(error.message)));
//       }
//     } finally {
//       if (mounted) setState(() => _joining = false);
//     }
//   }

//   @override
//   Widget build(BuildContext context) => Scaffold(
//     appBar: AppBar(title: const Text('Open video meeting')),
//     body: SafeArea(
//       child: ListView(
//         padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
//         children: [
//           Text(
//             'Paste the final_link from a successful room response to open '
//             'the embedded Qriib camera, microphone, and participant view.',
//             style: Theme.of(context).textTheme.bodyLarge,
//           ),
//           const SizedBox(height: 24),
//           TextField(
//             controller: _finalLink,
//             minLines: 3,
//             maxLines: 6,
//             decoration: const InputDecoration(
//               labelText: 'Final link',
//               alignLabelWithHint: true,
//               hintText: 'https://…?token=…',
//             ),
//           ),
//           const SizedBox(height: 14),
//           TextField(
//             controller: _roomId,
//             decoration: const InputDecoration(labelText: 'Room ID'),
//           ),
//           const SizedBox(height: 14),
//           TextField(
//             controller: _userName,
//             decoration: const InputDecoration(labelText: 'User name'),
//           ),
//           const SizedBox(height: 24),
//           ElevatedButton.icon(
//             onPressed: _joining ? null : _open,
//             icon: _joining
//                 ? const SizedBox(
//                     height: 18,
//                     width: 18,
//                     child: CircularProgressIndicator(strokeWidth: 2),
//                   )
//                 : const Icon(Icons.video_call_rounded),
//             label: Text(_joining ? 'Joining meeting…' : 'Open video meeting'),
//           ),
//         ],
//       ),
//     ),
//   );
// }
