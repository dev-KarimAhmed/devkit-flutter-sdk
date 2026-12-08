// Copyright 2024 LiveKit, Inc.
// Modified by Qriib.
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;

import 'e2ee/options.dart';
import 'events.dart';
import 'managers/event.dart';
import 'options.dart';
import 'proto/qriibkit_models.pb.dart' as qriibkitModels;
import 'proto/qriibkit_rtc.pb.dart' as qriibkitRtc;
import 'types/other.dart';

extension DataPacketKindExt on qriibkitModels.DataPacket_Kind {
  Reliability toSDKType() => {
        qriibkitModels.DataPacket_Kind.RELIABLE: Reliability.reliable,
        qriibkitModels.DataPacket_Kind.LOSSY: Reliability.lossy,
      }[this]!;
}

extension QriibKitEventExt on Iterable<EventsEmitter<QriibKitEvent>> {
  void emit(QriibKitEvent event) => forEach((emitter) => emitter.emit(event));
}

extension ICEServerExt on qriibkitRtc.ICEServer {
  RTCIceServer toSDKType() => RTCIceServer(
        urls: urls,
        username: username.isNotEmpty ? username : null,
        credential: credential.isNotEmpty ? credential : null,
      );
}

extension IterableExt<E> on Iterable<E> {
  E? elementAtOrNull(int index) =>
      (index >= 0 && index < length) ? elementAt(index) : null;
}

extension ObjectExt on Object {
  String get objectId => '${runtimeType}#${hashCode}';
}

extension ProtocolVersionExt on ProtocolVersion {
  String toStringValue() => {
        ProtocolVersion.v2: '2',
        ProtocolVersion.v3: '3',
        ProtocolVersion.v4: '4',
        ProtocolVersion.v5: '5',
        ProtocolVersion.v6: '6',
        ProtocolVersion.v7: '7',
        ProtocolVersion.v8: '8',
        ProtocolVersion.v9: '9',
        ProtocolVersion.v10: '10',
        ProtocolVersion.v11: '11',
        ProtocolVersion.v12: '12',
      }[this]!;
}

extension ReliabilityExt on Reliability {
  qriibkitModels.DataPacket_Kind toPBType() => {
        Reliability.reliable: qriibkitModels.DataPacket_Kind.RELIABLE,
        Reliability.lossy: qriibkitModels.DataPacket_Kind.LOSSY,
      }[this]!;
}

extension RTCDataChannelExt on rtc.RTCDataChannel {
  qriibkitRtc.DataChannelInfo toQriibKitInfoType() =>
      qriibkitRtc.DataChannelInfo(
        id: id,
        label: label,
      );
}

extension RTCIceCandidateExt on rtc.RTCIceCandidate {
  static rtc.RTCIceCandidate fromJson(String jsonString) {
    final map = json.decode(jsonString) as Map<String, dynamic>;
    return rtc.RTCIceCandidate(
      map['candidate'] as String?,
      map['sdpMid'] as String?,
      map['sdpMLineIndex'] as int?,
    );
  }

  String toJson() => json.encode(toMap());
}

extension RTCPeerConnectionStateExt on rtc.RTCPeerConnectionState {
  bool isConnected() =>
      this == rtc.RTCPeerConnectionState.RTCPeerConnectionStateConnected;

  bool isDisconnected() => [
        rtc.RTCPeerConnectionState.RTCPeerConnectionStateClosed,
        rtc.RTCPeerConnectionState.RTCPeerConnectionStateDisconnected,
      ].contains(this);

  bool isFailed() =>
      this == rtc.RTCPeerConnectionState.RTCPeerConnectionStateFailed;
}

extension RTCIceTransportPolicyExt on RTCIceTransportPolicy {
  String toStringValue() => {
        RTCIceTransportPolicy.all: 'all',
        RTCIceTransportPolicy.relay: 'relay',
      }[this]!;
}

// not so neat to directly expose protobuf types so we
// define our own types (and convert methods)
extension RTCSessionDescriptionExt on rtc.RTCSessionDescription {
  qriibkitRtc.SessionDescription toPBType() {
    return qriibkitRtc.SessionDescription(type: type, sdp: sdp);
  }
}

