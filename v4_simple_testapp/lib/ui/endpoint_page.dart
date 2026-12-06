import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:qriib_wesal/qriib_wesal.dart';

import '../meeting_error_message.dart';

typedef EndpointAction = Future<Map<String, dynamic>> Function();
typedef EndpointSuccessAction =
    Future<void> Function(BuildContext context, Map<String, dynamic> response);

/// A consistent, self-contained visual shell for a single API endpoint form.
class EndpointPage extends StatefulWidget {
  const EndpointPage({
    required this.title,
    required this.description,
    required this.fields,
    required this.action,
    this.onSuccess,
    super.key,
  });

  final String title;
  final String description;
  final List<Widget> fields;
  final EndpointAction action;
  final EndpointSuccessAction? onSuccess;

  @override
  State<EndpointPage> createState() => _EndpointPageState();
}

class _EndpointPageState extends State<EndpointPage> {
  String _result = 'Run this endpoint to view its API response here.';
  bool _hasError = false;
  bool _running = false;

  Future<void> _run() async {
    if (_running) return;
    setState(() {
      _running = true;
      _hasError = false;
      _result = 'Calling endpoint…';
    });

    try {
      final response = await widget.action();
      if (response['status'] == false) {
        throw QriibMeetException(
          messageFromRoomResponse(response) ?? 'The request was rejected.',
        );
      }
      if (!mounted) return;
      setState(
        () => _result = const JsonEncoder.withIndent('  ').convert(response),
      );
      await widget.onSuccess?.call(context, response);
    } on QriibMeetException catch (error) {
      _showError(error.message);
    } on QriibApiException catch (error) {
      _showError(messageFromResponseBody(error.response) ?? error.message);
    } catch (_) {
      _showError('The operation could not finish.');
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() {
      _hasError = true;
      _result = message;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Text(
            widget.description,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          ...widget.fields,
          const SizedBox(height: 10),
          ElevatedButton.icon(
            onPressed: _running ? null : _run,
            icon: _running
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.play_arrow_rounded),
            label: Text(_running ? 'Calling endpoint…' : 'Run endpoint'),
          ),
          const SizedBox(height: 24),
          _ResultPanel(value: _result, isError: _hasError),
        ],
      ),
    ),
  );
}

class EndpointTextField extends StatelessWidget {
  const EndpointTextField({
    required this.controller,
    required this.label,
    this.hint,
    this.number = false,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final bool number;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextField(
      controller: controller,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(labelText: label, hintText: hint),
    ),
  );
}

class EndpointDateTimeField extends StatelessWidget {
  const EndpointDateTimeField({
    required this.controller,
    required this.label,
    super.key,
  });

  final TextEditingController controller;
  final String label;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(controller.text) ?? now;
    final date = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: now,
      lastDate: DateTime(now.year + 10),
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return;
    final value = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    controller.text =
        '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}T${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextField(
      controller: controller,
      readOnly: true,
      onTap: () => _pick(context),
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: const Icon(Icons.schedule_rounded),
      ),
    ),
  );
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({required this.value, required this.isError});

  final String value;
  final bool isError;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: isError ? const Color(0xFF321B28) : const Color(0xFF131927),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: isError ? const Color(0xFFFF6B8A) : const Color(0xFF2A344A),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.data_object_rounded,
                color: isError
                    ? const Color(0xFFFFA9BA)
                    : const Color(0xFFAFA2FF),
              ),
              const SizedBox(width: 8),
              Text(
                isError ? 'Error' : 'Response',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
          const SizedBox(height: 12),
          SelectableText(
            value,
            style: const TextStyle(fontFamily: 'monospace'),
          ),
        ],
      ),
    ),
  );
}
