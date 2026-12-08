import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;

import '../meetings/qriib_audio_device.dart';
import '../meetings/qriib_camera_selector.dart';
import '../meetings/qriib_meet_exception.dart';
import '../qriibkit/qriibkit_client.dart' as qriibkit;
import '../qriibkit/support/native.dart' show Native;
import '../qriibkit/support/platform.dart';
import 'final_link_parser.dart';
import 'meeting_engine.dart';
import 'media_event_relay.dart';
import '../meetings/qriib_meeting_events.dart';
import '../meetings/qriib_meeting_features.dart' show meetingJson;

typedef QriibKitRoomFactory = QriibKitRoom Function();
typedef QriibKitVideoViewFactory = Widget Function(
  QriibKitVideoTrackHandle track,
);

class MediaMeetingEngine implements MeetingEngine {
  const MediaMeetingEngine({
    this.onEvent,
    this.useIOSBroadcastExtension = false,
    this.videoInputId,
    this.previewVideo = true,
    QriibKitRoomFactory roomFactory = _createQriibKitRoom,
    QriibKitVideoViewFactory videoViewFactory = _createQriibKitVideoView,
  })  : _roomFactory = roomFactory,
        _videoViewFactory = videoViewFactory;

  static const _signalUrl = 'https://meet.qriib.live/';

  final bool useIOSBroadcastExtension;
  final bool previewVideo;
  final String? videoInputId;
  final QriibKitRoomFactory _roomFactory;
  final void Function(QriibMeetingEvent)? onEvent;
  final QriibKitVideoViewFactory _videoViewFactory;

  @override
  Future<MeetingEngineSession> connect(
    EngineJoinCredentials credentials, {
    bool initialCameraEnabled = true,
    bool initialMicrophoneEnabled = true,
    String? localUserName,
  }) async {
    QriibKitRoom? room;
    var connected = false;
    try {
      final createdRoom = _roomFactory == _createQriibKitRoom
          ? _VendoredQriibKitRoom(
              useIOSBroadcastExtension: useIOSBroadcastExtension,
              videoInputId: videoInputId)
          : _roomFactory();
      room = createdRoom;
      if (createdRoom is QriibKitEventSource) {
        (createdRoom as QriibKitEventSource).setEventHandler(onEvent);
      }
      await createdRoom.connect(_signalUrl, credentials.connectionToken);
      connected = true;
      if (!createdRoom.hasLocalParticipant) {
        throw StateError('Qriib local participant is unavailable.');
      }
      if (createdRoom is MeetingMetadataSource) {
        final snapshots =
            (createdRoom as MeetingMetadataSource).featureSnapshot();
        Map<String, dynamic> local = {}, roomMeta = {};
        for (final event in snapshots) {
          if (event.name == 'RoomConnectedEvent') {
            roomMeta = meetingJson(event.data['metadata']);
          }
          final p = meetingJson(event.data['participant']);
          if (p['isLocal'] == true) local = meetingJson(p['metadata']);
        }
        final admin = ['host', 'moderator'].contains(local['role']) ||
            local['is_temp_host'] == true;
        final locks = meetingJson(local['lock_settings']);
        final defaults = meetingJson(roomMeta['default_lock_settings']);
        final roomFeatures = meetingJson(roomMeta['room_features']);
        if (local['wait_for_approval'] == true) {
          if (createdRoom is MeetingPlaybackControl) {
            await (createdRoom as MeetingPlaybackControl)
                .setPlaybackEnabled(false);
          }
          initialCameraEnabled = false;
          initialMicrophoneEnabled = false;
        } else if (!admin) {
          initialCameraEnabled = initialCameraEnabled &&
              locks['lock_webcam'] != true &&
              defaults['lock_webcam'] != true &&
              roomFeatures['allow_webcams'] != false;
          initialMicrophoneEnabled = initialMicrophoneEnabled &&
              locks['lock_microphone'] != true &&
              defaults['lock_microphone'] != true;
        }
      }
      await createdRoom.setCameraEnabled(initialCameraEnabled);
      await createdRoom.setMicrophoneEnabled(initialMicrophoneEnabled);
      return _MediaMeetingSession(createdRoom, _videoViewFactory,
          localUserName: localUserName);
    } catch (_) {
      if (room != null) {
        await _cleanUpFailedConnection(room, connected: connected);
      }
      throw _mediaEngineFailure();
    }
  }

