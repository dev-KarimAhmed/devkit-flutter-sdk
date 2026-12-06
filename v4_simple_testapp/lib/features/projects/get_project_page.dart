// import 'package:flutter/material.dart';
// import 'package:qriib_wesal/qriib_wesal.dart';

// import '../../config.dart';
// import '../../ui/endpoint_text_form_page.dart';

// class GetProjectPage extends StatelessWidget {
//   const GetProjectPage({required this.client, super.key});
//   final QriibMeetClient client;

//   @override
//   Widget build(BuildContext context) => EndpointTextFormPage(
//     title: 'Get project',
//     description: 'Read one project by its identifier.',
//     fieldSpecs: const [
//       EndpointTextFieldSpec(
//         key: 'projectId',
//         label: 'Project ID',
//         initialValue: Config.projectId,
//       ),
//     ],
//     action: (values) =>
//         client.projects.getProject(projectId: values['projectId']!),
//   );
// }
