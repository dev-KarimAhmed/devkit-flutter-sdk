import 'dart:async';

import '../http/qriib_api_transport.dart';
import '../qriibkit/qriibkit_client.dart' as engine;
import 'qriib_meet_exception.dart';
import 'qriib_meeting_models.dart';

/// Default Qriib media endpoint used by V.cloud room tokens.
const qriibDefaultMediaServerUrl = 'https://meet.qriib.live/';

/// Qriib-owned meeting controls. No media-engine type is exposed.
abstract class QriibMeetingSession {
  QriibMeetingState get state;
  Stream<QriibMeetingState> get states;

  Future<void> setCameraEnabled(bool enabled);
  Future<void> setMicrophoneEnabled(bool enabled);
  Future<void> leave();
  Future<void> endForAll({required String roomId});
}

class _QriibKitMeetingSession implements QriibMeetingSession {
  _QriibKitMeetingSession._(this._room, this._transport)
      : _state = const QriibMeetingState(
          connection: QriibMeetingConnection.connecting,
          isCameraEnabled: false,
          isMicrophoneEnabled: false,
          participants: [],
        );

  final engine.Room _room;
  final QriibApiTransport? _transport;
  final StreamController<QriibMeetingState> _states =
      StreamController<QriibMeetingState>.broadcast();
  late QriibMeetingState _state;
  var _left = false;

  static Future<QriibMeetingSession> connect({
    required String mediaToken,
    required String serverUrl,
    required QriibApiTransport? transport,
  }) async {
    if (mediaToken.trim().isEmpty) {
      throw const QriibSessionException(
        'The meeting link does not contain a media access token.',
      );
    }
    try {
      await engine.QriibKitClient.initialize();
      final room = engine.Room(
        roomOptions: const engine.RoomOptions(
          defaultCameraCaptureOptions: engine.CameraCaptureOptions(
            cameraPosition: engine.CameraPosition.front,
            maxFrameRate: 30,
          ),
        ),
      );
      final session = _QriibKitMeetingSession._(room, transport);
      room.addListener(session._publishState);
      await room.connect(serverUrl, mediaToken);
      await room.localParticipant?.setCameraEnabled(true);
      await room.localParticipant?.setMicrophoneEnabled(true);
      session._publishState();
      return session;
    } catch (error) {
      throw QriibSessionException('Unable to join the meeting: $error');
    }
  }

  @override
  QriibMeetingState get state => _state;

  @override
  Stream<QriibMeetingState> get states => _states.stream;

  @override
  Future<void> setCameraEnabled(bool enabled) async {
    try {
      await _room.localParticipant?.setCameraEnabled(enabled);
      _publishState(cameraEnabled: enabled);
    } catch (error) {
      throw QriibSessionException('Unable to update the camera: $error');
    }
  }

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async {
    try {
      await _room.localParticipant?.setMicrophoneEnabled(enabled);
      _publishState(microphoneEnabled: enabled);
    } catch (error) {
      throw QriibSessionException('Unable to update the microphone: $error');
    }
  }

  @override
  Future<void> endForAll({required String roomId}) async {
    final transport = _transport;
    if (transport == null) {
      throw const QriibSessionException(
        'Ending a meeting for everyone requires a client with project credentials.',
      );
    }
    try {
      await transport.request(
        scope: QriibCredentialScope.project,
        method: 'POST',
        path: '/rooms/end_room',
        data: {'room_id': roomId},
      );
      await leave();
    } catch (error) {
      throw QriibSessionException(
          'Unable to end the meeting for everyone: $error');
    }
  }

  @override
  Future<void> leave() async {
    if (_left) return;
    _left = true;
    try {
      _room.removeListener(_publishState);
      await _room.disconnect();
      await _room.dispose();
    } finally {
      _state = QriibMeetingState(
        connection: QriibMeetingConnection.disconnected,
        isCameraEnabled: false,
        isMicrophoneEnabled: false,
        participants: _state.participants,
      );
      if (!_states.isClosed) await _states.close();
    }
  }

  void _publishState({bool? cameraEnabled, bool? microphoneEnabled}) {
    if (_left) return;
    final participants = <QriibMeetingParticipant>[
      if (_room.localParticipant != null) _participant(_room.localParticipant!),
      ..._room.remoteParticipants.values.map(_participant),
    ];
    _state = QriibMeetingState(
      connection: _room.connectionState == engine.ConnectionState.connected
          ? QriibMeetingConnection.connected
          : QriibMeetingConnection.connecting,
      isCameraEnabled: cameraEnabled ?? _state.isCameraEnabled,
      isMicrophoneEnabled: microphoneEnabled ?? _state.isMicrophoneEnabled,
      participants: participants,
    );
    if (!_states.isClosed) _states.add(_state);
  }

  QriibMeetingParticipant _participant(engine.Participant participant) {
    engine.VideoTrack? video;
    for (final publication in participant.videoTrackPublications) {
      final candidate = publication.track;
      if (candidate is engine.VideoTrack && !candidate.muted) {
        video = candidate;
        break;
      }
    }
    final name = participant.name.trim();
    return QriibMeetingParticipant(
      id: participant.identity,
      name: name.isEmpty ? participant.identity : name,
      videoTrack: video == null ? null : QriibVideoTrackHandle(video),
    );
  }
}

Future<QriibMeetingSession> createQriibMeetingSession({
  required String mediaToken,
  required String serverUrl,
  required QriibApiTransport? transport,
}) =>
    _QriibKitMeetingSession.connect(
      mediaToken: mediaToken,
      serverUrl: serverUrl,
      transport: transport,
    );
