import 'dart:collection';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';
import 'package:qriib_wiisaal/src/engine/media_event_relay.dart';
import 'package:qriib_wiisaal/src/qriibkit/qriibkit_client.dart' as kit;

class _Participant extends Fake implements kit.RemoteParticipant {
  @override
  String get identity => 'remote';
  @override
  String get sid => 'participant-sid';
  @override
  String get name => 'Name';
  @override
  String? get metadata => '{"role":"guest"}';
}

class _Publication extends Fake implements kit.RemoteTrackPublication {
  @override
  String get sid => 'track-sid';
  @override
  String get name => 'Microphone';
  @override
  kit.TrackSource get source => kit.TrackSource.microphone;
  @override
  bool get muted => true;
}

class _Room extends Fake implements kit.Room {
  @override
  final events = kit.EventsEmitter<kit.RoomEvent>();
  final listeners = <VoidCallback>[];
  @override
  kit.LocalParticipant? get localParticipant => null;
  @override
  UnmodifiableMapView<String, kit.RemoteParticipant> get remoteParticipants =>
      UnmodifiableMapView({});
  @override
  void addListener(VoidCallback listener) => listeners.add(listener);
  @override
  void removeListener(VoidCallback listener) => listeners.remove(listener);
}

void main() {
  test('metadata, permissions, tracks and transcripts expose immutable values',
      () {
    final participant = _Participant(), publication = _Publication();
    final muted = snapshotMediaEvent(kit.TrackMutedEvent(
        participant: participant, publication: publication))!;
    expect(muted.name, 'TrackMutedEvent');
    expect((muted.data['publication'] as Map)['source'], 'microphone');
    expect((muted.data['participant'] as Map)['id'], 'remote');
    final metadata = snapshotMediaEvent(kit.ParticipantMetadataUpdatedEvent(
        participant: participant, metadata: 'new'))!;
    expect(metadata.data['metadata'], 'new');
    final attributes = {'role': 'host'};
    final changed = snapshotMediaEvent(kit.ParticipantAttributesChanged(
        participant: participant, attributes: attributes))!;
    attributes.clear();
    expect(changed.data['attributes'], {'role': 'host'});
    final permissions = snapshotMediaEvent(
        kit.ParticipantPermissionsUpdatedEvent(
            participant: participant,
            permissions: const kit.ParticipantPermissions(canPublish: true),
            oldPermissions: const kit.ParticipantPermissions()))!;
    expect((permissions.data['permissions'] as Map)['canPublish'], isTrue);
    final text = snapshotMediaEvent(kit.TranscriptionEvent(
        participant: participant,
        publication: publication,
        segments: [
          kit.TranscriptionSegment(
              id: 'text',
              text: 'hello',
              language: 'en',
              isFinal: true,
              firstReceivedTime: DateTime.utc(2026),
              lastReceivedTime: DateTime.utc(2026))
        ]))!;
    expect(((text.data['segments'] as List).single as Map)['text'], 'hello');
  });

  test('data payload is copied and disconnect retains its reason', () {
    final bytes = [1, 2, 3];
    final event = snapshotMediaEvent(
        kit.DataReceivedEvent(participant: null, data: bytes, topic: 'topic'))!;
    bytes.clear();
    expect(event.data['data'], [1, 2, 3]);
    expect(event.data['topic'], 'topic');
    final disconnect = snapshotMediaEvent(
        kit.RoomDisconnectedEvent(reason: kit.DisconnectReason.roomDeleted))!;
    expect(disconnect.data['reason'], 'roomDeleted');
    final retry = snapshotMediaEvent(const kit.RoomAttemptReconnectEvent(
        attempt: 2, maxAttemptsRetry: 10, nextRetryDelaysInMs: 3000))!;
    expect(retry.data,
        {'attempt': 2, 'maxAttemptsRetry': 10, 'nextRetryDelaysInMs': 3000});
  });

  test('room relay keeps queued disconnect and stops listening after disposal',
      () async {
    final room = _Room();
    final events = <QriibMeetingEvent>[];
    final relay = MediaEventRelay(room, events.add);
    room.events.emit(const kit.RoomReconnectingEvent());
    room.events.emit(const kit.RoomReconnectedEvent());
    room.events.emit(
        kit.RoomDisconnectedEvent(reason: kit.DisconnectReason.roomDeleted));
    await room.events.dispose();
    await relay.dispose();
    expect(events.map((e) => e.name), [
      'RoomReconnectingEvent',
      'RoomReconnectedEvent',
      'RoomDisconnectedEvent'
    ]);
    expect(events.last.data['reason'], 'roomDeleted');
    expect(room.listeners, isEmpty);
  });
}
