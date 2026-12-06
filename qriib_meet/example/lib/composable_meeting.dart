import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';

/// A presentation-only composition. The caller owns session subscription,
/// actions (including error handling), and the meeting's lifetime.
class ComposableMeeting extends StatelessWidget {
  const ComposableMeeting(
      {required this.state,
      required this.actions,
      this.languageCode = 'ar',
      super.key});
  final QriibMeetingState state;
  final QriibMeetingActions actions;
  final String languageCode;

  @override
  Widget build(BuildContext context) => QriibMeetingLocalization(
        strings: QriibMeetingStrings(languageCode: languageCode),
        child: Scaffold(
            backgroundColor: const Color(0xff0b0d12),
            body: SafeArea(
              child: Column(children: [
                Expanded(
                    child: QriibVideoGrid(
                        participants: state.participants,
                        itemBuilder: (_, participant, __) =>
                            QriibParticipantTile(participant: participant))),
                QriibRecordingBadge(isRecording: state.isRecording),
                Padding(
                    padding: const EdgeInsets.all(16),
                    child: QriibMeetingToolbar(
                        child: QriibMeetingControls(
                            state: state,
                            actions: actions,
                            ui: const QriibMeetingUiConfig(
                                showRecordingControl: false)))),
              ]),
            )),
      );
}