  @override
  Future<MeetingPreviewSession> createPreview() =>
      _MediaPreviewSession.create(_videoViewFactory, previewVideo);

  Future<void> _cleanUpFailedConnection(
    QriibKitRoom room, {
    required bool connected,
  }) async {
    if (connected) {
      try {
        await room.disconnect();
      } catch (_) {
        // Preserve the Qriib-safe connection error below.
      }
    }
    try {
      await room.dispose();
    } catch (_) {
      // Preserve the Qriib-safe connection error below.
    }
  }
}

class _MediaMeetingSession
    implements
        MeetingEngineSession,
        MeetingRenewalIdentitySource,
        MeetingMetadataSource,
        MeetingPlaybackControl {
  @override
  List<QriibMeetingEvent> featureSnapshot() => _room is MeetingMetadataSource
      ? (_room as MeetingMetadataSource).featureSnapshot()
      : const [];
  @override
  Future<void> setPlaybackEnabled(bool enabled) async {
    if (_room is MeetingPlaybackControl) {
      await (_room as MeetingPlaybackControl).setPlaybackEnabled(enabled);
    }
  }

  _MediaMeetingSession(this._room, this._videoViewFactory,
      {this.localUserName}) {
    var listenerAdded = false;
    try {
      _room.addListener(_publishState);
      listenerAdded = true;
      unawaited(_refreshDevices());
      _publishState();
    } catch (_) {
      if (listenerAdded) {
        try {
          _room.removeListener(_publishState);
        } catch (_) {
          // Room cleanup is still attempted by MediaMeetingEngine.connect.
        }
      }
      rethrow;
    }
  }

  final QriibKitRoom _room;
  final QriibKitVideoViewFactory _videoViewFactory;
  final String? localUserName;
  final _state = ValueNotifier(const MeetingSessionState(participants: []));
  List<qriibkit.MediaDevice> _rawAudioInputs = const [];
  List<qriibkit.MediaDevice> _rawAudioOutputs = const [];
  Future<void>? _leaveFuture;
  bool _leavingOrLeft = false;

  @override
  Future<MeetingRenewalIdentity?> renewalIdentity() async =>
      _room is QriibKitRenewalIdentitySource
          ? (_room as QriibKitRenewalIdentitySource).renewalIdentity()
          : null;

  @override
  ValueListenable<MeetingSessionState> get state => _state;

  @override
  Future<void> setCameraEnabled(bool enabled) async {
    try {
      await _room.setCameraEnabled(enabled);
      _publishState(cameraEnabled: enabled);
    } catch (_) {
      throw _mediaEngineFailure();
    }
  }

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async {
    try {
      await _room.setMicrophoneEnabled(enabled);
      _publishState(microphoneEnabled: enabled);
    } catch (_) {
      throw _mediaEngineFailure();
    }
  }

  @override
  Future<void> setScreenShareEnabled(bool enabled) async {
    try {
      await _room.setScreenShareEnabled(enabled);
      // Not forced to [enabled]: the user may have declined the capture
      // consent, in which case the local track never started.
      _publishState();
    } catch (_) {
      throw _mediaEngineFailure();
    }
  }

  @override
  Future<void> switchCamera() async {
    try {
      await _room.switchCamera();
      _publishState();
    } catch (_) {
      throw _mediaEngineFailure();
    }
  }

  Future<void> _refreshDevices() async {
    // Runs guarded: the underlying platform hardware singleton reports
    // enumeration failures (e.g. no platform channel available) through an
    // unawaited Future of its own, so a plain try/catch here would not
    // catch them. Device enumeration is best-effort and must never fail
    // the meeting connection.
    final completer = Completer<void>();
    runZonedGuarded(() async {
      try {
        _rawAudioInputs = await qriibkit.Hardware.instance.audioInputs();
        _rawAudioOutputs = await qriibkit.Hardware.instance.audioOutputs();
        _publishState();
      } catch (_) {
        // Leave devices unset on failure.
      } finally {
        if (!completer.isCompleted) completer.complete();
      }
    }, (_, __) {
      if (!completer.isCompleted) completer.complete();
    });
    await completer.future;
  }

  @override
  Future<void> selectAudioInput(QriibAudioDevice device) async {
    final match = _rawAudioInputs
        .where((candidate) => candidate.deviceId == device.id)
        .firstOrNull;
    if (match == null) return;
    try {
      await qriibkit.Hardware.instance.selectAudioInput(match);
      _publishState();
    } catch (_) {
      throw _mediaEngineFailure();
    }
  }

  @override
  Future<void> selectAudioOutput(QriibAudioDevice device) async {
    final match = _rawAudioOutputs
        .where((candidate) => candidate.deviceId == device.id)
        .firstOrNull;
    if (match == null) return;
    try {
      await qriibkit.Hardware.instance.selectAudioOutput(match);
      _publishState();
    } catch (_) {
      throw _mediaEngineFailure();
    }
  }

  @override
  Future<void> setSpeakerphoneOn(bool enabled) async {
    try {
      await qriibkit.Hardware.instance.setSpeakerphoneOn(enabled);
      _publishState();
    } catch (_) {
      throw _mediaEngineFailure();
    }
  }

  @override
  Future<void> leave() => _leaveFuture ??= _performLeave();

  Future<void> _performLeave() async {
    _leavingOrLeft = true;
    var failed = false;
    try {
      _room.removeListener(_publishState);
    } catch (_) {
      failed = true;
    }
    try {
      await _room.disconnect();
    } catch (_) {
      failed = true;
    }
    try {
      await _room.dispose();
    } catch (_) {
      failed = true;
    }
    try {
      _state.dispose();
    } catch (_) {
      failed = true;
    }
    if (failed) {
      throw _mediaEngineFailure();
    }
  }

  @override
  Widget videoViewFor(MeetingParticipant participant) {
    try {
      final track = _room.videoTrackFor(participant.id);
      return track == null
          ? const ColoredBox(color: Colors.black)
          : _videoViewFactory(track);
    } catch (_) {
      throw _mediaEngineFailure();
    }
  }

  void _publishState({
    bool? cameraEnabled,
    bool? microphoneEnabled,
  }) {
    if (_leavingOrLeft) return;
    final old = _state.value;
    final roomParticipants = _room.participants;
    var localSharing = false;
    for (final participant in roomParticipants) {
      if (participant.isLocal) localSharing = participant.isScreenSharing;
    }
    if (old.screenShareEnabled &&
        !localSharing &&
        qriibkit.qriibKitPlatformIs(qriibkit.PlatformType.android)) {
      // The share ended outside our control (e.g. the system "Stop sharing"
      // notification); release the foreground service.
      unawaited(Native.stopScreenShareForegroundService());
    }
    final participants = roomParticipants
        .map(
          (participant) => MeetingParticipant(
            id: participant.id,
            label: participant.isLocal && (localUserName?.isNotEmpty ?? false)
                ? localUserName!
                : (participant.name.isEmpty
                    ? (participant.isLocal ? 'You' : participant.id)
                    : participant.name),
            isLocal: participant.isLocal,
            isScreenSharing: participant.isScreenSharing,
            isMicrophoneEnabled: participant.isMicrophoneEnabled,
            isCameraEnabled: participant.isCameraEnabled,
            isSpeaking: participant.isSpeaking,
            connectionQuality: participant.connectionQuality,
          ),
        )
        .toList(growable: false);
    _state.value = MeetingSessionState(
      isDisconnected: _room.isDisconnected,
      participants: participants,
      cameraEnabled: cameraEnabled ?? old.cameraEnabled,
      microphoneEnabled: microphoneEnabled ?? old.microphoneEnabled,
      screenShareEnabled: localSharing,
      recordingStatus: _room is QriibKitRecordingStatusSource
          ? (_room as QriibKitRecordingStatusSource).recordingStatus
          : MeetingRecordingStatus.unknown,
      canSwitchCameraPosition: qriibkit.qriibKitPlatformIsMobile(),
      audioInputs: _rawAudioInputs
          .map(
            (device) => QriibAudioDevice(
              id: device.deviceId,
              label: device.label,
              kind: QriibAudioDeviceKind.input,
            ),
          )
          .toList(growable: false),
      audioOutputs: _rawAudioOutputs
          .map(
            (device) => QriibAudioDevice(
              id: device.deviceId,
              label: device.label,
              kind: QriibAudioDeviceKind.output,
            ),
          )
          .toList(growable: false),
      selectedAudioInputId:
          qriibkit.Hardware.instance.selectedAudioInput?.deviceId,
      selectedAudioOutputId:
          qriibkit.Hardware.instance.selectedAudioOutput?.deviceId,
      speakerOn: qriibkit.Hardware.instance.speakerOn ?? true,
      canSelectSpecificDevice: qriibkit.qriibKitPlatformIsDesktop(),
      canToggleSpeakerphone: qriibkit.Hardware.instance.canSwitchSpeakerphone,
    );
  }
}

