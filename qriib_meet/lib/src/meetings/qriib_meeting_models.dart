import 'package:meta/meta.dart';

/// Connection state for a Qriib meeting.
enum QriibMeetingConnection { connecting, connected, disconnected }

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
  });

  final QriibMeetingConnection connection;
  final bool isCameraEnabled;
  final bool isMicrophoneEnabled;
  final List<QriibMeetingParticipant> participants;
}
