import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'final_link_parser.dart';

abstract interface class MeetingEngine {
  Future<MeetingEngineSession> connect(EngineJoinCredentials credentials);
}

abstract interface class MeetingEngineSession {
  ValueListenable<MeetingSessionState> get state;
  Future<void> setCameraEnabled(bool enabled);
  Future<void> setMicrophoneEnabled(bool enabled);
  Future<void> leave();
  Widget videoViewFor(MeetingParticipant participant);
}

class MeetingSessionState {
  const MeetingSessionState({
    required this.participants,
    this.cameraEnabled = true,
    this.microphoneEnabled = true,
  });

  final List<MeetingParticipant> participants;
  final bool cameraEnabled;
  final bool microphoneEnabled;
}

class MeetingParticipant {
  const MeetingParticipant({
    required this.id,
    required this.label,
    required this.isLocal,
  });

  final String id;
  final String label;
  final bool isLocal;
}
