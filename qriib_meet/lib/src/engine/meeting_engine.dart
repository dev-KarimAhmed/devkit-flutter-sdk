import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../meetings/qriib_audio_device.dart';
import 'final_link_parser.dart';
import '../meetings/qriib_meeting_events.dart';

abstract interface class MeetingEngine {
  Future<MeetingEngineSession> connect(
    EngineJoinCredentials credentials, {
    bool initialCameraEnabled = true,
    bool initialMicrophoneEnabled = true,
    String? localUserName,
  });

  /// Creates a device preview session usable before a room connection
  /// exists, e.g. for a pre-join lobby screen.
  Future<MeetingPreviewSession> createPreview();
}

/// A local camera/microphone preview and device picker, independent of any
/// room connection.
abstract interface class MeetingPreviewSession {
  ValueListenable<MeetingPreviewState> get state;

  Widget previewVideoView();

  Future<void> setCameraEnabled(bool enabled);
  Future<void> setMicrophoneEnabled(bool enabled);

  Future<void> selectAudioInput(QriibAudioDevice device);
  Future<void> selectAudioOutput(QriibAudioDevice device);

  /// Mobile-only speakerphone toggle; prefer [selectAudioOutput] on
  /// desktop/web where specific devices can be targeted.
  Future<void> setSpeakerphoneOn(bool enabled);

  Future<void> dispose();
}

class MeetingPreviewState {
  const MeetingPreviewState({
    this.cameraEnabled = true,
    this.microphoneEnabled = true,
    this.videoInputs = const {},
    this.videoAvailable = true,
    this.selectedVideoInputId,
    this.audioInputs = const [],
    this.audioOutputs = const [],
    this.selectedAudioInputId,
    this.selectedAudioOutputId,
    this.speakerOn = true,
    this.canSelectSpecificDevice = false,
    this.canToggleSpeakerphone = false,
  });

  final Map<String, String> videoInputs;
  final bool videoAvailable;
  final String? selectedVideoInputId;
  final bool cameraEnabled;
  final bool microphoneEnabled;
  final List<QriibAudioDevice> audioInputs;
  final List<QriibAudioDevice> audioOutputs;
  final String? selectedAudioInputId;
  final String? selectedAudioOutputId;
  final bool speakerOn;

  /// True on desktop/web, where a specific input/output device can be
  /// targeted by id.
  final bool canSelectSpecificDevice;

  /// True on mobile, where audio routing is a speaker on/off toggle instead
  /// of a specific device selection.
  final bool canToggleSpeakerphone;
}

abstract interface class MeetingEngineSession {
  ValueListenable<MeetingSessionState> get state;
  Future<void> setCameraEnabled(bool enabled);
  Future<void> setMicrophoneEnabled(bool enabled);

  /// Starts or stops sharing the local screen as a video track.
  Future<void> setScreenShareEnabled(bool enabled);

  /// Switches the local camera between its front and back lenses. Only
  /// meaningful on mobile; see [MeetingSessionState.canSwitchCameraPosition].
  Future<void> switchCamera();

  Future<void> selectAudioInput(QriibAudioDevice device);
  Future<void> selectAudioOutput(QriibAudioDevice device);

  /// Mobile-only speakerphone toggle; prefer [selectAudioOutput] on
  /// desktop/web where specific devices can be targeted.
  Future<void> setSpeakerphoneOn(bool enabled);

  Future<void> leave();
  Widget videoViewFor(MeetingParticipant participant);
}

/// Optional connected identifiers used by the private token-renewal integration.
abstract interface class MeetingPlaybackControl {
  Future<void> setPlaybackEnabled(bool enabled);
}

abstract interface class MeetingMetadataSource {
  List<QriibMeetingEvent> featureSnapshot();
}

abstract interface class MeetingRenewalIdentitySource {
  Future<MeetingRenewalIdentity?> renewalIdentity();
}

class MeetingRenewalIdentity {
  const MeetingRenewalIdentity(
      this.roomId, this.roomSid, this.userId, this.userSid);
  final String roomId, roomSid, userId, userSid;
}

/// Recording status observed from the media room, not an HTTP acknowledgement.
enum MeetingRecordingStatus { unknown, active, inactive }

class MeetingSessionState {
  const MeetingSessionState({
    required this.participants,
    this.isDisconnected = false,
    this.cameraEnabled = true,
    this.microphoneEnabled = true,
    this.screenShareEnabled = false,
    this.recordingStatus = MeetingRecordingStatus.unknown,
    this.audioInputs = const [],
    this.audioOutputs = const [],
    this.selectedAudioInputId,
    this.selectedAudioOutputId,
    this.speakerOn = true,
    this.canSelectSpecificDevice = false,
    this.canToggleSpeakerphone = false,
    this.canSwitchCameraPosition = false,
  });

  final List<MeetingParticipant> participants;
  final bool isDisconnected;
  final bool cameraEnabled;
  final bool microphoneEnabled;
  final bool screenShareEnabled;
  final MeetingRecordingStatus recordingStatus;

  /// True on mobile, where the camera can be flipped between front and back.
  final bool canSwitchCameraPosition;
  final List<QriibAudioDevice> audioInputs;
  final List<QriibAudioDevice> audioOutputs;
  final String? selectedAudioInputId;
  final String? selectedAudioOutputId;
  final bool speakerOn;

  /// True on desktop/web, where a specific input/output device can be
  /// targeted by id.
  final bool canSelectSpecificDevice;

  /// True on mobile, where audio routing is a speaker on/off toggle instead
  /// of a specific device selection.
  final bool canToggleSpeakerphone;
}

class MeetingParticipant {
  const MeetingParticipant({
    required this.id,
    required this.label,
    required this.isLocal,
    this.isScreenSharing = false,
    this.isMicrophoneEnabled = true,
    this.isCameraEnabled = true,
    this.isSpeaking = false,
    this.connectionQuality = MeetingConnectionQuality.unknown,
  });

  final String id;
  final String label;
  final bool isLocal;

  /// Whether this participant currently has an active screen share track.
  final bool isScreenSharing;
  final bool isMicrophoneEnabled;
  final bool isCameraEnabled;

  /// True while the engine detects this participant's voice.
  final bool isSpeaking;
  final MeetingConnectionQuality connectionQuality;
}

enum MeetingConnectionQuality { unknown, lost, poor, good, excellent }
