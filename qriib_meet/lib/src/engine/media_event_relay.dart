import 'dart:async';

import '../qriibkit/qriibkit_client.dart' as kit;
import '../qriibkit/stats/stats.dart' as kit;
import '../meetings/qriib_meeting_events.dart';

/// Snapshots engine values at event time, avoiding mutable vendor objects in
/// the public API. Names are explicit so release obfuscation cannot change them.
QriibMeetingEvent? snapshotMediaEvent(kit.QriibKitEvent event) {
  final (name, data) = switch (event) {
    kit.RoomConnectedEvent e => (
        'RoomConnectedEvent',
        <String, Object?>{'metadata': e.metadata}
      ),
    kit.RoomReconnectingEvent e => (
        'RoomReconnectingEvent',
        <String, Object?>{}
      ),
    kit.RoomAttemptReconnectEvent e => (
        'RoomAttemptReconnectEvent',
        <String, Object?>{
          'attempt': e.attempt,
          'maxAttemptsRetry': e.maxAttemptsRetry,
          'nextRetryDelaysInMs': e.nextRetryDelaysInMs
        }
      ),
    kit.RoomReconnectedEvent e => ('RoomReconnectedEvent', <String, Object?>{}),
    kit.RoomDisconnectedEvent e => (
        'RoomDisconnectedEvent',
        <String, Object?>{'reason': e.reason?.name}
      ),
    kit.RoomMetadataChangedEvent e => (
        'RoomMetadataChangedEvent',
        <String, Object?>{'metadata': e.metadata}
      ),
    kit.RoomRecordingStatusChanged e => (
        'RoomRecordingStatusChanged',
        <String, Object?>{'activeRecording': e.activeRecording}
      ),
    kit.ParticipantConnectedEvent e => (
        'ParticipantConnectedEvent',
        <String, Object?>{'participant': participant(e.participant)}
      ),
    kit.ParticipantDisconnectedEvent e => (
        'ParticipantDisconnectedEvent',
        <String, Object?>{'participant': participant(e.participant)}
      ),
    kit.ActiveSpeakersChangedEvent e => (
        'ActiveSpeakersChangedEvent',
        <String, Object?>{'speakers': e.speakers.map(participant).toList()}
      ),
    kit.TrackPublishedEvent e => (
        'TrackPublishedEvent',
        <String, Object?>{
          'participant': participant(e.participant),
          'publication': publication(e.publication)
        }
      ),
    kit.TrackUnpublishedEvent e => (
        'TrackUnpublishedEvent',
        <String, Object?>{
          'participant': participant(e.participant),
          'publication': publication(e.publication)
        }
      ),
    kit.LocalTrackPublishedEvent e => (
        'LocalTrackPublishedEvent',
        <String, Object?>{
          'participant': participant(e.participant),
          'publication': publication(e.publication)
        }
      ),
    kit.LocalTrackUnpublishedEvent e => (
        'LocalTrackUnpublishedEvent',
        <String, Object?>{
          'participant': participant(e.participant),
          'publication': publication(e.publication)
        }
      ),
    kit.TrackSubscribedEvent e => (
        'TrackSubscribedEvent',
        <String, Object?>{
          'participant': participant(e.participant),
          'publication': publication(e.publication)
        }
      ),
    kit.TrackUnsubscribedEvent e => (
        'TrackUnsubscribedEvent',
        <String, Object?>{
          'participant': participant(e.participant),
          'publication': publication(e.publication)
        }
      ),
    kit.TrackMutedEvent e => (
        'TrackMutedEvent',
        <String, Object?>{
          'participant': participant(e.participant),
          'publication': publication(e.publication)
        }
      ),
    kit.TrackUnmutedEvent e => (
        'TrackUnmutedEvent',
        <String, Object?>{
          'participant': participant(e.participant),
          'publication': publication(e.publication)
        }
      ),
    kit.LocalTrackSubscribedEvent e => (
        'LocalTrackSubscribedEvent',
        <String, Object?>{'trackSid': e.trackSid}
      ),
    kit.TrackSubscriptionExceptionEvent e => (
        'TrackSubscriptionExceptionEvent',
        <String, Object?>{
          'participant':
              e.participant == null ? null : participant(e.participant!),
          'trackSid': e.sid,
          'reason': e.reason.name
        }
      ),
    kit.TrackStreamStateUpdatedEvent e => (
        'TrackStreamStateUpdatedEvent',
        <String, Object?>{
          'participant': participant(e.participant),
          'publication': publication(e.publication),
          'streamState': e.streamState.name
        }
      ),
    kit.ParticipantMetadataUpdatedEvent e => (
        'ParticipantMetadataUpdatedEvent',
        <String, Object?>{
          'participant': participant(e.participant),
          'metadata': e.metadata
        }
      ),
    kit.ParticipantNameUpdatedEvent e => (
        'ParticipantNameUpdatedEvent',
        <String, Object?>{
          'participant': participant(e.participant),
          'name': e.name
        }
      ),
    kit.ParticipantAttributesChanged e => (
        'ParticipantAttributesChanged',
        <String, Object?>{
          'participant': participant(e.participant),
          'attributes': e.attributes
        }
      ),
    kit.ParticipantStateUpdatedEvent e => (
        'ParticipantStateUpdatedEvent',
        <String, Object?>{
          'participant': participant(e.participant),
          'state': e.state.name
        }
      ),
    kit.ParticipantConnectionQualityUpdatedEvent e => (
        'ParticipantConnectionQualityUpdatedEvent',
        <String, Object?>{
          'participant': participant(e.participant),
          'connectionQuality': e.connectionQuality.name
        }
      ),
    kit.DataReceivedEvent e => (
        'DataReceivedEvent',
        <String, Object?>{
          'participant':
              e.participant == null ? null : participant(e.participant!),
          'data': e.data,
          'topic': e.topic
        }
      ),
    kit.SpeakingChangedEvent e => (
        'SpeakingChangedEvent',
        <String, Object?>{
          'participant': participant(e.participant),
          'speaking': e.speaking
        }
      ),
    kit.TrackSubscriptionPermissionChangedEvent e => (
        'TrackSubscriptionPermissionChangedEvent',
        <String, Object?>{
          'participant': participant(e.participant),
          'publication': publication(e.publication),
          'state': e.state.name
        }
      ),
    kit.ParticipantPermissionsUpdatedEvent e => (
        'ParticipantPermissionsUpdatedEvent',
        <String, Object?>{
          'participant': participant(e.participant),
          'permissions': permissions(e.permissions),
          'oldPermissions': permissions(e.oldPermissions)
        }
      ),
    kit.TranscriptionEvent e => (
        'TranscriptionEvent',
        <String, Object?>{
          'participant': participant(e.participant),
          'publication':
              e.publication == null ? null : publication(e.publication!),
          'segments': e.segments
              .map((s) => {
                    'id': s.id,
                    'text': s.text,
                    'language': s.language,
                    'isFinal': s.isFinal,
                    'firstReceivedTime': s.firstReceivedTime.toIso8601String(),
                    'lastReceivedTime': s.lastReceivedTime.toIso8601String()
                  })
              .toList()
        }
      ),
    kit.AudioPlaybackStatusChanged e => (
        'AudioPlaybackStatusChanged',
        <String, Object?>{'isPlaying': e.isPlaying}
      ),
    kit.AudioSenderStatsEvent e => (
        'AudioSenderStatsEvent',
        <String, Object?>{
          'stats': stats(e.stats),
          'currentBitrate': e.currentBitrate
        }
      ),
    kit.VideoSenderStatsEvent e => (
        'VideoSenderStatsEvent',
        <String, Object?>{
          'stats': e.stats.map((k, v) => MapEntry(k, stats(v))),
          'currentBitrate': e.currentBitrate,
          'bitrateForLayers': e.bitrateForLayers
        }
      ),
    kit.AudioReceiverStatsEvent e => (
        'AudioReceiverStatsEvent',
        <String, Object?>{
          'stats': stats(e.stats),
          'currentBitrate': e.currentBitrate
        }
      ),
    kit.VideoReceiverStatsEvent e => (
        'VideoReceiverStatsEvent',
        <String, Object?>{
          'stats': stats(e.stats),
          'currentBitrate': e.currentBitrate
        }
      ),
    kit.AudioVisualizerEvent e => (
        'AudioVisualizerEvent',
        <String, Object?>{'trackSid': e.track.sid, 'event': e.event}
      ),
    kit.TrackProcessorUpdateEvent e => (
        'TrackProcessorUpdateEvent',
        <String, Object?>{
          'trackSid': e.track.sid,
          'enabled': e.processor != null
        }
      ),
    kit.PreConnectAudioBufferStartedEvent e => (
        'PreConnectAudioBufferStartedEvent',
        <String, Object?>{
          'sampleRate': e.sampleRate,
          'timeoutMs': e.timeout.inMilliseconds
        }
      ),
    kit.PreConnectAudioBufferStoppedEvent e => (
        'PreConnectAudioBufferStoppedEvent',
        <String, Object?>{
          'bufferedSize': e.bufferedSize,
          'isBufferSent': e.isBufferSent
        }
      ),
    _ => ('', <String, Object?>{}),
  };
  return name.isEmpty
      ? null
      : QriibMeetingEvent(QriibEventChannel.media, name, data);
}