extension SessionDescriptionExt on qriibkitRtc.SessionDescription {
  rtc.RTCSessionDescription toSDKType() {
    return rtc.RTCSessionDescription(sdp, type);
  }
}

extension ConnectionQualityExt on qriibkitModels.ConnectionQuality {
  ConnectionQuality toQriibKitType() =>
      {
        qriibkitModels.ConnectionQuality.LOST: ConnectionQuality.lost,
        qriibkitModels.ConnectionQuality.POOR: ConnectionQuality.poor,
        qriibkitModels.ConnectionQuality.GOOD: ConnectionQuality.good,
        qriibkitModels.ConnectionQuality.EXCELLENT: ConnectionQuality.excellent,
      }[this] ??
      ConnectionQuality.unknown;
}

extension VideoQualityExt on qriibkitModels.VideoQuality {
  VideoQuality toQriibKitType() =>
      {
        qriibkitModels.VideoQuality.HIGH: VideoQuality.HIGH,
        qriibkitModels.VideoQuality.MEDIUM: VideoQuality.MEDIUM,
        qriibkitModels.VideoQuality.LOW: VideoQuality.LOW,
      }[this] ??
      VideoQuality.LOW;

  String toRid() => {
        qriibkitModels.VideoQuality.HIGH: 'f',
        qriibkitModels.VideoQuality.MEDIUM: 'h',
        qriibkitModels.VideoQuality.LOW: 'q',
      }[this]!;
}

extension PBVideoQualityExt on VideoQuality {
  qriibkitModels.VideoQuality toPBType() => {
        VideoQuality.HIGH: qriibkitModels.VideoQuality.HIGH,
        VideoQuality.MEDIUM: qriibkitModels.VideoQuality.MEDIUM,
        VideoQuality.LOW: qriibkitModels.VideoQuality.LOW,
      }[this]!;
}

extension TrackTypeExt on qriibkitModels.TrackType {
  TrackType toQriibKitType() =>
      {
        qriibkitModels.TrackType.AUDIO: TrackType.AUDIO,
        qriibkitModels.TrackType.VIDEO: TrackType.VIDEO,
        qriibkitModels.TrackType.DATA: TrackType.DATA,
      }[this] ??
      TrackType.AUDIO;
}

extension PBTrackTypeExt on TrackType {
  qriibkitModels.TrackType toPBType() => {
        TrackType.AUDIO: qriibkitModels.TrackType.AUDIO,
        TrackType.VIDEO: qriibkitModels.TrackType.VIDEO,
        TrackType.DATA: qriibkitModels.TrackType.DATA,
      }[this]!;
}

extension PBTrackSourceExt on qriibkitModels.TrackSource {
  TrackSource toQriibKitType() =>
      <qriibkitModels.TrackSource, TrackSource>{
        qriibkitModels.TrackSource.CAMERA: TrackSource.camera,
        qriibkitModels.TrackSource.MICROPHONE: TrackSource.microphone,
        qriibkitModels.TrackSource.SCREEN_SHARE: TrackSource.screenShareVideo,
        qriibkitModels.TrackSource.SCREEN_SHARE_AUDIO:
            TrackSource.screenShareAudio,
      }[this] ??
      TrackSource.unknown;
}

extension QriibKitTrackSourceExt on TrackSource {
  qriibkitModels.TrackSource toPBType() =>
      <TrackSource, qriibkitModels.TrackSource>{
        TrackSource.camera: qriibkitModels.TrackSource.CAMERA,
        TrackSource.microphone: qriibkitModels.TrackSource.MICROPHONE,
        TrackSource.screenShareVideo: qriibkitModels.TrackSource.SCREEN_SHARE,
        TrackSource.screenShareAudio:
            qriibkitModels.TrackSource.SCREEN_SHARE_AUDIO,
      }[this] ??
      qriibkitModels.TrackSource.UNKNOWN;
}

