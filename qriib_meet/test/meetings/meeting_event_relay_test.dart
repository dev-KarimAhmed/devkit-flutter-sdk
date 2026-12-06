import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:qriib_meet/src/meetings/meeting_event_relay.dart';
import 'package:qriib_meet/src/qriibkit/qriibkit_client.dart' as engine;

class _RemoteParticipant implements engine.RemoteParticipant {
  @override
  String get identity => 'remote-user';
  @override
  String get name => 'Ada';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LocalParticipant implements engine.LocalParticipant {
  @override
  String get identity => 'local-user';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Publication implements engine.RemoteTrackPublication {
  _Publication(this.source);
  @override
  final engine.TrackSource source;
  @override
  String get sid => 'track-1';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> flushEvents() => Future<void>.delayed(Duration.zero);

void main() {
  late engine.EventsEmitter<engine.RoomEvent> source;
  late MeetingEventRelay relay;
  late List<QriibMeetingEvent> received;

  setUp(() {
    source = engine.EventsEmitter<engine.RoomEvent>();
    received = [];
    relay = MeetingEventRelay(onEvent: received.add)..attach(source);
  });

  tearDown(() async {
    await relay.close();
    await source.dispose();
  });

  test('connection lifecycle preserves order, retry details and server reason',
      () async {
    relay.emit(const QriibMeetingConnectionEvent(
        QriibMeetingConnectionPhase.connecting));
    source.emit(const engine.RoomReconnectingEvent());
    source.emit(const engine.RoomAttemptReconnectEvent(
        attempt: 2, maxAttemptsRetry: 10, nextRetryDelaysInMs: 500));
    source.emit(const engine.RoomReconnectedEvent());
    source.emit(engine.RoomDisconnectedEvent(
        reason: engine.DisconnectReason.participantRemoved));
    await flushEvents();
    // Cleanup must not replace the original reason or report a second leave.
    relay.emit(const QriibMeetingConnectionEvent(
        QriibMeetingConnectionPhase.disconnected,
        reason: QriibMeetingDisconnectReason.clientInitiated));
    await flushEvents();
    expect(received.map((e) => e.runtimeType), [
      QriibMeetingConnectionEvent,
      QriibMeetingConnectionEvent,
      QriibMeetingReconnectAttemptEvent,
      QriibMeetingConnectionEvent,
      QriibMeetingConnectionEvent,
    ]);
    expect(
        received.whereType<QriibMeetingConnectionEvent>().map((e) => e.phase), [
      QriibMeetingConnectionPhase.connecting,
      QriibMeetingConnectionPhase.reconnecting,
      QriibMeetingConnectionPhase.reconnected,
      QriibMeetingConnectionPhase.disconnected,
    ]);
    final retry =
        received.whereType<QriibMeetingReconnectAttemptEvent>().single;
    expect(retry.attempt, 2);
    expect(retry.maxAttempts, 10);
    expect(retry.nextRetryDelay, const Duration(milliseconds: 500));
    expect((received.last as QriibMeetingConnectionEvent).reason,
        QriibMeetingDisconnectReason.participantRemoved);
  });

  test('participant and track notifications expose stable IDs and track source',
      () async {
    final participant = _RemoteParticipant();
    final camera = _Publication(engine.TrackSource.camera);
    source.emit(engine.ParticipantConnectedEvent(participant: participant));
    source.emit(engine.TrackPublishedEvent(
        participant: participant, publication: camera));
    source.emit(
        engine.TrackMutedEvent(participant: participant, publication: camera));
    source.emit(engine.TrackUnmutedEvent(
        participant: participant, publication: camera));
    source.emit(engine.TrackUnpublishedEvent(
        participant: participant, publication: camera));
    source.emit(engine.ParticipantDisconnectedEvent(participant: participant));
    source.emit(engine.TrackMutedEvent(
        participant: _LocalParticipant(),
        publication: _Publication(engine.TrackSource.microphone)));
    await flushEvents();
    final presence =
        received.whereType<QriibParticipantPresenceEvent>().toList();
    expect(presence.map((e) => e.joined), [true, false]);
    expect(presence.first.participantId, 'remote-user');
    expect(presence.first.participantName, 'Ada');
    final tracks = received.whereType<QriibParticipantTrackEvent>().toList();
    expect(tracks.take(4).map((e) => e.change), [
      QriibMeetingTrackChange.published,
      QriibMeetingTrackChange.muted,
      QriibMeetingTrackChange.unmuted,
      QriibMeetingTrackChange.unpublished,
    ]);
    expect(tracks.first.source, QriibMeetingTrackSource.camera);
    expect(tracks.first.isLocal, isFalse);
    expect(tracks.first.trackId, 'track-1');
    expect(tracks.last.isLocal, isTrue);
    expect(tracks.last.source, QriibMeetingTrackSource.microphone);
  });

  test('data packets retain sender and topic with an immutable payload',
      () async {
    final bytes = [1, 2, 3];
    source.emit(engine.DataReceivedEvent(
        participant: _RemoteParticipant(), data: bytes, topic: 'chat'));
    source.emit(const engine.DataReceivedEvent(
        participant: null, data: [4], topic: null));
    source.emit(const engine.RoomRecordingStatusChanged(activeRecording: true));
    await flushEvents();
    final packets = received.whereType<QriibMeetingDataEvent>().toList();
    bytes[0] = 99;
    expect(packets.first.data, [1, 2, 3]);
    expect(() => packets.first.data.add(4), throwsUnsupportedError);
    expect(packets.first.participantId, 'remote-user');
    expect(packets.first.topic, 'chat');
    expect(packets.last.participantId, isNull);
    expect(received.whereType<QriibRecordingChangedEvent>().single.isRecording,
        isTrue);
  });

  test('close drains queued events, closes streams, and rejects late events',
      () async {
    final streamed = <QriibMeetingEvent>[];
    final done = Completer<void>();
    relay.events.listen(streamed.add, onDone: done.complete);
    relay.emit(const QriibToolTokenRenewedEvent());
    relay.emit(const QriibToolTokenRenewedEvent());
    await relay.close();
    source.emit(const engine.RoomReconnectedEvent());
    relay.emit(const QriibToolTokenRenewedEvent());
    await done.future;
    await flushEvents();
    expect(received, hasLength(2));
    expect(streamed, received);
  });

  test('a paused event consumer cannot block cleanup', () async {
    final subscription = relay.events.listen((_) {})..pause();
    relay.emit(const QriibToolTokenRenewedEvent());
    await relay.close().timeout(const Duration(seconds: 1));
    await subscription.cancel();
  });

  test('an application callback failure does not stop subsequent delivery',
      () async {
    final errors = <Object>[];
    final done = Completer<void>();
    runZonedGuarded(() async {
      final failingRelay = MeetingEventRelay(onEvent: (event) {
        if (event is QriibToolTokenRenewedEvent) {
          throw StateError('app failure');
        }
        done.complete();
      });
      failingRelay.emit(const QriibToolTokenRenewedEvent());
      failingRelay.emit(const QriibRecordingChangedEvent(true));
      await done.future;
      await failingRelay.close();
    }, (error, _) => errors.add(error));
    await done.future;
    await flushEvents();
    expect(errors, hasLength(1));
  });
}
