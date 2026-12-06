import 'package:flutter/material.dart';
import 'package:qriib_wesal/qriib_wesal.dart';

import 'endpoint_page.dart';

typedef EndpointValuesAction =
    Future<Map<String, dynamic>> Function(Map<String, String> values);

class EndpointTextFieldSpec {
  const EndpointTextFieldSpec({
    required this.key,
    required this.label,
    this.initialValue = '',
    this.number = false,
  });

  final String key;
  final String label;
  final String initialValue;
  final bool number;
}

/// Reusable form host used by the test app's single-endpoint pages.
class EndpointTextFormPage extends StatefulWidget {
  const EndpointTextFormPage({
    required this.title,
    required this.description,
    required this.fieldSpecs,
    required this.action,
    super.key,
  });

  final String title;
  final String description;
  final List<EndpointTextFieldSpec> fieldSpecs;
  final EndpointValuesAction action;

  @override
  State<EndpointTextFormPage> createState() => _EndpointTextFormPageState();
}

class _EndpointTextFormPageState extends State<EndpointTextFormPage> {
  late final Map<String, TextEditingController> _controllers = {
    for (final field in widget.fieldSpecs)
      field.key: TextEditingController(text: field.initialValue),
  };

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EndpointPage(
    title: widget.title,
    description: widget.description,
    fields: [
      for (final field in widget.fieldSpecs)
        EndpointTextField(
          controller: _controllers[field.key]!,
          label: field.label,
          number: field.number,
        ),
    ],
    action: () => widget.action({
      for (final entry in _controllers.entries)
        entry.key: _required(entry.value, _labelFor(entry.key)),
    }),
  );

  String _labelFor(String key) =>
      widget.fieldSpecs.firstWhere((field) => field.key == key).label;

  String _required(TextEditingController controller, String label) {
    final value = controller.text.trim();
    if (value.isEmpty) throw QriibMeetException('$label is required.');
    return value;
  }
}
