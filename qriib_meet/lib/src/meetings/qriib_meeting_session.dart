import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../engine/meeting_engine.dart';
import '../recordings/qriib_recordings.dart';
import 'qriib_audio_device.dart';
import 'qriib_meeting_configuration.dart';
import 'qriib_meet_exception.dart';
import 'tool_token_renewal.dart';
import 'qriib_meeting_events.dart';
import 'qriib_meeting_services.dart';
import 'qriib_meeting_features.dart';
import 'qriib_native_session.dart';
import '../chat/qriib_chat.dart';
import '../services/qriib_polls.dart';
import '../services/qriib_service_connection.dart';

/// Adapts an internal session for the Qriib meeting presentation.
QriibMeetingSession createQriibMeetingSession(
  MeetingEngineSession session, {
  QriibMeetingFeatures features = const QriibMeetingFeatures(),
  QriibRecordings? recordings,
  bool? canShareScreen,
  String? roomId,
  String? toolToken,
  MeetingEventHub? events,
  QriibChatClient? chat,
  QriibPollsClient? polls,
  Uri? renewalEndpoint,
  String? renewalFullToken,
  String? renewalRoomId,
  String? renewalRoomSid,
  String? renewalUserId,
  String? renewalUserSid,
  Future<ToolRenewalSocket> Function(Uri)? renewalConnect,
  Duration renewalInterval = const Duration(minutes: 1),
  Duration recordingConfirmationTimeout = const Duration(seconds: 10),
  void Function(QriibRecordingStatus)? onRecordingStatusChanged,
  void Function(bool enabled)? onRecordingConfirmationTimeout,
  void Function(bool enabled)? onRecordingCommandRequested,
  void Function(bool enabled)? onRecordingCommandAccepted,
  void Function(bool enabled)? onRecordingCommandFailed,
}) =>
    _QriibMeetingSession(
      session,
      featureConfiguration: features,
      canShareScreen: canShareScreen ??
          (!kIsWeb && defaultTargetPlatform == TargetPlatform.android),
      events: events,
      chat: chat,
      polls: polls,
      toolToken: toolToken,
      renewalEndpoint: renewalEndpoint,
      renewalFullToken: renewalFullToken,
      renewalRoomId: renewalRoomId,
      renewalRoomSid: renewalRoomSid,
      renewalUserId: renewalUserId,
      renewalUserSid: renewalUserSid,
      renewalConnect: renewalConnect,
      renewalInterval: renewalInterval,
      recordingConfirmationTimeout: recordingConfirmationTimeout,
      onRecordingStatusChanged: onRecordingStatusChanged,
      onRecordingConfirmationTimeout: onRecordingConfirmationTimeout,
      onRecordingCommandRequested: onRecordingCommandRequested,
      onRecordingCommandAccepted: onRecordingCommandAccepted,
      onRecordingCommandFailed: onRecordingCommandFailed,
      recording: recordings != null && roomId != null && toolToken != null
          ? _RecordingAccess(recordings, roomId, toolToken)
          : null,
    );

bool meetingSessionHasLeft(QriibMeetingSession session) =>
    session is _QriibMeetingSession && session._left;

