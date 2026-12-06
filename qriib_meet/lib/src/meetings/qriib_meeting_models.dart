import 'package:meta/meta.dart';

/// Connection state for a Qriib meeting.
enum QriibMeetingConnection { connecting, connected, disconnected }

/// Best-effort tool-token renewal state, independent of media connectivity.
///
/// This reports observed events, not token validity or server responsiveness.
/// An unanswered renewal request does not currently cause a status change.
enum QriibToolRenewalStatus {
  /// Renewal was not configured.
  disabled,

  /// Preparing or opening the renewal connection.
  connecting,

  /// The renewal socket opened; this does not confirm a renewal response.
  connected,

  /// A valid renewal response was most recently observed. This status can
  /// persist even if later requests receive no response.
  renewed,

  /// A connection failure occurred and another connection will be attempted.
  retrying,

  /// Renewal could not be started; no automatic retry is scheduled.
  unavailable,

  /// Renewal ended with the meeting.
  stopped,
}

/// An opaque video handle rendered only by Qriib meeting widgets.
class QriibVideoTrackHandle {
  @internal
  const QriibVideoTrackHandle(this._engineTrack);

  final Object _engineTrack;

  @internal
  Object get engineTrack => _engineTrack;
}

/// A participant visible in a Qriib meeting.
class QriibMeetingParticipant {
  const QriibMeetingParticipant({
    required this.id,
    required this.name,
    this.videoTrack,
  });

  final String id;
  final String name;
  final QriibVideoTrackHandle? videoTrack;
}

/// Immutable state rendered by a Qriib meeting view.
class QriibMeetingState {
  const QriibMeetingState({
    required this.connection,
    required this.isCameraEnabled,
    required this.isMicrophoneEnabled,
    required this.participants,
    this.isRecording = false,
    this.canControlRecording = false,
    this.isRecordingPending = false,
    this.isRecordingRequestAccepted = false,
    this.recordingUnavailableReason,
    this.toolRenewalStatus = QriibToolRenewalStatus.disabled,
  });

  /// Server-confirmed recording status, never inferred from command acceptance.
  final bool isRecording;
  final bool canControlRecording;

  /// True while sending a command or awaiting status during a bounded window.
  /// Expiry leaves the outcome unknown; retrying can duplicate an accepted command.
  final bool isRecordingPending;

  /// True after acceptance and until reconciliation, expiry, or disconnect.
  /// Acceptance does not confirm that recording started or stopped.
  final bool isRecordingRequestAccepted;
  final String? recordingUnavailableReason;

  /// Observable renewal status; it contains no credentials or error details.
  final QriibToolRenewalStatus toolRenewalStatus;
  final QriibMeetingConnection connection;
  final bool isCameraEnabled;
  final bool isMicrophoneEnabled;
  final List<QriibMeetingParticipant> participants;
}