Map<String, Object?> participant(kit.Participant p) => {
      'id': p.identity,
      'sid': p.sid,
      'name': p.name,
      'isLocal': p is kit.LocalParticipant,
      'metadata': p.metadata,
    };
Map<String, Object?> publication(kit.TrackPublication p) => {
      'sid': p.sid,
      'name': p.name,
      'source': p.source.name,
      'muted': p.muted,
    };
Map<String, Object?> permissions(kit.ParticipantPermissions p) => {
      'canSubscribe': p.canSubscribe,
      'canPublish': p.canPublish,
      'canPublishData': p.canPublishData,
      'hidden': p.hidden,
      'canUpdateMetadata': p.canUpdateMetadata,
      'canPublishSources': p.canPublishSources.map((s) => s.name).toList(),
    };
Map<String, Object?> stats(kit.CodecStats s) => {
      'mimeType': s.mimeType,
      'payloadType': s.payloadType,
      'channels': s.channels,
      'clockRate': s.clockRate,
      if (s is kit.SenderStats) ...{
        'streamId': s.streamId,
        'timestamp': s.timestamp,
        'packetsSent': s.packetsSent,
        'bytesSent': s.bytesSent,
        'jitter': s.jitter,
        'packetsLost': s.packetsLost,
        'roundTripTime': s.roundTripTime,
      },
      if (s is kit.ReceiverStats) ...{
        'streamId': s.streamId,
        'timestamp': s.timestamp,
        'packetsReceived': s.packetsReceived,
        'bytesReceived': s.bytesReceived,
        'jitter': s.jitter,
        'packetsLost': s.packetsLost,
        'jitterBufferDelay': s.jitterBufferDelay,
      },
      if (s is kit.VideoSenderStats) ...{
        'frameWidth': s.frameWidth,
        'frameHeight': s.frameHeight,
        'framesPerSecond': s.framesPerSecond,
        'framesSent': s.framesSent,
        'qualityLimitationReason': s.qualityLimitationReason,
      },
    };

