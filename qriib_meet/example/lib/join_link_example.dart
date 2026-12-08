import 'package:flutter/material.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

/// A minimal joining surface that does not embed project management secrets.
class JoinLinkExample extends StatefulWidget {
  const JoinLinkExample({super.key, required this.requestFreshLink});

  /// Obtain a fresh final_link from your authenticated backend on every attempt.
  final Future<String> Function() requestFreshLink;

  @override
  State<JoinLinkExample> createState() => _JoinLinkExampleState();
}

class _JoinLinkExampleState extends State<JoinLinkExample> {
  final _meetings = QriibMeetings();
  bool _busy = false;
  String? _error;

  Future<void> _join() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final link = await widget.requestFreshLink();
      if (!mounted) return;
      await _meetings.join(
        context: context,
        finalLink: link,
        configuration: const QriibMeetingConfiguration(
          title: 'Team meeting',
          preJoin: QriibPreJoinConfiguration(enabled: true),
        ),
      );
    } catch (_) {
      // Do not expose the link or raw backend/SDK errors in UI or logs.
      if (mounted) setState(() => _error = 'Unable to join. Please retry.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Qriib meeting')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton(
                onPressed: _busy ? null : _join,
                child: Text(_busy ? 'Opening meeting…' : 'Join meeting'),
              ),
              if (_error != null) Text(_error!),
            ],
          ),
        ),
      );
}
