import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';

final _random = Random.secure();

String newClientRoomId() {
  final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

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
    if (mounted)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(value)));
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
  String? fallbackRoomId,
  String userName = 'Karim',
  bool audioOnly = false,
}) async {
  final payload = response['data'] is Map
      ? Map<String, dynamic>.from(response['data'] as Map)
      : response;
  final finalLink = payload['final_link'];
  if (finalLink is! String || finalLink.isEmpty)
    throw const QriibMeetException(
      'The response has no final_link to open a meeting.',
    );
  await qriib.meetings.join(
    context: context,
    finalLink: finalLink,
    roomId: (payload['room_id'] ?? payload['id'] ?? fallbackRoomId) as String?,
    userName: userName,
    audioOnly: audioOnly,
  );
}