class MediaEventRelay {
  MediaEventRelay(this.room, this.onEvent) {
    _roomSubscription = room.events.streamCtrl.stream.listen((event) {
      _emit(event);
      _syncSources();
    });
    room.addListener(_syncSources);
    _syncSources();
  }
  final kit.Room room;
  final void Function(QriibMeetingEvent) onEvent;
  late final StreamSubscription<kit.RoomEvent> _roomSubscription;
  final _participants =
      <kit.Participant, StreamSubscription<kit.ParticipantEvent>>{};
  final _tracks = <kit.Track, StreamSubscription<kit.TrackEvent>>{};
  bool _closed = false;
  void _emit(kit.QriibKitEvent event, {String? trackSid}) {
    if (_closed) return;
    final snapshot = snapshotMediaEvent(event);
    if (snapshot != null) {
      try {
        onEvent(trackSid == null
            ? snapshot
            : QriibMeetingEvent(snapshot.channel, snapshot.name,
                {...snapshot.data, 'trackSid': trackSid}));
      } catch (_) {}
    }
  }

  void _syncSources() {
    if (_closed) return;
    final participants = <kit.Participant>{
      if (room.localParticipant != null) room.localParticipant!,
      ...room.remoteParticipants.values,
    };
    for (final p in _participants.keys.toList()) {
      if (!participants.contains(p)) {
        unawaited(_participants.remove(p)!.cancel());
      }
    }
    final tracks = <kit.Track>{};
    for (final p in participants) {
      _participants.putIfAbsent(
          p,
          () => p.events.streamCtrl.stream.listen((e) {
                // All other participant events are already forwarded by Room.
                if (e is kit.SpeakingChangedEvent) _emit(e);
                _syncSources();
              }));
      for (final publication in p.trackPublications.values) {
        if (publication.track != null) tracks.add(publication.track!);
      }
    }
    for (final t in _tracks.keys.toList()) {
      if (!tracks.contains(t)) unawaited(_tracks.remove(t)!.cancel());
    }
    for (final t in tracks) {
      _tracks.putIfAbsent(
          t,
          () => t.events.streamCtrl.stream
              .listen((e) => _emit(e, trackSid: t.sid)));
    }
  }

  Future<void> dispose() async {
    if (_closed) return;
    _closed = true;
    room.removeListener(_syncSources);
    await _roomSubscription.cancel();
    for (final s in [..._participants.values, ..._tracks.values]) {
      await s.cancel();
    }
    _participants.clear();
    _tracks.clear();
  }
}
