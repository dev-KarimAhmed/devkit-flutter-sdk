import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:qriib_meet/src/renewal/proto/meet_common_api.pb.dart';
import 'package:qriib_meet/src/renewal/proto/meet_datamessage.pb.dart';
import 'package:qriib_meet/src/renewal/tool_token_renewal.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

String jwt(String token) => 'e30.${base64Url.encode(utf8.encode(jsonEncode({
          'tool_token': token
        }))).replaceAll('=', '')}.c2ln';

class FakeSink implements WebSocketSink {
  final sent = <dynamic>[];
  final firstSent = Completer<void>();
  bool closed = false;
  @override
  void add(dynamic event) {
    sent.add(event);
    if (!firstSent.isCompleted) firstSent.complete();
  }

  @override
  Future close([int? closeCode, String? closeReason]) async {
    closed = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeChannel implements WebSocketChannel {
  final input = StreamController<dynamic>();
  final output = FakeSink();
  Future<void>? readyFuture;
  @override
  Stream<dynamic> get stream => input.stream;
  @override
  WebSocketSink get sink => output;
  @override
  Future<void> get ready => readyFuture ?? Future<void>.value();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('socket delivers every renewal and tool events and stops on disposal',
      () async {
    final channel = FakeChannel();
    final events = <QriibMeetingEvent>[];
    final tokens = ToolTokenHolder(jwt('old'), 'old');
    final renewal = ToolTokenRenewal(
      endpoint: Uri.parse('wss://test/socket'),
      tokens: tokens,
      roomId: 'room',
      roomSid: 'rsid',
      userId: 'user',
      userSid: 'usid',
      onEvent: events.add,
      connect: (_) => channel,
    );
    renewal.start();
    await Future<void>.delayed(Duration.zero);
    for (final token in ['first', 'second']) {
      channel.input.add(DataChannelMessage(
              type: DataMsgBodyType.RENEW_TOKEN, message: jwt(token))
          .writeToBuffer());
    }
    channel.input.add(DataChannelMessage(
            type: DataMsgBodyType.RENEW_TOKEN, message: 'invalid')
        .writeToBuffer());
    channel.input.add(DataChannelMessage(
            type: DataMsgBodyType.EXTERNAL_MEDIA_PLAYER_EVENTS,
            message: '{"action":"pause"}')
        .writeToBuffer());
    channel.input.add(
        DataChannelMessage(type: DataMsgBodyType.RECLAIM_HOST, toUserId: 'user')
            .writeToBuffer());
    channel.input.add(
        DataChannelMessage(type: DataMsgBodyType.CHAT, message: 'hello')
            .writeToBuffer());
    channel.input.add([255]);
    await Future<void>.delayed(Duration.zero);
    expect(tokens.toolToken, 'second');
    expect(events.map((e) => e.runtimeType), [
      QriibToolTokenRenewedEvent,
      QriibToolTokenRenewedEvent,
      QriibExternalMediaEvent,
      QriibHostReclaimedEvent,
      QriibToolMessageEvent,
    ]);
    renewal.dispose();
    channel.input.add(DataChannelMessage(
            type: DataMsgBodyType.RENEW_TOKEN, message: jwt('late'))
        .writeToBuffer());
    await channel.input.close();
    expect(events, hasLength(5));
    expect(tokens.toolToken, 'second');
  });

  test('endpoint is explicit, secure, and errors do not disclose its contents',
      () {
    for (final value in [
      'ws://secret.test',
      'wss://user:secret@test',
      'wss://test/?token=secret',
      'wss://test/#secret'
    ]) {
      expect(() => validateRenewalEndpoint(value),
          throwsA(predicate((e) => !e.toString().contains('secret'))));
    }
    expect(validateRenewalEndpoint('wss://test/path?version=1').scheme, 'wss');
  });

  test('reference request, response, reconnect and disposal', () async {
    final urls = <Uri>[];
    final channels = <FakeChannel>[];
    final tokens = ToolTokenHolder(jwt('old'), 'old');
    final statuses = <QriibToolRenewalStatus>[];
    final reconnected = Completer<void>();
    final renewal = ToolTokenRenewal(
        onStatusChanged: (status) {
          statuses.add(status);
          if (status == QriibToolRenewalStatus.connected &&
              channels.length >= 2 &&
              !reconnected.isCompleted) {
            reconnected.complete();
          }
        },
        endpoint: Uri.parse('wss://test/socket'),
        tokens: tokens,
        roomId: 'room',
        roomSid: 'rsid',
        userId: 'user',
        userSid: 'usid',
        interval: const Duration(milliseconds: 10),
        backoff: const Duration(milliseconds: 5),
        connect: (url) {
          urls.add(url);
          final channel = FakeChannel();
          channels.add(channel);
          return channel;
        });
    renewal.start();
    await channels.single.output.firstSent.future
        .timeout(const Duration(seconds: 2));
    expect(urls.single.queryParameters['token'], 'old');
    final frame = channels.single.output.sent.first as List<int>;
    expect(frame.first, 3);
    final req = DataMessageReq.fromBuffer(frame.sublist(1));
    expect(
        [req.roomId, req.roomSid, req.userId, req.userSid, req.requestedUserId],
        ['room', 'rsid', 'user', 'usid', 'user']);
    expect(req.msgBodyType, DataMsgBodyType.RENEW_TOKEN);
    expect(req.msg, jwt('old'));
    channels.first.input.add(DataChannelMessage(
            type: DataMsgBodyType.RENEW_TOKEN, message: jwt('new'))
        .writeToBuffer());
    await Future<void>.delayed(Duration.zero);
    expect(tokens.toolToken, 'new');
    channels.first.input.add(DataChannelMessage(
            type: DataMsgBodyType.RENEW_TOKEN, message: 'invalid')
        .writeToBuffer());
    channels.first.input.add([255]);
    await Future<void>.delayed(Duration.zero);
    expect(tokens.toolToken, 'new');
    expect(statuses, [
      QriibToolRenewalStatus.connecting,
      QriibToolRenewalStatus.connected,
      QriibToolRenewalStatus.renewed
    ]);
    await channels.first.input.close();
    await reconnected.future.timeout(const Duration(seconds: 2));
    expect(urls.last.queryParameters['token'], 'new');
    expect(
        statuses,
        containsAllInOrder([
          QriibToolRenewalStatus.retrying,
          QriibToolRenewalStatus.connecting,
          QriibToolRenewalStatus.connected
        ]));
    renewal.dispose();
    expect(channels.last.output.closed, isTrue);
    await channels.last.input.close();
  });

  test('reference golden wire request and response', () {
    final request = DataMessageReq(
        roomId: 'r',
        roomSid: 's',
        userId: 'u',
        userSid: 'v',
        msgBodyType: DataMsgBodyType.RENEW_TOKEN,
        msg: 't',
        requestedUserId: 'u');
    expect([
      3,
      ...request.writeToBuffer()
    ], [
      3,
      10,
      1,
      114,
      18,
      1,
      115,
      26,
      1,
      117,
      34,
      1,
      118,
      40,
      7,
      50,
      1,
      116,
      58,
      1,
      117
    ]);
    final response = DataChannelMessage.fromBuffer([16, 7, 42, 1, 120]);
    expect(response.message, 'x');
    expect(response.type, DataMsgBodyType.RENEW_TOKEN);
  });

  test('initial failures retry and disposal stops retries', () async {
    var calls = 0;
    final retried = Completer<void>();
    final renewal = ToolTokenRenewal(
        endpoint: Uri.parse('wss://test'),
        tokens: ToolTokenHolder(jwt('old'), 'old'),
        roomId: 'r',
        roomSid: 's',
        userId: 'u',
        userSid: 'v',
        backoff: const Duration(milliseconds: 5),
        connect: (_) {
          calls++;
          if (calls == 2) retried.complete();
          throw StateError('secret');
        });
    renewal.start();
    await retried.future.timeout(const Duration(seconds: 2));
    expect(calls, greaterThanOrEqualTo(2));
    renewal.dispose();
    final count = calls;
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(calls, count);
  });

  test('stalled connection times out, closes, and retries', () async {
    final channels = <FakeChannel>[];
    final pending = Completer<void>();
    final retried = Completer<void>();
    final renewal = ToolTokenRenewal(
      endpoint: Uri.parse('wss://test'),
      tokens: ToolTokenHolder(jwt('old'), 'old'),
      roomId: 'r',
      roomSid: 's',
      userId: 'u',
      userSid: 'v',
      connectTimeout: const Duration(milliseconds: 10),
      backoff: const Duration(milliseconds: 5),
      connect: (_) {
        final channel = FakeChannel();
        if (channels.isEmpty) channel.readyFuture = pending.future;
        channels.add(channel);
        if (channels.length == 2) retried.complete();
        return channel;
      },
    );
    renewal.start();
    await retried.future.timeout(const Duration(seconds: 2));
    expect(channels.length, greaterThanOrEqualTo(2));
    expect(channels.first.output.closed, isTrue);
    pending.complete();
    await Future<void>.delayed(Duration.zero);
    renewal.dispose();
    for (final channel in channels) {
      unawaited(channel.input.close());
    }
  });

  test('missing identifiers do not connect', () {
    var calls = 0;
    final renewal = ToolTokenRenewal(
        endpoint: Uri.parse('wss://test'),
        tokens: ToolTokenHolder(jwt('old'), 'old'),
        roomId: '',
        roomSid: 'r',
        userId: 'u',
        userSid: 's',
        connect: (_) {
          calls++;
          return FakeChannel();
        });
    renewal.start();
    expect(calls, 0);
    renewal.dispose();
  });
}
