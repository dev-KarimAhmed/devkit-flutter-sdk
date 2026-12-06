// import 'package:flutter/material.dart';
// import 'package:qriib_wesal/qriib_wesal.dart';

// import '../../config.dart';
// import '../../ui/endpoint_text_form_page.dart';

// class GetRecordingLinkPage extends StatelessWidget {
//   const GetRecordingLinkPage({required this.client, super.key});
//   final QriibMeetClient client;

//   @override
//   Widget build(BuildContext context) => EndpointTextFormPage(
//     title: 'Get recording link',
//     description: 'Read the recording-link payload by recording ID.',
//     fieldSpecs: const [
//       EndpointTextFieldSpec(
//         key: 'recordingId',
//         label: 'Recording ID',
//         initialValue: Config.recordingId,
//       ),
//     ],
//     action: (values) =>
//         client.recordings.getRecordingLink(recordingId: values['recordingId']!),
//   );
// }
