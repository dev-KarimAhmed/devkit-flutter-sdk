// import 'package:flutter/material.dart';
// import 'package:qriib_wesal/qriib_wesal.dart';

// import '../../config.dart';
// import '../../ui/endpoint_text_form_page.dart';

// class CreateProjectPage extends StatelessWidget {
//   const CreateProjectPage({required this.client, super.key});
//   final QriibMeetClient client;

//   @override
//   Widget build(BuildContext context) => EndpointTextFormPage(
//     title: 'Create project',
//     description: 'Create a project in an organization.',
//     fieldSpecs: const [
//       EndpointTextFieldSpec(
//         key: 'organizationId',
//         label: 'Organization ID',
//         initialValue: Config.organizationId,
//       ),
//       EndpointTextFieldSpec(key: 'projectName', label: 'Project name'),
//     ],
//     action: (values) => client.projects.createProject(
//       organizationId: values['organizationId']!,
//       projectName: values['projectName']!,
//     ),
//   );
// }