abstract interface class QriibKitRenewalIdentitySource {
  Future<MeetingRenewalIdentity?> renewalIdentity();
}

/// Optional capability; changes are delivered through the room listener.
abstract interface class QriibKitRecordingStatusSource {
  MeetingRecordingStatus get recordingStatus;
}

abstract interface class QriibKitRoom {
  Future<void> connect(String signalUrl, String connectionToken);
  bool get hasLocalParticipant;
  bool get isDisconnected;
  Future<void> setCameraEnabled(bool enabled);
  Future<void> setMicrophoneEnabled(bool enabled);
  Future<void> setScreenShareEnabled(bool enabled);
  Future<void> switchCamera();
  List<QriibKitParticipantData> get participants;
  void addListener(VoidCallback listener);
  void removeListener(VoidCallback listener);
  QriibKitVideoTrackHandle? videoTrackFor(String participantId);
  Future<void> disconnect();
  Future<void> dispose();
}

class QriibKitParticipantData {
  const QriibKitParticipantData({
    required this.id,
    required this.name,
    required this.isLocal,
    this.isScreenSharing = false,
    this.isMicrophoneEnabled = true,
    this.isCameraEnabled = true,
    this.isSpeaking = false,
    this.connectionQuality = MeetingConnectionQuality.unknown,
  });

