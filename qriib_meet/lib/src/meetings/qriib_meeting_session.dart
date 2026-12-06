import 'dart:async';

import '../http/qriib_api_transport.dart';
import '../http/qriib_recorder_transport.dart';
import '../qriibkit/qriibkit_client.dart' as engine;
import '../renewal/tool_token_renewal.dart';
import 'meeting_event_relay.dart';
import 'qriib_meet_exception.dart';
import 'qriib_meeting_events.dart';
import 'qriib_meeting_models.dart';
import 'qriib_meeting_recording.dart';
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

/// Optional recording capability; existing host sessions need not implement it.
abstract class QriibMeetingRecordingSession {
  Future<void> startRecording();
  Future<void> stopRecording();
}

/// Optional event capability, preserving compatibility with custom sessions.
/// The broadcast stream contains future events only and closes on leave.
/// Use `join(onEvent: ...)` to also observe initial connection events.
abstract class QriibMeetingEventSession {
  Stream<QriibMeetingEvent> get events;
}

class _QriibKitMeetingSession
    implements
        QriibMeetingSession,
        QriibMeetingRecordingSession,
        QriibMeetingEventSession {
  _QriibKitMeetingSession._(
      this._room, this._transport, this.audioOnly, this._eventRelay)
      : _state = const QriibMeetingState(
          connection: QriibMeetingConnection.connecting,
          isCameraEnabled: false,
          isMicrophoneEnabled: false,
          participants: [],
        );

  final engine.Room _room;
  final QriibApiTransport? _transport;
  final bool audioOnly;
  final MeetingEventRelay _eventRelay;
  final StreamController<QriibMeetingState> _states =
      StreamController<QriibMeetingState>.broadcast();
  late QriibMeetingState _state;
  var _left = false;
  late final QriibMeetingRecording _recording;
  ToolTokenRenewal? _renewal;
  QriibToolRenewalStatus _renewalStatus = QriibToolRenewalStatus.disabled;

  void _setRenewalStatus(QriibToolRenewalStatus status) {
    if (_left || status == _renewalStatus) return;
    _renewalStatus = status;
    _eventRelay.emit(QriibToolRenewalStatusEvent(status));
    _publishState();
  }

  @override
  Future<void> startRecording() => _recording.setRecording(true);

  @override
  Future<void> stopRecording() => _recording.setRecording(false);

  static Future<QriibMeetingSession> connect({
    required String mediaToken,
    required String serverUrl,
    required QriibApiTransport? transport,
    QriibRecorderTransport? recorder,
    String toolToken = '',
    String fullToken = '',
    Uri? renewalEndpoint,
    bool audioOnly = false,
    void Function(QriibMeetingEvent)? onEvent,
  }) async {
    if (mediaToken.trim().isEmpty) {
      throw const QriibSessionException(
        'The meeting link does not contain a media access token.',
      );
    }
    engine.Room? room;
    _QriibKitMeetingSession? session;
    final eventRelay = MeetingEventRelay(onEvent: onEvent);
    eventRelay.emit(const QriibMeetingConnectionEvent(
        QriibMeetingConnectionPhase.connecting));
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
      final connectedSession =
          _QriibKitMeetingSession._(room, transport, audioOnly, eventRelay);
      session = connectedSession;
      final tokens = ToolTokenHolder(fullToken, toolToken);
      connectedSession._recording = QriibMeetingRecording(
        recorder: recorder,
        toolToken: toolToken,
        currentToolToken: () => tokens.toolToken,
        meetingId: () => connectedSession.roomId,
        onChanged: connectedSession._publishState,
      );
      eventRelay.attach(room.events);
      room.addListener(connectedSession._publishState);
      await room.connect(serverUrl, mediaToken);
      await connectedSession._enableInitialMedia(mediaAccess);
      if (renewalEndpoint != null) {
        unawaited(connectedSession._startRenewal(renewalEndpoint, tokens));
      }
      connectedSession._publishState();
      return connectedSession;
    } catch (error) {
      eventRelay.emit(const QriibMeetingConnectionEvent(
        QriibMeetingConnectionPhase.disconnected,
        reason: QriibMeetingDisconnectReason.joinFailure,
      ));
      try {
        await eventRelay.detach();
        if (session != null) {
          await session.leave();
        } else {
          try {
            await room?.disconnect();
          } finally {
            await room?.dispose();
          }
        }
      } catch (_) {
        // Preserve the original, sanitized connection error if cleanup fails.
      } finally {
        await eventRelay.close();
      }
      if (error is QriibMeetException) rethrow;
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
  Stream<QriibMeetingEvent> get events => _eventRelay.events;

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
    _renewal?.dispose();
    _recording.dispose();
    try {
      await _eventRelay.detach();
      _room.removeListener(_publishState);
      try {
        await _room.disconnect();
      } finally {
        await _room.dispose();
      }
    } finally {
      if (_renewalStatus != QriibToolRenewalStatus.disabled) {
        _eventRelay.emit(
            const QriibToolRenewalStatusEvent(QriibToolRenewalStatus.stopped));
      }
      _eventRelay.emit(const QriibMeetingConnectionEvent(
        QriibMeetingConnectionPhase.disconnected,
        reason: QriibMeetingDisconnectReason.clientInitiated,
      ));
      await _eventRelay.close();
      _state = QriibMeetingState(
        connection: QriibMeetingConnection.disconnected,
        isCameraEnabled: false,
        isMicrophoneEnabled: false,
        participants: _state.participants,
        toolRenewalStatus: _renewalStatus == QriibToolRenewalStatus.disabled
            ? QriibToolRenewalStatus.disabled
            : QriibToolRenewalStatus.stopped,
      );
      if (!_states.isClosed) _states.add(_state);
      if (!_states.isClosed) await _states.close();
    }
  }

  Future<void> _startRenewal(Uri endpoint, ToolTokenHolder tokens) async {
    _setRenewalStatus(QriibToolRenewalStatus.connecting);
    try {
      final sid = await _room.getSid().timeout(const Duration(seconds: 10));
      if (_left) return;
      if (_room.connectionState != engine.ConnectionState.connected) {
        _setRenewalStatus(QriibToolRenewalStatus.unavailable);
        return;
      }
      final participant = _room.localParticipant;
      final renewal = ToolTokenRenewal(
          endpoint: endpoint,
          tokens: tokens,
          roomId: _room.name ?? '',
          roomSid: sid,
          userId: participant?.identity ?? '',
          userSid: participant?.sid ?? '',
          onStatusChanged: _setRenewalStatus,
          onEvent: _eventRelay.emit);
      _renewal = renewal;
      renewal.start();
    } catch (_) {
      _setRenewalStatus(QriibToolRenewalStatus.unavailable);
      // Best effort; media and recording remain available.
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
    final connected = _room.connectionState == engine.ConnectionState.connected;
    _recording.update(connected: connected, recording: _room.isRecording);
    final participants = <QriibMeetingParticipant>[
      if (_room.localParticipant != null) _participant(_room.localParticipant!),
      ..._room.remoteParticipants.values.map(_participant),
    ];
    _state = QriibMeetingState(
      connection: switch (_room.connectionState) {
        engine.ConnectionState.connected => QriibMeetingConnection.connected,
        engine.ConnectionState.disconnected =>
          QriibMeetingConnection.disconnected,
        _ => QriibMeetingConnection.connecting,
      },
      isCameraEnabled:
          cameraEnabled ?? _room.localParticipant?.isCameraEnabled() ?? false,
      isMicrophoneEnabled: microphoneEnabled ??
          _room.localParticipant?.isMicrophoneEnabled() ??
          false,
      participants: participants,
      isRecording: _recording.isRecording,
      canControlRecording: _recording.unavailableReason == null,
      isRecordingPending: _recording.isPending,
      isRecordingRequestAccepted: _recording.isAccepted,
      recordingUnavailableReason: _recording.unavailableReason,
      toolRenewalStatus: _renewalStatus,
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
  QriibRecorderTransport? recorder,
  String toolToken = '',
  String fullToken = '',
  Uri? renewalEndpoint,
  bool audioOnly = false,
  void Function(QriibMeetingEvent)? onEvent,
}) =>
    _QriibKitMeetingSession.connect(
      mediaToken: mediaToken,
      serverUrl: serverUrl,
      transport: transport,
      recorder: recorder,
      toolToken: toolToken,
      fullToken: fullToken,
      renewalEndpoint: renewalEndpoint,
      audioOnly: audioOnly,
      onEvent: onEvent,
    );
