import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:qriib_wesal/qriib_wesal.dart';
import '../meeting_configuration.dart';

class ExampleRequestButton extends StatefulWidget {
  const ExampleRequestButton({
    required this.label,
    required this.onRequest,
    this.icon = Icons.play_arrow_rounded,
    super.key,
  });
  final String label;
  final IconData icon;
  final Future<void> Function() onRequest;
  @override
  State<ExampleRequestButton> createState() => _ExampleRequestButtonState();
}

class _ExampleRequestButtonState extends State<ExampleRequestButton> {
  var _loading = false;
  Future<void> _run() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      await widget.onRequest();
    } on QriibApiException catch (error) {
      _message(error.message);
    } on QriibMeetException catch (error) {
      _message(error.message);
    } catch (_) {
      _message('Request failed. Verify the ID, credentials, and room state.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _message(String value) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(value)));
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 58,
    child: ElevatedButton.icon(
      onPressed: _loading ? null : _run,
      icon: _loading
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(widget.icon),
      label: Text(_loading ? 'Loading…' : widget.label),
    ),
  );
}

void showExampleResponse(BuildContext context, Map<String, dynamic> response) {
  if (!context.mounted) return;
  debugPrint(const JsonEncoder.withIndent('  ').convert(response));
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text(
        'Request completed. Response printed to the debug console.',
      ),
    ),
  );
}

Future<void> openMeetingFromResponse({
  required BuildContext context,
  required QriibMeetClient qriib,
  required Map<String, dynamic> response,
  String userName = 'Karim',
  bool audioOnly = false,
}) async {
  final finalLink = finalLinkFromResponse(response);
  if (finalLink == null) {
    throw const QriibMeetException(
      'The response has no final_link to open a meeting.',
    );
  }
  await qriib.meetings.join(
    context: context,
    finalLink: finalLink,
    roomId: meetingRoomIdFromResponse(response),
    userName: userName,
    configuration: meetingConfiguration(audioOnly: audioOnly),
  );
}

/// Preserve the API's room ID for recording when it is not in final_link.
String? meetingRoomIdFromResponse(Map<String, dynamic> response) {
  final data = response['data'];
  final value = data is Map
      ? data['room_id'] ?? response['room_id']
      : response['room_id'];
  return value is String && value.trim().isNotEmpty ? value.trim() : null;
}
