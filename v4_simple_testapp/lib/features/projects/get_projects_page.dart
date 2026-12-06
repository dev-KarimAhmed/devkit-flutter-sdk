// import 'package:flutter/material.dart';
// import 'package:qriib_wesal/qriib_wesal.dart';

// import '../../config.dart';
// import '../../ui/endpoint_text_form_page.dart';

// class GetProjectsPage extends StatelessWidget {
//   const GetProjectsPage({required this.client, super.key});
//   final QriibMeetClient client;

//   @override
//   Widget build(BuildContext context) => EndpointTextFormPage(
//     title: 'Get projects',
//     description: 'List the projects in an organization.',
//     fieldSpecs: const [
//       EndpointTextFieldSpec(
//         key: 'organizationId',
//         label: 'Organization ID',
//         initialValue: Config.organizationId,
//       ),
//     ],
//     action: (values) =>
//         client.projects.getProjects(organizationId: values['organizationId']!),
//   );
// }
