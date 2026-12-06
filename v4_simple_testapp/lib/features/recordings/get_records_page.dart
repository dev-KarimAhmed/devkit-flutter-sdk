// import 'package:flutter/material.dart';
// import 'package:qriib_wesal/qriib_wesal.dart';

// import '../../config.dart';
// import '../../ui/endpoint_text_form_page.dart';

// class GetRecordsPage extends StatelessWidget {
//   const GetRecordsPage({required this.client, super.key});
//   final QriibMeetClient client;

//   @override
//   Widget build(BuildContext context) => EndpointTextFormPage(
//     title: 'Get records',
//     description: 'List recording payloads by project ID.',
//     fieldSpecs: const [
//       EndpointTextFieldSpec(
//         key: 'projectId',
//         label: 'Project ID',
//         initialValue: Config.projectId,
//       ),
//     ],
//     action: (values) =>
//         client.recordings.getRecords(projectId: values['projectId']!),
//   );
// }