extension PBStreamStateExt on qriibkitRtc.StreamState {
  StreamState toQriibKitType() =>
      <qriibkitRtc.StreamState, StreamState>{
        qriibkitRtc.StreamState.ACTIVE: StreamState.active,
      }[this] ??
      StreamState.paused;
}

extension ParticipantTrackPermissionExt on ParticipantTrackPermission {
  qriibkitRtc.TrackPermission toPBType() => qriibkitRtc.TrackPermission(
        participantIdentity: participantIdentity,
        allTracks: allTracksAllowed,
        trackSids: allowedTrackSids,
      );
}

extension WidgetsBindingCompatible on WidgetsBinding {
  // always return optional type for compatibility with flutter v2 and v3
  static WidgetsBinding? get instance => WidgetsBinding.instance;
}

extension EncryptionTypeExt on qriibkitModels.Encryption_Type {
  EncryptionType toQriibKitType() => {
        qriibkitModels.Encryption_Type.NONE: EncryptionType.kNone,
        qriibkitModels.Encryption_Type.GCM: EncryptionType.kGcm,
        qriibkitModels.Encryption_Type.CUSTOM: EncryptionType.kCustom,
      }[this]!;
}

extension DisconnectReasonExt on qriibkitModels.DisconnectReason {
  DisconnectReason toSDKType() => {
        qriibkitModels.DisconnectReason.UNKNOWN_REASON:
            DisconnectReason.unknown,
        qriibkitModels.DisconnectReason.CLIENT_INITIATED:
            DisconnectReason.clientInitiated,
        qriibkitModels.DisconnectReason.DUPLICATE_IDENTITY:
            DisconnectReason.duplicateIdentity,
        qriibkitModels.DisconnectReason.SERVER_SHUTDOWN:
            DisconnectReason.serverShutdown,
        qriibkitModels.DisconnectReason.PARTICIPANT_REMOVED:
            DisconnectReason.participantRemoved,
        qriibkitModels.DisconnectReason.ROOM_DELETED:
            DisconnectReason.roomDeleted,
        qriibkitModels.DisconnectReason.STATE_MISMATCH:
            DisconnectReason.stateMismatch,
        qriibkitModels.DisconnectReason.JOIN_FAILURE:
            DisconnectReason.joinFailure,
      }[this]!;
}

extension ParticipantTypeExt on qriibkitModels.ParticipantInfo_Kind {
  ParticipantKind toQriibKitType() => {
        qriibkitModels.ParticipantInfo_Kind.STANDARD: ParticipantKind.STANDARD,
        qriibkitModels.ParticipantInfo_Kind.INGRESS: ParticipantKind.INGRESS,
        qriibkitModels.ParticipantInfo_Kind.EGRESS: ParticipantKind.EGRESS,
        qriibkitModels.ParticipantInfo_Kind.SIP: ParticipantKind.SIP,
        qriibkitModels.ParticipantInfo_Kind.AGENT: ParticipantKind.AGENT,
      }[this]!;
}

extension DegradationPreferenceExt on DegradationPreference {
  rtc.RTCDegradationPreference toRTCType() => {
        DegradationPreference.disabled: rtc.RTCDegradationPreference.DISABLED,
        DegradationPreference.maintainFramerate:
            rtc.RTCDegradationPreference.MAINTAIN_FRAMERATE,
        DegradationPreference.maintainResolution:
            rtc.RTCDegradationPreference.MAINTAIN_RESOLUTION,
        DegradationPreference.balanced: rtc.RTCDegradationPreference.BALANCED,
      }[this]!;
}

extension RoomOptionsEx on RoomOptions {
  qriibkitModels.Encryption_Type get qriibKitEncryptionType {
    // ignore: deprecated_member_use_from_same_package
    final e2ee = encryption ?? e2eeOptions;
    return (e2ee != null)
        ? {
            EncryptionType.kNone: qriibkitModels.Encryption_Type.NONE,
            EncryptionType.kGcm: qriibkitModels.Encryption_Type.GCM,
            EncryptionType.kCustom: qriibkitModels.Encryption_Type.CUSTOM,
          }[e2ee.encryptionType]!
        : qriibkitModels.Encryption_Type.NONE;
  }
}
