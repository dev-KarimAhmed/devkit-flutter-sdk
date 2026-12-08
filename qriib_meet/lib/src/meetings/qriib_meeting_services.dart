import '../chat/qriib_chat.dart';
import 'package:flutter/foundation.dart';
import '../services/qriib_polls.dart';
import 'qriib_meeting_events.dart';

/// Optional capabilities on sessions produced by QriibMeetings. Custom session
/// implementations can continue implementing QriibMeetingSession alone.
abstract interface class QriibMeetingServices {
  Stream<QriibMeetingEvent> get events;
  QriibChatClient? get chat;
  QriibPollsClient? get polls;
  void renewToken();
  void sendToolMessage(QriibToolMessageType type, String message,
      {List<String> sendTo = const []});
}

class QriibHandState {
  const QriibHandState({this.available = false, this.raised = false});
  final bool available, raised;
}

/// Optional capability used by the default meeting-tool hand control.
abstract interface class QriibMeetingHandControls {
  ValueListenable<QriibHandState> get handState;
  Future<void> setHandRaised(bool raised);
}