class _QriibMeetingSession
    implements
        QriibMeetingSession,
        QriibMeetingServices,
        QriibMeetingHandControls,
        QriibMeetingFeatureServices {
  _QriibMeetingSession(
    this._session, {
    required QriibMeetingFeatures featureConfiguration,
    required this.canShareScreen,
    required MeetingEventHub? events,
    required this.chat,
    required this.polls,
    required String? toolToken,
    required _RecordingAccess? recording,
    required Uri? renewalEndpoint,
    required String? renewalFullToken,
    required String? renewalRoomId,
    required String? renewalRoomSid,
    required String? renewalUserId,
    required String? renewalUserSid,
    required Future<ToolRenewalSocket> Function(Uri)? renewalConnect,
    required Duration renewalInterval,
    required Duration recordingConfirmationTimeout,
    required void Function(QriibRecordingStatus)? onRecordingStatusChanged,
    required void Function(bool)? onRecordingConfirmationTimeout,
    required void Function(bool)? onRecordingCommandRequested,
    required void Function(bool)? onRecordingCommandAccepted,
    required void Function(bool)? onRecordingCommandFailed,
  })  : _events = events ?? MeetingEventHub(),
        _recording = recording,
        _recordingConfirmationTimeout = recordingConfirmationTimeout,
        _onRecordingStatusChanged = onRecordingStatusChanged,
        _onRecordingConfirmationTimeout = onRecordingConfirmationTimeout,
        _onRecordingCommandRequested = onRecordingCommandRequested,
        _onRecordingCommandAccepted = onRecordingCommandAccepted,
        _onRecordingCommandFailed = onRecordingCommandFailed,
        _state = ValueNotifier(const QriibMeetingState(participants: [])) {
    if (renewalEndpoint != null) {
      if (toolToken == null ||
          renewalFullToken == null ||
          renewalRoomId == null ||
          renewalRoomSid == null ||
          renewalUserId == null ||
          renewalUserSid == null) {
        throw ArgumentError('Missing renewal credentials or identifiers');
      }
      _renewal = ToolTokenRenewal(
        endpoint: renewalEndpoint,
        fullToken: renewalFullToken,
        toolToken: toolToken,
        roomId: renewalRoomId,
        roomSid: renewalRoomSid,
        userId: renewalUserId,
        userSid: renewalUserSid,
        connect: renewalConnect,
        interval: renewalInterval,
        onEvent: (event) {
          if (!_left) {
            if (event.channel == QriibEventChannel.renewal &&
                const ['connected', 'connecting', 'reconnecting']
                    .contains(event.name)) {
              _handState.value = QriibHandState(
                  available: event.name == 'connected',
                  raised: _handState.value.raised);
            }
            if (event is QriibToolMessageEvent &&
                (event.type == QriibToolMessageType.otherUserLowerHand
                    ? event.message == renewalUserId ||
                        event.toUserId == renewalUserId
                    : event.fromUserId == renewalUserId) &&
                const [
                  QriibToolMessageType.raiseHand,
                  QriibToolMessageType.lowerHand,
                  QriibToolMessageType.otherUserLowerHand
                ].contains(event.type)) {
              _handState.value = QriibHandState(
                  available: _handState.value.available,
                  raised: event.type == QriibToolMessageType.raiseHand);
            }
          }
          _events.add(event);
        },
        onCredentials: (_, toolToken) {
          if (!_left && recording != null) recording.toolToken = toolToken;
        },
      );
    }
    features = QriibMeetingFeatureController(
      configuration: featureConfiguration,
      localUserId: renewalUserId ??
          _session.state.value.participants
              .where((p) => p.isLocal)
              .firstOrNull
              ?.id ??
          '',
      roomId: renewalRoomId ?? '',
      roomSid: renewalRoomSid ?? '',
      events: _events.stream,
      sendCommand: (frame, fields) {
        if (_renewal == null) {
          throw const QriibServiceException('Tool is not available.');
        }
        _renewal!.sendCommand(frame, fields);
      },
      sendMessage: (type, message) => sendToolMessage(type, message),
      toolToken: () => _renewal?.currentToolToken ?? toolToken,
    );
    if (_session is MeetingMetadataSource) {
      features.seed((_session as MeetingMetadataSource).featureSnapshot());
    }
    systemSession = QriibSystemSessionCoordinator(
        microphoneEnabled: _session.state.value.microphoneEnabled,
        cameraEnabled: _session.state.value.cameraEnabled,
        microphone: _session.setMicrophoneEnabled,
        camera: _session.setCameraEnabled,
        playback: (enabled) async {
          if (_session is MeetingPlaybackControl) {
            await (_session as MeetingPlaybackControl)
                .setPlaybackEnabled(enabled);
          }
        },
        stopShare: () async {
          if (_session.state.value.screenShareEnabled) {
            await _session.setScreenShareEnabled(false);
          }
        },
        leave: leave,
        allowed: (service) => !features.locked(service),
        observedMicrophone: () => _session.state.value.microphoneEnabled,
        observedCamera: () => _session.state.value.cameraEnabled,
        onChanged: featureConfiguration.onSystemSessionChanged);
    _native = QriibNativeSession(
        onHold: () => systemSession.setHeld(true),
        onResumeRequired: () => systemSession.requireRecovery(true));
    if (featureConfiguration.enabled) {
      unawaited(_native.start(
          interruptions: featureConfiguration.systemInterruptions,
          pip: featureConfiguration.pictureInPicture));
    }
    chat?.isLocked = features.locked;
    features.addListener(_enforcePermissions);
    _enforcePermissions();
    _session.state.addListener(_publishState);
    _publishState();
    _renewal?.start();
    try {
      featureConfiguration.onSystemSessionReady?.call(systemSession.controls);
    } catch (_) {}
  }

  @override
  late final QriibMeetingFeatureController features;
  @override
  late final QriibSystemSessionCoordinator systemSession;
  late final QriibNativeSession _native;
  bool _enforcing = false, _permissionsDirty = false, _waitingPlayback = false;
  void _enforcePermissions() {
    if (_left || !features.configuration.enabled) return;
    _permissionsDirty = true;
    if (_enforcing) return;
    _state.value = _mapState(_session.state.value);
    _enforcing = true;
    unawaited(() async {
      try {
        while (_permissionsDirty && !_left) {
          _permissionsDirty = false;
          final state = _session.state.value;
          if (features.locked('mic') && state.microphoneEnabled) {
            await _session.setMicrophoneEnabled(false);
          }
          if (features.locked('webcam') && state.cameraEnabled) {
            await _session.setCameraEnabled(false);
          }
          if (features.locked('screenShare') && state.screenShareEnabled) {
            await _session.setScreenShareEnabled(false);
          }
          if (_waitingPlayback != features.waiting &&
              _session is MeetingPlaybackControl) {
            _waitingPlayback = features.waiting;
            await (_session as MeetingPlaybackControl)
                .setPlaybackEnabled(!features.waiting && !systemSession.held);
          }
        }
      } catch (_) {
        _events.add(QriibMeetingEvent(
            QriibEventChannel.media, 'permissionEnforcementFailed'));
      } finally {
        _enforcing = false;
      }
    }());
  }

  void _allow(String service, bool enabled) {
    if (enabled && features.configuration.enabled && features.locked(service)) {
      throw const QriibServiceException(
          'This control is locked by the meeting.');
    }
  }

  final MeetingEngineSession _session;
  final bool canShareScreen;
  final _handState = ValueNotifier(const QriibHandState());
  @override
  ValueListenable<QriibHandState> get handState => _handState;
  @override
  Future<void> setHandRaised(bool raised) async {
    _allow('raiseHand', raised);
    if (_left || !_handState.value.available) {
      throw const QriibServiceException('Hand controls are not available.');
    }
    _renewal!.sendMessage(
        raised
            ? QriibToolMessageType.raiseHand
            : QriibToolMessageType.lowerHand,
        jsonEncode({
          'action': raised ? 'raise_hand' : 'lower_hand',
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'userId': _renewal!.userId
        }));
    _handState.value = QriibHandState(available: true, raised: raised);
  }

  final MeetingEventHub _events;
  @override
  final QriibChatClient? chat;
  @override
  final QriibPollsClient? polls;
  @override
  Stream<QriibMeetingEvent> get events => _events.stream;
  @override
  void renewToken() {
    final renewal = _renewal;
    if (_left || renewal == null) {
      throw const QriibServiceException('Tool renewal is not available.');
    }
    renewal.renewNow();
  }

  @override
  void sendToolMessage(QriibToolMessageType type, String message,
      {List<String> sendTo = const []}) {
    final renewal = _renewal;
    if (_left || renewal == null) {
      throw const QriibServiceException('Tool connection is not available.');
    }
    renewal.sendMessage(type, message, sendTo: sendTo);
  }

  final ValueNotifier<QriibMeetingState> _state;
  final _RecordingAccess? _recording;
  ToolTokenRenewal? _renewal;
  bool _left = false;
  Future<void>? _leaveFuture;
  bool _isRecording = false;
  bool _recordingActionInProgress = false;
  final Duration _recordingConfirmationTimeout;
  final void Function(QriibRecordingStatus)? _onRecordingStatusChanged;
  final void Function(bool)? _onRecordingConfirmationTimeout;
  final void Function(bool)? _onRecordingCommandRequested;
  final void Function(bool)? _onRecordingCommandAccepted;
  final void Function(bool)? _onRecordingCommandFailed;
  Timer? _confirmationTimer;
  bool? _pendingTarget;
  bool _outcomeUnconfirmed = false;
  bool? _unconfirmedTarget;
  QriibRecordingStatus _lastStatus = QriibRecordingStatus.unknown;
  int _statusRevision = 0;

  @override
  ValueListenable<QriibMeetingState> get state => _state;

  @override
  Future<void> setCameraEnabled(bool enabled) {
    _allow('webcam', enabled);
    return systemSession.setCamera(enabled);
  }

  @override
  Future<void> setMicrophoneEnabled(bool enabled) {
    _allow('mic', enabled);
    return systemSession.setMuted(!enabled);
  }

  @override
  Future<void> setScreenShareEnabled(bool enabled) {
    if (enabled && !canShareScreen) {
      throw const QriibServiceException(
          'Screen sharing is unavailable on this device.');
    }
    _allow('screenShare', enabled);
    if (enabled && systemSession.held) {
      throw const QriibServiceException('Meeting is held.');
    }
    return _session.setScreenShareEnabled(enabled);
  }

  @override
  Future<void> setRecordingEnabled(bool enabled) async {
    _allow('recording', enabled);
    final recording = _recording;
    if (recording == null) {
      throw const QriibSessionException(
        'Recording is not available for this meeting.',
      );
    }
    if (_left || _recordingActionInProgress || _pendingTarget != null) return;
    final observed = _session.state.value.recordingStatus;
    if (!_outcomeUnconfirmed &&
        ((enabled && observed == MeetingRecordingStatus.active) ||
            (!enabled && observed == MeetingRecordingStatus.inactive))) {
      return;
    }
    final startingRevision = _statusRevision;
    _outcomeUnconfirmed = false;
    _unconfirmedTarget = null;
    _recordingActionInProgress = true;
    _publishState();
    _notifyCommand(_onRecordingCommandRequested, enabled);
    if (_left) {
      await _leaveFuture;
      return;
    }
    final toolToken = recording.toolToken;
    try {
      if (enabled) {
        await recording.client.start(
          roomId: recording.roomId,
          toolToken: toolToken,
        );
      } else {
        await recording.client.stop(
          roomId: recording.roomId,
          toolToken: toolToken,
        );
      }
      if (_left) return;
      _isRecording = enabled;
      _notifyCommand(_onRecordingCommandAccepted, enabled);
      if (_left) return;
      final current = _session.state.value.recordingStatus;
      if (_statusRevision == startingRevision || !_matches(current, enabled)) {
        _pendingTarget = enabled;
        _confirmationTimer = Timer(_recordingConfirmationTimeout, () {
          if (_left || _pendingTarget != enabled) return;
          _pendingTarget = null;
          _outcomeUnconfirmed = true;
          _unconfirmedTarget = enabled;
          _publishState();
          if (!_left) {
            try {
              _onRecordingConfirmationTimeout?.call(enabled);
            } catch (_) {
              // Application callbacks must not disrupt the session lifecycle.
            }
          }
        });
      }
    } catch (_) {
      if (!_left) {
        final confirmed = _statusRevision != startingRevision &&
            _matches(_session.state.value.recordingStatus, enabled);
        _outcomeUnconfirmed = !confirmed;
        _unconfirmedTarget = confirmed ? null : enabled;
        _notifyCommand(_onRecordingCommandFailed, enabled);
      }
      rethrow;
    } finally {
      _recordingActionInProgress = false;
      _publishState();
    }
  }

  @override
  Future<void> switchCamera() => _session.switchCamera();

  @override
  Future<void> selectAudioInput(QriibAudioDevice device) =>
      _session.selectAudioInput(device);

  @override
  Future<void> selectAudioOutput(QriibAudioDevice device) =>
      _session.selectAudioOutput(device);

  @override
  Future<void> setSpeakerphoneOn(bool enabled) =>
      _session.setSpeakerphoneOn(enabled);

  @override
  Future<void> leave() => _leaveFuture ??= _performLeave();

  Future<void> _performLeave() async {
    _left = true;
    _confirmationTimer?.cancel();
    final nativeCleanup = _native.dispose();
    await systemSession.shutdown();
    systemSession.dispose();
    features.removeListener(_enforcePermissions);
    features.dispose();
    _session.state.removeListener(_publishState);
    await _renewal?.dispose();
    chat?.dispose();
    polls?.dispose();
    try {
      await _session.leave();
      await nativeCleanup;
    } finally {
      _events.close();
      _handState.dispose();
      _state.dispose();
    }
  }

  @override
  Widget videoViewFor(QriibMeetingParticipant participant) {
    final engineParticipant = _session.state.value.participants
        .where((candidate) => candidate.id == participant.id)
        .firstOrNull;
    if (engineParticipant == null) {
      return const ColoredBox(color: Color(0xFF000000));
    }
    return _session.videoViewFor(engineParticipant);
  }

  void _notifyCommand(void Function(bool)? callback, bool enabled) {
    if (_left) return;
    try {
      callback?.call(enabled);
    } catch (_) {
      // Application callbacks must not disrupt the session lifecycle.
    }
  }

  bool _matches(MeetingRecordingStatus status, bool target) =>
      status ==
      (target
          ? MeetingRecordingStatus.active
          : MeetingRecordingStatus.inactive);

  void _publishState() {
    if (_left) return;
    systemSession.publishObservedState();
    final status = _session.state.value.recordingStatus;
    if (_pendingTarget != null &&
        QriibRecordingStatus.values[status.index] != _lastStatus &&
        _matches(status, _pendingTarget!)) {
      _confirmationTimer?.cancel();
      _pendingTarget = null;
      _outcomeUnconfirmed = false;
    }
    if (_unconfirmedTarget != null &&
        QriibRecordingStatus.values[status.index] != _lastStatus &&
        _matches(status, _unconfirmedTarget!)) {
      _outcomeUnconfirmed = false;
      _unconfirmedTarget = null;
    }
    final publicStatus = QriibRecordingStatus.values[status.index];
    final changed = publicStatus != _lastStatus;
    if (changed) _statusRevision++;
    _lastStatus = publicStatus;
    _state.value = _mapState(_session.state.value);
    if (changed && !_left) {
      try {
        _onRecordingStatusChanged?.call(publicStatus);
      } catch (_) {
        // Application callbacks must not disrupt the session lifecycle.
      }
    }
  }

  QriibMeetingState _mapState(MeetingSessionState state) => QriibMeetingState(
        isDisconnected: state.isDisconnected,
        participants: state.participants
            .where((p) =>
                p.isLocal ||
                (!features.locked('viewOtherParticipants') &&
                    !features.participants
                        .any((m) => m.id == p.id && (m.hidden || m.waiting))))
            .map(
              (participant) => QriibMeetingParticipant(
                id: participant.id,
                label: participant.label,
                isLocal: participant.isLocal,
                isScreenSharing: participant.isScreenSharing,
                isMicrophoneEnabled: participant.isMicrophoneEnabled,
                isCameraEnabled: participant.isCameraEnabled,
                isSpeaking: participant.isSpeaking,
                connectionQuality: switch (participant.connectionQuality) {
                  MeetingConnectionQuality.lost => QriibConnectionQuality.lost,
                  MeetingConnectionQuality.poor => QriibConnectionQuality.poor,
                  MeetingConnectionQuality.good => QriibConnectionQuality.good,
                  MeetingConnectionQuality.excellent =>
                    QriibConnectionQuality.excellent,
                  MeetingConnectionQuality.unknown =>
                    QriibConnectionQuality.unknown,
                },
              ),
            )
            .toList(growable: false),
        cameraEnabled: state.cameraEnabled,
        microphoneEnabled: state.microphoneEnabled,
        screenShareEnabled: state.screenShareEnabled,
        canShareScreen: canShareScreen,
        isRecording: _isRecording,
        recordingStatus:
            QriibRecordingStatus.values[state.recordingStatus.index],
        recordingAwaitingConfirmation: _pendingTarget != null,
        recordingOutcomeUnconfirmed: _outcomeUnconfirmed,
        canControlRecording: _recording != null,
        recordingActionInProgress: _recordingActionInProgress,
        canSwitchCameraPosition: state.canSwitchCameraPosition,
        audioInputs: state.audioInputs,
        audioOutputs: state.audioOutputs,
        selectedAudioInputId: state.selectedAudioInputId,
        selectedAudioOutputId: state.selectedAudioOutputId,
        speakerOn: state.speakerOn,
        canSelectSpecificDevice: state.canSelectSpecificDevice,
        canToggleSpeakerphone: state.canToggleSpeakerphone,
      );
}

class _RecordingAccess {
  _RecordingAccess(this.client, this.roomId, this.toolToken);

  final QriibRecordings client;
  final String roomId;
  String toolToken;
}