  final String id;
  final String name;
  final bool isLocal;
  final bool isScreenSharing;
  final bool isMicrophoneEnabled;
  final bool isCameraEnabled;
  final bool isSpeaking;
  final MeetingConnectionQuality connectionQuality;
}

class QriibKitVideoTrackHandle {
  const QriibKitVideoTrackHandle(this.value);

  final Object value;
}

QriibKitRoom _createQriibKitRoom() => _VendoredQriibKitRoom();

Widget _createQriibKitVideoView(QriibKitVideoTrackHandle handle) {
  final track = handle.value;
  if (track is! qriibkit.VideoTrack) {
    throw StateError('QriibKit video track has an unexpected type.');
  }
  // A shared screen must be shown whole (letterboxed), never cropped the way
  // a camera feed is.
  final isScreenShare = track.source == qriibkit.TrackSource.screenShareVideo;
  return qriibkit.VideoTrackRenderer(
    track,
    fit: isScreenShare
        ? qriibkit.VideoViewFit.contain
        : qriibkit.VideoViewFit.cover,
  );
}

QriibMeetException _mediaEngineFailure() => const QriibMeetException(
      'Qriib could not complete the meeting media operation.',
    );

class _MediaPreviewSession
    implements MeetingPreviewSession, QriibCameraSelector {
  _MediaPreviewSession._(this._videoViewFactory, this._videoAvailable);
  final bool _videoAvailable;
  Map<String, String> _videoInputs = const {};
  String? _videoInputId;

  final QriibKitVideoViewFactory _videoViewFactory;
  final _state = ValueNotifier(const MeetingPreviewState());

  qriibkit.LocalVideoTrack? _cameraTrack;
  qriibkit.LocalAudioTrack? _micTrack;
  List<qriibkit.MediaDevice> _rawAudioInputs = const [];
  List<qriibkit.MediaDevice> _rawAudioOutputs = const [];
  bool _disposed = false;

  static Future<MeetingPreviewSession> create(
    QriibKitVideoViewFactory videoViewFactory,
    bool videoAvailable,
  ) async {
    final session = _MediaPreviewSession._(videoViewFactory, videoAvailable);
    try {
      await session._start();
      return session;
    } catch (_) {
      await session.dispose();
      throw _mediaEngineFailure();
    }
  }

  Future<void> _start() async {
    if (_videoAvailable) {
      _cameraTrack = await qriibkit.LocalVideoTrack.createCameraTrack();
      final cameras = await qriibkit.Hardware.instance.videoInputs();
      _videoInputs =
          Map.unmodifiable({for (final d in cameras) d.deviceId: d.label});
    }
    _micTrack = await qriibkit.LocalAudioTrack.create();
    await _refreshDevices();
  }

  Future<void> _refreshDevices() async {
    _rawAudioInputs = await qriibkit.Hardware.instance.audioInputs();
    _rawAudioOutputs = await qriibkit.Hardware.instance.audioOutputs();
    _publishState();
  }

  @override
  ValueListenable<MeetingPreviewState> get state => _state;

  @override
  Widget previewVideoView() {
    final track = _cameraTrack;
    if (track == null) {
      return const ColoredBox(color: Colors.black);
    }
    return _videoViewFactory(QriibKitVideoTrackHandle(track));
  }

  @override
  Future<void> setCameraEnabled(bool enabled) async {
    if (enabled) {
      if (!_videoAvailable) return;
      _cameraTrack ??= await qriibkit.LocalVideoTrack.createCameraTrack(
          qriibkit.CameraCaptureOptions(deviceId: _videoInputId));
    } else {
      final track = _cameraTrack;
      _cameraTrack = null;
      await track?.stop();
    }
    _publishState();
  }

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async {
    if (enabled) {
      _micTrack ??= await qriibkit.LocalAudioTrack.create();
    } else {
      final track = _micTrack;
      _micTrack = null;
      await track?.stop();
    }
    _publishState();
  }

  @override
  Future<void> selectVideoInput(String deviceId) async {
    if (!_videoInputs.containsKey(deviceId)) return;
    await _cameraTrack?.switchCamera(deviceId);
    _videoInputId = deviceId;
    _publishState();
  }

  @override
  Future<void> selectAudioInput(QriibAudioDevice device) async {
    final match = _rawAudioInputs
        .where((candidate) => candidate.deviceId == device.id)
        .firstOrNull;
    if (match == null) return;
    await qriibkit.Hardware.instance.selectAudioInput(match);
    _publishState();
  }

  @override
  Future<void> selectAudioOutput(QriibAudioDevice device) async {
    final match = _rawAudioOutputs
        .where((candidate) => candidate.deviceId == device.id)
        .firstOrNull;
    if (match == null) return;
    await qriibkit.Hardware.instance.selectAudioOutput(match);
    _publishState();
  }

  @override
  Future<void> setSpeakerphoneOn(bool enabled) async {
    await qriibkit.Hardware.instance.setSpeakerphoneOn(enabled);
    _publishState();
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final camera = _cameraTrack;
    final mic = _micTrack;
    _cameraTrack = null;
    _micTrack = null;
    await camera?.stop();
    await mic?.stop();
    _state.dispose();
  }

  void _publishState() {
    if (_disposed) return;
    _state.value = MeetingPreviewState(
      videoInputs: _videoInputs,
      videoAvailable: _videoAvailable,
      selectedVideoInputId: _videoInputId,
      cameraEnabled: _cameraTrack != null,
      microphoneEnabled: _micTrack != null,
      audioInputs: _rawAudioInputs
          .map(
            (device) => QriibAudioDevice(
              id: device.deviceId,
              label: device.label,
              kind: QriibAudioDeviceKind.input,
            ),
          )
          .toList(growable: false),
      audioOutputs: _rawAudioOutputs
          .map(
            (device) => QriibAudioDevice(
              id: device.deviceId,
              label: device.label,
              kind: QriibAudioDeviceKind.output,
            ),
          )
          .toList(growable: false),
      selectedAudioInputId:
          qriibkit.Hardware.instance.selectedAudioInput?.deviceId,
      selectedAudioOutputId:
          qriibkit.Hardware.instance.selectedAudioOutput?.deviceId,
      speakerOn: qriibkit.Hardware.instance.speakerOn ?? true,
      canSelectSpecificDevice: qriibkit.qriibKitPlatformIsDesktop(),
      canToggleSpeakerphone: qriibkit.Hardware.instance.canSwitchSpeakerphone,
    );
  }
}

