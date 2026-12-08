import 'package:flutter/material.dart';
import '../meetings/meeting_view.dart';
import '../meetings/qriib_meeting_configuration.dart';
import '../meetings/qriib_meeting_session.dart';
import 'meeting_engine.dart';

export '../meetings/meeting_view.dart' show QriibMeetingView;

/// Backwards-compatible internal route while QriibMeetings is migrated.
class MeetingScreen extends StatelessWidget {
  MeetingScreen({super.key, required MeetingEngineSession session})
      : _session = createQriibMeetingSession(session);

  final QriibMeetingSession _session;

  @override
  Widget build(BuildContext context) => QriibMeetingView(session: _session);
}
