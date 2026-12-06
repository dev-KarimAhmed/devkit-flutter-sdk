// import 'package:flutter/material.dart';
// import 'package:qriib_wesal/qriib_wesal.dart';

// import '../../config.dart';
// import '../../ui/endpoint_text_form_page.dart';

// class GetRecordPage extends StatelessWidget {
//   const GetRecordPage({required this.client, super.key});
//   final QriibMeetClient client;

//   @override
//   Widget build(BuildContext context) => EndpointTextFormPage(
//     title: 'Get record',
//     description: 'Read a recording payload by room ID.',
//     fieldSpecs: const [
//       EndpointTextFieldSpec(
//         key: 'roomId',
//         label: 'Room ID',
//         initialValue: Config.roomId,
//       ),
//     ],
//     action: (values) => client.recordings.getRecord(roomId: values['roomId']!),
//   );
// }
