import 'package:flutter/material.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

void main() => runApp(const MaterialApp(home: JoinMeetingPage()));

class JoinMeetingPage extends StatefulWidget {
  const JoinMeetingPage({super.key});

  @override
  State<JoinMeetingPage> createState() => _JoinMeetingPageState();
}

class _JoinMeetingPageState extends State<JoinMeetingPage> {
  final _meetings = QriibMeetings();
  bool _joining = false;
  String? _error;

  Future<void> _join() async {
    const finalLink = String.fromEnvironment('QRIIB_FINAL_LINK');
    if (finalLink.isEmpty) {
      setState(() => _error = 'Supply a fresh meeting link first.');
      return;
    }
    setState(() {
      _joining = true;
      _error = null;
    });
    try {
      await _meetings.join(
        context: context,
        finalLink: finalLink,
        configuration: const QriibMeetingConfiguration(
          title: 'Team meeting',
          preJoin: QriibPreJoinConfiguration(enabled: true),
        ),
      );
    } catch (_) {
      // Do not log the link, credentials, or raw server response.
      if (mounted) {
        setState(
            () => _error = 'Unable to join. Request a fresh link and retry.');
      }
    } finally {
      if (mounted) setState(() => _joining = false);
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
                onPressed: _joining ? null : _join,
                child: Text(_joining ? 'Meeting open…' : 'Join meeting'),
              ),
              if (_error != null) Text(_error!),
            ],
          ),
        ),
      );
}
