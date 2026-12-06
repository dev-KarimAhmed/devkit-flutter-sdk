import 'dart:convert';

import '../meetings/qriib_meeting_events.dart';
import 'proto/meet_datamessage.pb.dart';

/// Maps tool frames without exposing generated protocol types or credentials.
QriibMeetingEvent? parseToolMessage(DataChannelMessage message) {
  final unknownTypes = message.unknownFields.getField(2)?.varints;
  final type = unknownTypes != null && unknownTypes.isNotEmpty
      ? unknownTypes.last.toInt()
      : message.type.value;
  final from = message.hasFromUserId() ? message.fromUserId : null;
  final to = message.hasToUserId() ? message.toUserId : null;
  // Token renewal is handled privately by ToolTokenRenewal. Speech service
  // credentials are not part of the application's general event feed either.
  if (type == DataMsgBodyType.RENEW_TOKEN.value ||
      type == DataMsgBodyType.AZURE_COGNITIVE_SERVICE_SPEECH_TOKEN.value) {
    return null;
  }
  if (type == DataMsgBodyType.RECLAIM_HOST.value) {
    return QriibHostReclaimedEvent(fromUserId: from, toUserId: to);
  }
  if (type == DataMsgBodyType.EXTERNAL_MEDIA_PLAYER_EVENTS.value) {
    try {
      Object? payload = jsonDecode(message.message);
      // The reference tool also accepts a JSON-encoded JSON string.
      if (payload is String) payload = jsonDecode(payload);
      if (payload is! Map<String, dynamic>) return null;
      final action = switch (payload['action']) {
        'play' => QriibExternalMediaAction.play,
        'pause' => QriibExternalMediaAction.pause,
        'seekTo' => QriibExternalMediaAction.seekTo,
        _ => null,
      };
      if (action == null) return null;
      Duration? position;
      if (action != QriibExternalMediaAction.pause) {
        final raw = payload['seekTo'];
        final seconds = raw is num ? raw.toDouble() : double.tryParse('$raw');
        // Play without a position starts at zero, matching the reference.
        if (raw == null && action == QriibExternalMediaAction.play) {
          position = Duration.zero;
        } else if (seconds == null ||
            !seconds.isFinite ||
            seconds < 0 ||
            seconds > 9007199254) {
          return null;
        } else {
          position = Duration(microseconds: (seconds * 1000000).round());
        }
      }
      return QriibExternalMediaEvent(
          action: action, position: position, fromUserId: from);
    } catch (_) {
      return null;
    }
  }
  // An empty/default protobuf object is not an application message. A zero
  // enum (RAISE_HAND) may legitimately be omitted by proto3 serializers.
  if (!message.hasType() &&
      (unknownTypes?.isEmpty ?? true) &&
      !message.hasMessage() &&
      !message.hasFromUserId()) {
    return null;
  }
  return QriibToolMessageEvent(
    type: type,
    typeName: DataMsgBodyType.valueOf(type)?.name ?? 'UNKNOWN',
    message: message.message,
    fromUserId: from,
    toUserId: to,
  );
}
