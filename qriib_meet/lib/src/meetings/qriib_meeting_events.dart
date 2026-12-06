import 'qriib_meeting_models.dart';

/// A meeting notification. New event types may be added in future releases.
/// Events carry Qriib types only; no media-engine or protobuf objects escape.
abstract class QriibMeetingEvent {
  const QriibMeetingEvent();
}

enum QriibMeetingConnectionPhase {
  connecting,
  connected,
  reconnecting,
  reconnected,
  disconnected,
}

enum QriibMeetingDisconnectReason {
  unknown,
  clientInitiated,
  duplicateIdentity,
  serverShutdown,
  participantRemoved,
  roomDeleted,
  stateMismatch,
  joinFailure,
  disconnected,
  signalingConnectionFailure,
  reconnectAttemptsExceeded,
}

class QriibMeetingConnectionEvent extends QriibMeetingEvent {
  const QriibMeetingConnectionEvent(this.phase, {this.reason});

  final QriibMeetingConnectionPhase phase;
  final QriibMeetingDisconnectReason? reason;
}

class QriibMeetingReconnectAttemptEvent extends QriibMeetingEvent {
  const QriibMeetingReconnectAttemptEvent({
    required this.attempt,
    required this.maxAttempts,
    required this.nextRetryDelay,
  });

  final int attempt;
  final int maxAttempts;
  final Duration nextRetryDelay;
}

/// Remote participant arrivals/departures after the initial room connection.
/// Participants already present on joining are available in meeting state.
class QriibParticipantPresenceEvent extends QriibMeetingEvent {
  const QriibParticipantPresenceEvent({
    required this.participantId,
    required this.participantName,
    required this.joined,
  });

  final String participantId;
  final String participantName;
  final bool joined;
}

enum QriibMeetingTrackSource {
  unknown,
  camera,
  microphone,
  screenShareVideo,
  screenShareAudio,
}

enum QriibMeetingTrackChange { published, unpublished, muted, unmuted }

/// Includes local and remote track changes; publication may precede playback.
class QriibParticipantTrackEvent extends QriibMeetingEvent {
  const QriibParticipantTrackEvent({
    required this.participantId,
    required this.isLocal,
    required this.trackId,
    required this.source,
    required this.change,
  });

  final String participantId;
  final bool isLocal;
  final String trackId;
  final QriibMeetingTrackSource source;
  final QriibMeetingTrackChange change;
}

/// Application data from the media data channel. A null sender means the
/// server sent the packet. The payload is copied and cannot be mutated.
class QriibMeetingDataEvent extends QriibMeetingEvent {
  QriibMeetingDataEvent({
    required List<int> data,
    this.participantId,
    this.topic,
  }) : data = List<int>.unmodifiable(data);

  final List<int> data;
  final String? participantId;
  final String? topic;
}

class QriibRecordingChangedEvent extends QriibMeetingEvent {
  const QriibRecordingChangedEvent(this.isRecording);

  /// Server-reported status, not acceptance of a recording command.
  final bool isRecording;
}

class QriibToolRenewalStatusEvent extends QriibMeetingEvent {
  const QriibToolRenewalStatusEvent(this.status);

  final QriibToolRenewalStatus status;
}

/// Emitted for every accepted renewal response, even consecutive renewals.
/// Credentials are deliberately not exposed.
class QriibToolTokenRenewedEvent extends QriibMeetingEvent {
  const QriibToolTokenRenewedEvent();
}

enum QriibExternalMediaAction { play, pause, seekTo }

/// A server command for the application's shared media player.
/// Receiving this event does not create or control a player automatically.
class QriibExternalMediaEvent extends QriibMeetingEvent {
  const QriibExternalMediaEvent({
    required this.action,
    this.position,
    this.fromUserId,
  });

  final QriibExternalMediaAction action;
  final Duration? position;
  final String? fromUserId;
}

/// A host-reclaim notification, not proof of permission for privileged APIs.
class QriibHostReclaimedEvent extends QriibMeetingEvent {
  const QriibHostReclaimedEvent({this.fromUserId, this.toUserId});

  final String? fromUserId;
  final String? toUserId;
}

/// Other messages from the explicitly configured tool WebSocket.
/// Known specialized events are not also delivered as generic messages.
/// Credential messages are withheld. Other payloads are application data and
/// should not be logged indiscriminately.
class QriibToolMessageEvent extends QriibMeetingEvent {
  const QriibToolMessageEvent({
    required this.type,
    required this.typeName,
    required this.message,
    this.fromUserId,
    this.toUserId,
  });

  final int type;
  final String typeName;
  final String message;
  final String? fromUserId;
  final String? toUserId;
}
