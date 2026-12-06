import 'dart:async';

import '../qriibkit/qriibkit_client.dart' as engine;
import 'qriib_meeting_events.dart';

/// Owns event delivery independently of the meeting route's widget lifecycle.
class MeetingEventRelay {
  MeetingEventRelay({void Function(QriibMeetingEvent)? onEvent}) {
    // Stream listeners isolate application callback failures from networking.
    if (onEvent != null) _events.stream.listen(onEvent);
  }

  final _events = StreamController<QriibMeetingEvent>.broadcast();
  engine.EventsListener<engine.RoomEvent>? _listener;
  bool _closed = false;
  bool _disconnected = false;

  Stream<QriibMeetingEvent> get events => _events.stream;

  void attach(engine.EventsEmitter<engine.RoomEvent> source) {
    assert(_listener == null);
    _listener = engine.EventsListener(source)..listen(_onRoomEvent);
  }

  void emit(QriibMeetingEvent event) {
    if (_closed) return;
    if (event is QriibMeetingConnectionEvent) {
      if (event.phase == QriibMeetingConnectionPhase.disconnected) {
        if (_disconnected) return;
        _disconnected = true;
      } else {
        _disconnected = false;
      }
    }
    _events.add(event);
  }

  Future<void> detach() async {
    final listener = _listener;
    _listener = null;
    await listener?.dispose();
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await detach();
    // A paused consumer must not hold up leaving the meeting.
    unawaited(_events.close());
  }

  void _onRoomEvent(engine.RoomEvent event) {
    switch (event) {
      case engine.RoomConnectedEvent():
        emit(const QriibMeetingConnectionEvent(
            QriibMeetingConnectionPhase.connected));
      case engine.RoomReconnectingEvent():
        emit(const QriibMeetingConnectionEvent(
            QriibMeetingConnectionPhase.reconnecting));
      case engine.RoomReconnectedEvent():
        emit(const QriibMeetingConnectionEvent(
            QriibMeetingConnectionPhase.reconnected));
      case engine.RoomAttemptReconnectEvent():
        emit(QriibMeetingReconnectAttemptEvent(
          attempt: event.attempt,
          maxAttempts: event.maxAttemptsRetry,
          nextRetryDelay: Duration(milliseconds: event.nextRetryDelaysInMs),
        ));
      case engine.RoomDisconnectedEvent():
        emit(QriibMeetingConnectionEvent(
          QriibMeetingConnectionPhase.disconnected,
          reason: _disconnectReason(event.reason),
        ));
      case engine.ParticipantConnectedEvent():
        _presence(event.participant, true);
      case engine.ParticipantDisconnectedEvent():
        _presence(event.participant, false);
      case engine.TrackMutedEvent():
        _track(event.participant, event.publication,
            QriibMeetingTrackChange.muted);
      case engine.TrackUnmutedEvent():
        _track(event.participant, event.publication,
            QriibMeetingTrackChange.unmuted);
      case engine.TrackPublishedEvent():
        _track(event.participant, event.publication,
            QriibMeetingTrackChange.published);
      case engine.TrackUnpublishedEvent():
        _track(event.participant, event.publication,
            QriibMeetingTrackChange.unpublished);
      case engine.LocalTrackPublishedEvent():
        _track(event.participant, event.publication,
            QriibMeetingTrackChange.published);
      case engine.LocalTrackUnpublishedEvent():
        _track(event.participant, event.publication,
            QriibMeetingTrackChange.unpublished);
      case engine.DataReceivedEvent():
        emit(QriibMeetingDataEvent(
          data: event.data,
          participantId: event.participant?.identity,
          topic: event.topic,
        ));
      case engine.RoomRecordingStatusChanged():
        emit(QriibRecordingChangedEvent(event.activeRecording));
    }
  }

  void _presence(engine.Participant participant, bool joined) {
    emit(QriibParticipantPresenceEvent(
      participantId: participant.identity,
      participantName: participant.name,
      joined: joined,
    ));
  }

  void _track(engine.Participant participant,
      engine.TrackPublication publication, QriibMeetingTrackChange change) {
    emit(QriibParticipantTrackEvent(
      participantId: participant.identity,
      isLocal: participant is engine.LocalParticipant,
      trackId: publication.sid,
      source: switch (publication.source) {
        engine.TrackSource.unknown => QriibMeetingTrackSource.unknown,
        engine.TrackSource.camera => QriibMeetingTrackSource.camera,
        engine.TrackSource.microphone => QriibMeetingTrackSource.microphone,
        engine.TrackSource.screenShareVideo =>
          QriibMeetingTrackSource.screenShareVideo,
        engine.TrackSource.screenShareAudio =>
          QriibMeetingTrackSource.screenShareAudio,
      },
      change: change,
    ));
  }

  QriibMeetingDisconnectReason _disconnectReason(
          engine.DisconnectReason? reason) =>
      switch (reason) {
        null ||
        engine.DisconnectReason.unknown =>
          QriibMeetingDisconnectReason.unknown,
        engine.DisconnectReason.clientInitiated =>
          QriibMeetingDisconnectReason.clientInitiated,
        engine.DisconnectReason.duplicateIdentity =>
          QriibMeetingDisconnectReason.duplicateIdentity,
        engine.DisconnectReason.serverShutdown =>
          QriibMeetingDisconnectReason.serverShutdown,
        engine.DisconnectReason.participantRemoved =>
          QriibMeetingDisconnectReason.participantRemoved,
        engine.DisconnectReason.roomDeleted =>
          QriibMeetingDisconnectReason.roomDeleted,
        engine.DisconnectReason.stateMismatch =>
          QriibMeetingDisconnectReason.stateMismatch,
        engine.DisconnectReason.joinFailure =>
          QriibMeetingDisconnectReason.joinFailure,
        engine.DisconnectReason.disconnected =>
          QriibMeetingDisconnectReason.disconnected,
        engine.DisconnectReason.signalingConnectionFailure =>
          QriibMeetingDisconnectReason.signalingConnectionFailure,
        engine.DisconnectReason.reconnectAttemptsExceeded =>
          QriibMeetingDisconnectReason.reconnectAttemptsExceeded,
      };
}
