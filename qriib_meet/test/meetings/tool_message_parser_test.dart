import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:qriib_meet/src/renewal/proto/meet_datamessage.pb.dart';
import 'package:qriib_meet/src/renewal/tool_message_parser.dart';

QriibMeetingEvent? media(String payload) => parseToolMessage(DataChannelMessage(
    type: DataMsgBodyType.EXTERNAL_MEDIA_PLAYER_EVENTS,
    message: payload,
    fromUserId: 'host'));

void main() {
  test('external media accepts reference JSON and double-encoded JSON', () {
    final play =
        media('{"action":"play","seekTo":1.25}') as QriibExternalMediaEvent;
    expect(play.action, QriibExternalMediaAction.play);
    expect(play.position, const Duration(milliseconds: 1250));
    expect(play.fromUserId, 'host');
    final seek = media(jsonEncode('{"action":"seekTo","seekTo":"2.5"}'))
        as QriibExternalMediaEvent;
    expect(seek.action, QriibExternalMediaAction.seekTo);
    expect(seek.position, const Duration(milliseconds: 2500));
    final pause = media('{"action":"pause"}') as QriibExternalMediaEvent;
    expect(pause.action, QriibExternalMediaAction.pause);
    expect(pause.position, isNull);
    expect((media('{"action":"play"}') as QriibExternalMediaEvent).position,
        Duration.zero);
  });

  test('malformed media frames cannot create actionable playback events', () {
    for (final payload in [
      'bad JSON',
      '[]',
      'null',
      '{}',
      '{"action":"unknown"}',
      '{"action":"seekTo"}',
      '{"action":"play","seekTo":-1}',
      '{"action":"seekTo","seekTo":"NaN"}',
      '{"action":"seekTo","seekTo":"Infinity"}',
      '{"action":"seekTo","seekTo":1e100}',
    ]) {
      expect(media(payload), isNull, reason: payload);
    }
  });

  test('host reclaim provides routing IDs without arbitrary payload', () {
    final event = parseToolMessage(DataChannelMessage(
        type: DataMsgBodyType.RECLAIM_HOST,
        fromUserId: 'server',
        toUserId: 'new-host',
        message: 'host changed')) as QriibHostReclaimedEvent;
    expect(event.fromUserId, 'server');
    expect(event.toUserId, 'new-host');
  });

  test('generic messages preserve type, payload and sender', () {
    final event = parseToolMessage(DataChannelMessage(
        type: DataMsgBodyType.POLL_CREATED,
        message: '{"id":"poll-1"}',
        fromUserId: 'host',
        toUserId: 'guest')) as QriibToolMessageEvent;
    expect(event.type, 12);
    expect(event.typeName, 'POLL_CREATED');
    expect(event.message, '{"id":"poll-1"}');
    expect(event.fromUserId, 'host');
    expect(event.toUserId, 'guest');
  });

  test(
      'unknown wire enum is preserved instead of being interpreted as raise hand',
      () {
    final event =
        parseToolMessage(DataChannelMessage.fromBuffer([16, 99, 42, 1, 120]))
            as QriibToolMessageEvent;
    expect(event.type, 99);
    expect(event.typeName, 'UNKNOWN');
    expect(event.message, 'x');
    expect(parseToolMessage(DataChannelMessage()), isNull);
  });

  test('credential-bearing protocol messages are never generic events', () {
    for (final type in [
      DataMsgBodyType.RENEW_TOKEN,
      DataMsgBodyType.AZURE_COGNITIVE_SERVICE_SPEECH_TOKEN
    ]) {
      expect(
          parseToolMessage(DataChannelMessage(type: type, message: 'secret')),
          isNull);
    }
  });
}
