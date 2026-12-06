// import 'package:flutter/material.dart';
// import 'package:qriib_wesal/qriib_wesal.dart';

// import '../../config.dart';
// import '../../ui/endpoint_text_form_page.dart';

// class UpdateProjectStatusPage extends StatelessWidget {
//   const UpdateProjectStatusPage({required this.client, super.key});
//   final QriibMeetClient client;

//   @override
//   Widget build(BuildContext context) => EndpointTextFormPage(
//     title: 'Update project status',
//     description: 'Set a project to active or inactive.',
//     fieldSpecs: const [
//       EndpointTextFieldSpec(
//         key: 'projectId',
//         label: 'Project ID',
//         initialValue: Config.projectId,
//       ),
//       EndpointTextFieldSpec(
//         key: 'status',
//         label: 'Status (active or inactive)',
//         initialValue: 'active',
//       ),
//     ],
//     action: (values) {
//       final status = switch (values['status']!.toLowerCase()) {
//         'active' => QriibProjectStatus.active,
//         'inactive' => QriibProjectStatus.inactive,
//         _ => throw const QriibMeetException(
//           'Status must be active or inactive.',
//         ),
//       };
//       return client.projects.updateProjectStatus(
//         projectId: values['projectId']!,
//         status: status,
//       );
//     },
//   );
// }
