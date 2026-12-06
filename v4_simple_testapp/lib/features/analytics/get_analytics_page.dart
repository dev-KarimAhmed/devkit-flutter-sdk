// import 'package:flutter/material.dart';
// import 'package:qriib_wesal/qriib_wesal.dart';

// import '../../config.dart';
// import '../../ui/endpoint_text_form_page.dart';

// class GetAnalyticsPage extends StatelessWidget {
//   const GetAnalyticsPage({required this.client, super.key});

//   final QriibMeetClient client;

//   @override
//   Widget build(BuildContext context) => EndpointTextFormPage(
//     title: 'Get analytics',
//     description: 'Read the analytics payload for one room.',
//     fieldSpecs: const [
//       EndpointTextFieldSpec(
//         key: 'roomId',
//         label: 'Room ID',
//         initialValue: Config.roomId,
//       ),
//     ],
//     action: (values) =>
//         client.analytics.getAnalytics(roomId: values['roomId']!),
//   );
// }
