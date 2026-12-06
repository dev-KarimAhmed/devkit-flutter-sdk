// import 'dart:convert';

// import 'package:flutter/material.dart';
// import 'package:qriib_wesal/qriib_wesal.dart';

// import '../../config.dart';
// import '../../ui/endpoint_page.dart';

// class UpdateProjectPage extends StatefulWidget {
//   const UpdateProjectPage({required this.client, super.key});

//   final QriibMeetClient client;

//   @override
//   State<UpdateProjectPage> createState() => _UpdateProjectPageState();
// }

// class _UpdateProjectPageState extends State<UpdateProjectPage> {
//   final _projectId = TextEditingController(text: Config.projectId);
//   final _webhookUrl = TextEditingController();
//   final _logoutUrl = TextEditingController();
//   final _roomFeatures = TextEditingController();
//   final _defaultLockSettings = TextEditingController();
//   _DefaultProjectChoice _defaultProject = _DefaultProjectChoice.unset;

//   @override
//   void dispose() {
//     for (final controller in [
//       _projectId,
//       _webhookUrl,
//       _logoutUrl,
//       _roomFeatures,
//       _defaultLockSettings,
//     ]) {
//       controller.dispose();
//     }
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) => EndpointPage(
//     title: 'Update project',
//     description:
//         'Change one or more optional project settings. Blank fields are omitted.',
//     fields: [
//       EndpointTextField(controller: _projectId, label: 'Project ID'),
//       Padding(
//         padding: const EdgeInsets.only(bottom: 14),
//         child: DropdownButtonFormField<_DefaultProjectChoice>(
//           initialValue: _defaultProject,
//           decoration: const InputDecoration(labelText: 'Default project'),
//           items: _DefaultProjectChoice.values
//               .map(
//                 (choice) =>
//                     DropdownMenuItem(value: choice, child: Text(choice.label)),
//               )
//               .toList(growable: false),
//           onChanged: (value) => setState(
//             () => _defaultProject = value ?? _DefaultProjectChoice.unset,
//           ),
//         ),
//       ),
//       EndpointTextField(controller: _webhookUrl, label: 'Webhook URL'),
//       EndpointTextField(controller: _logoutUrl, label: 'Logout URL'),
//       _JsonField(controller: _roomFeatures, label: 'Room features JSON'),
//       _JsonField(
//         controller: _defaultLockSettings,
//         label: 'Default lock settings JSON',
//       ),
//     ],
//     action: () => widget.client.projects.updateProject(
//       projectId: _required(_projectId, 'Project ID'),
//       defaultProject: switch (_defaultProject) {
//         _DefaultProjectChoice.unset => null,
//         _DefaultProjectChoice.enabled => true,
//         _DefaultProjectChoice.disabled => false,
//       },
//       webhookUrl: _optional(_webhookUrl),
//       logoutUrl: _optional(_logoutUrl),
//       roomFeatures: _decodeRoomFeatures(_roomFeatures),
//       defaultLockSettings: _decodeLockSettings(_defaultLockSettings),
//     ),
//   );

//   String _required(TextEditingController controller, String label) {
//     final value = controller.text.trim();
//     if (value.isEmpty) throw QriibMeetException('$label is required.');
//     return value;
//   }

//   String? _optional(TextEditingController controller) {
//     final value = controller.text.trim();
//     return value.isEmpty ? null : value;
//   }

//   List<Map<String, dynamic>>? _decodeRoomFeatures(
//     TextEditingController controller,
//   ) {
//     final source = controller.text.trim();
//     if (source.isEmpty) return null;
//     try {
//       final decoded = jsonDecode(source);
//       if (decoded is! List || decoded.any((item) => item is! Map)) {
//         throw const FormatException();
//       }
//       return decoded
//           .cast<Map>()
//           .map(Map<String, dynamic>.from)
//           .toList(growable: false);
//     } on FormatException {
//       throw const QriibMeetException(
//         'Room features JSON must be an array of objects.',
//       );
//     }
//   }

//   Map<String, dynamic>? _decodeLockSettings(TextEditingController controller) {
//     final source = controller.text.trim();
//     if (source.isEmpty) return null;
//     try {
//       final decoded = jsonDecode(source);
//       if (decoded is! Map) throw const FormatException();
//       return Map<String, dynamic>.from(decoded);
//     } on FormatException {
//       throw const QriibMeetException(
//         'Default lock settings JSON must be an object.',
//       );
//     }
//   }
// }

// enum _DefaultProjectChoice {
//   unset('Unset'),
//   enabled('True'),
//   disabled('False');

//   const _DefaultProjectChoice(this.label);

//   final String label;
// }

// class _JsonField extends StatelessWidget {
//   const _JsonField({required this.controller, required this.label});

//   final TextEditingController controller;
//   final String label;

//   @override
//   Widget build(BuildContext context) => Padding(
//     padding: const EdgeInsets.only(bottom: 14),
//     child: TextField(
//       controller: controller,
//       minLines: 3,
//       maxLines: 6,
//       keyboardType: TextInputType.multiline,
//       decoration: InputDecoration(labelText: label, hintText: 'Optional JSON'),
//     ),
//   );
// }