abstract interface class QriibKitEventSource {
  void setEventHandler(void Function(QriibMeetingEvent)? handler);
}

class _VendoredQriibKitRoom
    implements
        QriibKitRoom,
        QriibKitRecordingStatusSource,
        QriibKitEventSource,
        QriibKitRenewalIdentitySource,
        MeetingMetadataSource,
        MeetingPlaybackControl {
  @override
  List<QriibMeetingEvent> featureSnapshot() => [
        QriibMeetingEvent(QriibEventChannel.media, 'RoomConnectedEvent',
            {'metadata': _room.metadata}),
        for (final p in <qriibkit.Participant>[
          if (_room.localParticipant != null) _room.localParticipant!,
          ..._room.remoteParticipants.values
        ])
          QriibMeetingEvent(QriibEventChannel.media,
              'ParticipantConnectedEvent', {'participant': participant(p)}),
      ];
  bool _playbackEnabled = true;
  @override
  Future<void> setPlaybackEnabled(bool enabled) async {
    _playbackEnabled = enabled;
    for (final p in _room.remoteParticipants.values) {
      for (final publication in p.audioTrackPublications) {
        final track = publication.track;
        if (track != null) {
          if (enabled) {
            await track.enable();
          } else {
            await track.disable();
          }
        }
      }
    }
  }

  _VendoredQriibKitRoom(
      {bool useIOSBroadcastExtension = false, String? videoInputId})
      : _room = qriibkit.Room(
            roomOptions: _roomOptions(useIOSBroadcastExtension, videoInputId));

  final qriibkit.Room _room;
  MediaEventRelay? _eventRelay;

  @override
  void setEventHandler(void Function(QriibMeetingEvent)? handler) {
    if (handler != null && _eventRelay == null) {
      _eventRelay = MediaEventRelay(_room, (event) {
        if (!_playbackEnabled && event.name == 'TrackSubscribedEvent') {
          unawaited(setPlaybackEnabled(false).catchError((Object _) {}));
        }
        handler(event);
      });
    }
  }

  /// Screen-share defaults tuned so the shared screen stays *live*.
  ///
  /// The engine's own default is 1080p at 2.5 Mbps with a
  /// maintain-resolution degradation policy; on a phone uplink the encoder
  /// then keeps the resolution and starves the frame rate, so viewers see a
  /// frame frozen for seconds at a time. Capturing at 720p/15 fps on mobile
  /// with a `balanced` policy keeps motion flowing under bandwidth pressure.
  static qriibkit.RoomOptions _roomOptions(
      bool broadcast, String? videoInputId) {
    final mobile = qriibKitPlatformIsMobile();
    return qriibkit.RoomOptions(
      defaultCameraCaptureOptions:
          qriibkit.CameraCaptureOptions(deviceId: videoInputId),
      defaultScreenShareCaptureOptions: qriibkit.ScreenShareCaptureOptions(
        useiOSBroadcastExtension: broadcast,
        params: mobile
            ? qriibkit.VideoParametersPresets.screenShareH720FPS15
            : qriibkit.VideoParametersPresets.screenShareH1080FPS15,
        maxFrameRate: 15,
      ),
      defaultVideoPublishOptions: qriibkit.VideoPublishOptions(
        screenShareEncoding: qriibkit.VideoEncoding(
          maxBitrate: (mobile ? 1500 : 2500) * 1000,
          maxFramerate: 15,
        ),
        degradationPreference: qriibkit.DegradationPreference.balanced,
      ),
    );
  }

  @override
  Future<MeetingRenewalIdentity?> renewalIdentity() async {
    final local = _room.localParticipant;
    final roomId = _room.name;
    if (local == null ||
        roomId == null ||
        roomId.isEmpty ||
        local.identity.isEmpty ||
        local.sid.isEmpty) {
      return null;
    }
    final sid = await _room.getSid();
    if (sid.isEmpty) return null;
    return MeetingRenewalIdentity(roomId, sid, local.identity, local.sid);
  }

  @override
  bool get hasLocalParticipant => _room.localParticipant != null;

  @override
  MeetingRecordingStatus get recordingStatus =>
      _room.connectionState != qriibkit.ConnectionState.connected
          ? MeetingRecordingStatus.unknown
          : _room.isRecording
              ? MeetingRecordingStatus.active
              : MeetingRecordingStatus.inactive;

  @override
  bool get isDisconnected =>
      _room.connectionState == qriibkit.ConnectionState.disconnected;

  @override
  List<QriibKitParticipantData> get participants {
    final result = <QriibKitParticipantData>[];
    final local = _room.localParticipant;
    if (local != null) {
      result.add(_participantData(local, isLocal: true));
    }
    result.addAll(
      _room.remoteParticipants.values
          .map((participant) => _participantData(participant, isLocal: false)),
    );
    return List<QriibKitParticipantData>.unmodifiable(result);
  }

  static QriibKitParticipantData _participantData(
    qriibkit.Participant participant, {
    required bool isLocal,
  }) =>
      QriibKitParticipantData(
        id: participant.identity,
        name: participant.name,
        isLocal: isLocal,
        isScreenSharing: participant.isScreenShareEnabled(),
        isMicrophoneEnabled: participant.isMicrophoneEnabled(),
        isCameraEnabled: participant.isCameraEnabled(),
        isSpeaking: participant.isSpeaking,
        connectionQuality: switch (participant.connectionQuality) {
          qriibkit.ConnectionQuality.lost => MeetingConnectionQuality.lost,
          qriibkit.ConnectionQuality.poor => MeetingConnectionQuality.poor,
          qriibkit.ConnectionQuality.good => MeetingConnectionQuality.good,
          qriibkit.ConnectionQuality.excellent =>
            MeetingConnectionQuality.excellent,
          qriibkit.ConnectionQuality.unknown =>
            MeetingConnectionQuality.unknown,
        },
      );

  @override
  void addListener(VoidCallback listener) => _room.addListener(listener);

  @override
  Future<void> connect(String signalUrl, String connectionToken) =>
      _room.connect(signalUrl, connectionToken);

  @override
  Future<void> disconnect() => _room.disconnect();

  @override
  Future<void> dispose() async {
    try {
      await _room.dispose();
    } finally {
      await _eventRelay?.dispose();
    }
  }

  @override
  void removeListener(VoidCallback listener) => _room.removeListener(listener);

  @override
  Future<void> setCameraEnabled(bool enabled) async {
    final localParticipant = _room.localParticipant;
    if (localParticipant == null) {
      throw StateError('Qriib local participant is unavailable.');
    }
    await localParticipant.setCameraEnabled(enabled);
  }

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async {
    final localParticipant = _room.localParticipant;
    if (localParticipant == null) {
      throw StateError('Qriib local participant is unavailable.');
    }
    await localParticipant.setMicrophoneEnabled(enabled);
  }

  @override
  Future<void> setScreenShareEnabled(bool enabled) async {
    final localParticipant = _room.localParticipant;
    if (localParticipant == null) {
      throw StateError('Qriib local participant is unavailable.');
    }
    final isAndroid = qriibKitPlatformIs(PlatformType.android);
    if (enabled && isAndroid) {
      // Android 14+ ordering: the user must grant the MediaProjection consent
      // first, only then may a `mediaProjection` foreground service start, and
      // only while it runs may the capture begin. The granted consent is kept
      // by the WebRTC layer so the capture below does not prompt again.
      final granted = await rtc.Helper.requestCapturePermission();
      if (!granted) return;
      await Native.startScreenShareForegroundService();
    }
    try {
      await localParticipant.setScreenShareEnabled(enabled);
    } catch (_) {
      if (isAndroid) await Native.stopScreenShareForegroundService();
      rethrow;
    }
    if (!enabled && isAndroid) {
      await Native.stopScreenShareForegroundService();
    }
  }

  @override
  Future<void> switchCamera() async {
    final localParticipant = _room.localParticipant;
    if (localParticipant == null) {
      throw StateError('Qriib local participant is unavailable.');
    }
    final track = localParticipant
        .getTrackPublicationBySource(qriibkit.TrackSource.camera)
        ?.track;
    if (track is! qriibkit.LocalVideoTrack) return;
    final options = track.currentOptions;
    if (options is! qriibkit.CameraCaptureOptions) return;
    await track.setCameraPosition(options.cameraPosition.switched());
  }

  @override
  QriibKitVideoTrackHandle? videoTrackFor(String participantId) {
    final participant = _room.getParticipantByIdentity(participantId);
    if (participant == null) return null;
    // Prefer an active screen share over the camera so it's what viewers
    // (including the presenter) see for this participant.
    final screenShareTrack = participant
        .getTrackPublicationBySource(qriibkit.TrackSource.screenShareVideo)
        ?.track;
    if (screenShareTrack is qriibkit.VideoTrack) {
      return QriibKitVideoTrackHandle(screenShareTrack);
    }
    for (final publication in participant.videoTrackPublications) {
      final track = publication.track;
      if (track is qriibkit.VideoTrack) {
        return QriibKitVideoTrackHandle(track);
      }
    }
    return null;
  }
}
