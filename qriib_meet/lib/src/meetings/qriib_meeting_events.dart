import 'dart:async';

/// Origin of an event. Names match the media SDK and service wire protocols.
enum QriibEventChannel { media, tool, chat, polls, renewal }

/// An immutable event snapshot without engine objects. Transport credentials
/// are omitted; application message/metadata payloads may still be sensitive.
/// See doc/events-chat-renewal.md for names and payloads.
class QriibMeetingEvent {
  QriibMeetingEvent(this.channel, this.name,
      [Map<String, Object?> data = const {}])
      : data = freezeEventData(data) as Map<String, Object?>;

  final QriibEventChannel channel;
  final String name;
  final Map<String, Object?> data;

  @override
  String toString() => 'QriibMeetingEvent(${channel.name}, $name)';
}

Object? freezeEventData(Object? value) {
  if (value is Map) {
    return Map<String, Object?>.unmodifiable(value
        .map((key, value) => MapEntry(key.toString(), freezeEventData(value))));
  }
  if (value is Iterable) {
    return List<Object?>.unmodifiable(value.map(freezeEventData));
  }
  return value;
}

/// Values of meet_datamessage.proto. Numeric values are part of the protocol.
enum QriibToolMessageType {
  raiseHand(0),
  lowerHand(1),
  otherUserLowerHand(2),
  fileUpload(3),
  info(4),
  alert(5),
  sendChatMessages(6),
  renewToken(7),
  updateLockSettings(8),
  userVisibilityChange(10),
  externalMediaPlayer(11),
  pollCreated(12),
  newPollResponse(13),
  pollClosed(14),
  joinBreakoutRoom(15),
  speechSubtitleText(16),
  speechToken(17),
  updateRoomMetadata(18),
  chat(19),
  sceneUpdate(20),
  pointerUpdate(21),
  pageChange(24),
  analyticsData(26),
  reclaimHost(27);

  const QriibToolMessageType(this.wireValue);
  final int wireValue;
  static final _byCode = {for (final type in values) type.wireValue: type};
  static QriibToolMessageType? fromWire(int value) => _byCode[value];
}

/// Includes unknown numeric types for forward compatibility. Credential event
/// bodies (renewToken/speechToken) are deliberately omitted from public events.
class QriibToolMessageEvent extends QriibMeetingEvent {
  QriibToolMessageEvent(
      {required this.typeCode,
      this.id = '',
      this.fromUserId = '',
      this.toUserId = '',
      String? message})
      : message = typeCode == 7 || typeCode == 17 ? null : message,
        super(QriibEventChannel.tool,
            QriibToolMessageType.fromWire(typeCode)?.name ?? 'unknown', {
          'typeCode': typeCode,
          'id': id,
          'fromUserId': fromUserId,
          'toUserId': toUserId,
          if (typeCode != 7 && typeCode != 17) 'message': message,
        });

  final int typeCode;
  final String id, fromUserId, toUserId;
  final String? message;
  QriibToolMessageType? get type => QriibToolMessageType.fromWire(typeCode);
}

/// Internal owner shared by join and its session. Callbacks run even before
/// the session is ready; streams deliver subsequent events to subscribers.
class MeetingEventHub {
  MeetingEventHub([this.onEvent]);
  final void Function(QriibMeetingEvent)? onEvent;
  final _controller = StreamController<QriibMeetingEvent>.broadcast();
  bool _closed = false;
  Stream<QriibMeetingEvent> get stream => _controller.stream;
  void add(QriibMeetingEvent event) {
    if (_closed) return;
    _controller.add(event);
    try {
      onEvent?.call(event);
    } catch (_) {
      // Application callbacks cannot interrupt transport or cleanup.
    }
  }

  void close() {
    if (_closed) return;
    _closed = true;
    unawaited(_controller.close());
  }
}
