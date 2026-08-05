import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';

import '../../config.dart';
import '../../ui/endpoint_text_form_page.dart';

class UpdateProjectPage extends StatelessWidget {
  const UpdateProjectPage({required this.client, super.key});
  final QriibMeetClient client;

  @override
  Widget build(BuildContext context) => EndpointTextFormPage(
    title: 'Update project',
    description: 'Send the documented empty update request for a project.',
    fieldSpecs: const [
      EndpointTextFieldSpec(
        key: 'projectId',
        label: 'Project ID',
        initialValue: Config.projectId,
      ),
    ],
    action: (values) =>
        client.projects.updateProject(projectId: values['projectId']!),
  );
}
