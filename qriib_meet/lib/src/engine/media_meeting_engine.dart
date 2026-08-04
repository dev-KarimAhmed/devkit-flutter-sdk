import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';

import 'final_link_parser.dart';
import 'meeting_engine.dart';

class MediaMeetingEngine implements MeetingEngine {
  const MediaMeetingEngine();

  static const _signalUrl = 'https://meet.qriib.live/';

  @override
  Future<MeetingEngineSession> connect(
    EngineJoinCredentials credentials,
  ) async {
    final room = Room();
    await room.connect(_signalUrl, credentials.connectionToken);
    await room.localParticipant?.setCameraEnabled(true);
    await room.localParticipant?.setMicrophoneEnabled(true);
    return _MediaMeetingSession(room);
  }
}

class _MediaMeetingSession implements MeetingEngineSession {
  _MediaMeetingSession(this._room) {
    _room.addListener(_publishState);
    _publishState();
  }

  final Room _room;
  final _state = ValueNotifier(const MeetingSessionState(participants: []));
  bool _left = false;

  @override
  ValueListenable<MeetingSessionState> get state => _state;

  @override
  Future<void> setCameraEnabled(bool enabled) async {
    await _room.localParticipant?.setCameraEnabled(enabled);
    _publishState(cameraEnabled: enabled);
  }

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async {
    await _room.localParticipant?.setMicrophoneEnabled(enabled);
    _publishState(microphoneEnabled: enabled);
  }

  @override
  Future<void> leave() async {
    if (_left) return;
    _left = true;
    _room.removeListener(_publishState);
    await _room.disconnect();
    await _room.dispose();
    _state.dispose();
  }

  @override
  Widget videoViewFor(MeetingParticipant participant) {
    final track = _videoTrackFor(participant.id);
    return track == null
        ? const ColoredBox(color: Colors.black)
        : VideoTrackRenderer(track, fit: VideoViewFit.cover);
  }

  void _publishState({bool? cameraEnabled, bool? microphoneEnabled}) {
    final old = _state.value;
    final participants = <MeetingParticipant>[];
    final local = _room.localParticipant;
    if (local != null) {
      participants.add(MeetingParticipant(
        id: local.identity,
        label: local.name.isEmpty ? 'You' : local.name,
        isLocal: true,
      ));
    }
    participants.addAll(_room.remoteParticipants.values.map(
      (participant) => MeetingParticipant(
        id: participant.identity,
        label:
            participant.name.isEmpty ? participant.identity : participant.name,
        isLocal: false,
      ),
    ));
    _state.value = MeetingSessionState(
      participants: participants,
      cameraEnabled: cameraEnabled ?? old.cameraEnabled,
      microphoneEnabled: microphoneEnabled ?? old.microphoneEnabled,
    );
  }

  VideoTrack? _videoTrackFor(String participantId) {
    final local = _room.localParticipant;
    if (local?.identity == participantId) return _videoTrack(local);
    final remote = _room.remoteParticipants[participantId];
    return remote == null ? null : _videoTrack(remote);
  }

  VideoTrack? _videoTrack(dynamic participant) {
    for (final publication in participant.videoTrackPublications) {
      final track = publication.track;
      if (track is VideoTrack) return track;
    }
    return null;
  }
}
