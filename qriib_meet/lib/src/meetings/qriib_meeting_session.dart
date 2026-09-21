import 'dart:async';

import '../http/qriib_api_transport.dart';
import '../qriibkit/qriibkit_client.dart' as engine;
import 'qriib_meet_exception.dart';
import 'qriib_meeting_models.dart';
import 'qriib_media_permissions.dart';

/// Default Qriib media endpoint used by V.cloud room tokens.
const qriibDefaultMediaServerUrl = 'https://meet.qriib.live/';

/// Qriib-owned meeting controls. No media-engine type is exposed.
abstract class QriibMeetingSession {
  QriibMeetingState get state;
  Stream<QriibMeetingState> get states;

  String? get roomId;
  String? get localParticipantId;
  String? get localParticipantName;

  Future<void> setCameraEnabled(bool enabled);
  Future<void> setMicrophoneEnabled(bool enabled);
  Future<void> leave();
  Future<void> endForAll({required String roomId});
}

class _QriibKitMeetingSession implements QriibMeetingSession {
  _QriibKitMeetingSession._(this._room, this._transport, this.audioOnly)
      : _state = const QriibMeetingState(
          connection: QriibMeetingConnection.connecting,
          isCameraEnabled: false,
          isMicrophoneEnabled: false,
          participants: [],
        );

  final engine.Room _room;
  final QriibApiTransport? _transport;
  final bool audioOnly;
  final StreamController<QriibMeetingState> _states =
      StreamController<QriibMeetingState>.broadcast();
  late QriibMeetingState _state;
  var _left = false;

  static Future<QriibMeetingSession> connect({
    required String mediaToken,
    required String serverUrl,
    required QriibApiTransport? transport,
    bool audioOnly = false,
  }) async {
    if (mediaToken.trim().isEmpty) {
      throw const QriibSessionException(
        'The meeting link does not contain a media access token.',
      );
    }
    engine.Room? room;
    try {
      final mediaAccess = await requestQriibMeetingMediaAccess(
        requestCamera: !audioOnly,
      );
      await engine.QriibKitClient.initialize();
      room = engine.Room(
        roomOptions: const engine.RoomOptions(
          defaultCameraCaptureOptions: engine.CameraCaptureOptions(
            cameraPosition: engine.CameraPosition.front,
            maxFrameRate: 30,
          ),
        ),
      );
      final session = _QriibKitMeetingSession._(room, transport, audioOnly);
      room.addListener(session._publishState);
      await room.connect(serverUrl, mediaToken);
      await session._enableInitialMedia(mediaAccess);
      session._publishState();
      return session;
    } on QriibMeetException {
      rethrow;
    } catch (_) {
      await room?.disconnect();
      await room?.dispose();
      throw const QriibSessionException(
        'Unable to connect to the meeting. Check your connection and try again.',
      );
    }
  }

  @override
  QriibMeetingState get state => _state;

  @override
  Stream<QriibMeetingState> get states => _states.stream;

  @override
  String? get roomId => _room.name;

  @override
  String? get localParticipantId => _room.localParticipant?.identity;

  @override
  String? get localParticipantName => _room.localParticipant?.name;

  @override
  Future<void> setCameraEnabled(bool enabled) async {
    if (audioOnly) {
      throw const QriibSessionException(
        'Camera is unavailable in an audio-only room.',
      );
    }
    if (enabled && !await _cameraPermissionGranted()) {
      throw const QriibSessionException(
        'Camera permission is required to turn on the camera.',
      );
    }
    try {
      await _room.localParticipant?.setCameraEnabled(enabled);
      _publishState(cameraEnabled: enabled);
    } catch (error) {
      throw QriibSessionException(
        qriibMediaStartFailureMessage(
          error,
          source: QriibMeetingMediaSource.camera,
        ),
      );
    }
  }

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async {
    if (enabled && !await _microphonePermissionGranted()) {
      throw const QriibSessionException(
        'Microphone permission is required to turn on the microphone.',
      );
    }
    try {
      await _room.localParticipant?.setMicrophoneEnabled(enabled);
      _publishState(microphoneEnabled: enabled);
    } catch (error) {
      throw QriibSessionException(
        qriibMediaStartFailureMessage(
          error,
          source: QriibMeetingMediaSource.microphone,
        ),
      );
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

  Future<void> _enableInitialMedia(QriibMeetingMediaAccess access) async {
    if (access.cameraGranted) {
      try {
        await _room.localParticipant?.setCameraEnabled(true);
        _publishState(cameraEnabled: true);
      } catch (_) {
        // A simulator or device without an available camera may still join and
        // receive the meeting. The camera control remains available to retry.
      }
    }
    if (access.microphoneGranted) {
      try {
        await _room.localParticipant?.setMicrophoneEnabled(true);
        _publishState(microphoneEnabled: true);
      } catch (_) {
        // Keep the meeting available when local microphone capture is absent.
      }
    }
  }

  Future<bool> _cameraPermissionGranted() async =>
      requestQriibMeetingMediaPermission(QriibMeetingMediaSource.camera);

  Future<bool> _microphonePermissionGranted() async =>
      requestQriibMeetingMediaPermission(QriibMeetingMediaSource.microphone);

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
  bool audioOnly = false,
}) =>
    _QriibKitMeetingSession.connect(
      mediaToken: mediaToken,
      serverUrl: serverUrl,
      transport: transport,
      audioOnly: audioOnly,
    );
