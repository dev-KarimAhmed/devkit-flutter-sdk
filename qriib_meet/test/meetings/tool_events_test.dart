import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';
import 'package:qriib_wiisaal/src/meetings/tool_token_renewal.dart';
import 'tool_token_renewal_test.dart' show FakeSocket, token, response;

void main() {
  testWidgets(
      'all 28 tool types preserve routing, including implicit proto3 zero',
      (tester) async {
    final socket = FakeSocket();
    final events = <QriibMeetingEvent>[];
    final renewal = ToolTokenRenewal(
        endpoint: Uri.parse('wss://tool.example.test'),
        fullToken: token('old'),
        toolToken: 'old',
        roomId: 'r',
        roomSid: 's',
        userId: 'u',
        userSid: 'v',
        connect: (_) async => socket,
        onCredentials: (_, __) {},
        onEvent: events.add);
    renewal.start();
    await tester.pump();
    for (var code = 0; code < 28; code++) {
      final payload =
          utf8.encode(code == 7 ? token('new') : '{"action":"play"}');
      socket.controller.add([
        10,
        1,
        105,
        if (code != 0) ...[16, code],
        26,
        1,
        117,
        34,
        1,
        118,
        42,
        payload.length,
        ...payload
      ]);
    }
    final messages = events.whereType<QriibToolMessageEvent>().toList();
    expect(messages, hasLength(24));
    expect(messages.map((event) => event.typeCode),
        isNot(contains(anyOf(9, 22, 23, 25))));
    expect(messages.map((e) => e.type?.name), [
      'raiseHand',
      'lowerHand',
      'otherUserLowerHand',
      'fileUpload',
      'info',
      'alert',
      'sendChatMessages',
      'renewToken',
      'updateLockSettings',
      'userVisibilityChange',
      'externalMediaPlayer',
      'pollCreated',
      'newPollResponse',
      'pollClosed',
      'joinBreakoutRoom',
      'speechSubtitleText',
      'speechToken',
      'updateRoomMetadata',
      'chat',
      'sceneUpdate',
      'pointerUpdate',
      'pageChange',
      'analyticsData',
      'reclaimHost'
    ]);
    for (final message in messages) {
      expect(message.id, 'i');
      expect(message.fromUserId, 'u');
      expect(message.toUserId, 'v');
      if (message.typeCode == 7 || message.typeCode == 17) {
        expect(message.message, isNull);
        expect(message.data.containsKey('message'), isFalse);
      } else {
        expect(message.message, '{"action":"play"}');
      }
    }
    socket.controller.add([16, 99, 42, 1, 120]);
    expect((events.last as QriibToolMessageEvent).type, isNull);
    expect((events.last as QriibToolMessageEvent).message, 'x');
    await tester.runAsync(renewal.dispose);
  });

  testWidgets(
      'reconnect uses renewed credentials and callbacks cannot break renewal',
      (tester) async {
    final first = FakeSocket(), second = FakeSocket();
    final endpoints = <Uri>[];
    final renewal = ToolTokenRenewal(
        endpoint: Uri.parse('wss://tool.example.test'),
        fullToken: token('old'),
        toolToken: 'old',
        roomId: 'r',
        roomSid: 's',
        userId: 'u',
        userSid: 'v',
        connect: (uri) async {
          endpoints.add(uri);
          return endpoints.length == 1 ? first : second;
        },
        onCredentials: (_, __) => throw StateError('application callback'),
        onEvent: (_) => throw StateError('application callback'));
    renewal.start();
    await tester.pump();
    first.controller.add(response(token('new')));
    first.controller.addError(StateError('network'));
    await tester.pump(const Duration(seconds: 1));
    expect(endpoints.last.queryParameters['token'], 'new');
    renewal.renewNow();
    expect(
        second.sent.single,
        encodeRenewalRequest(
            roomId: 'r',
            roomSid: 's',
            userId: 'u',
            userSid: 'v',
            fullToken: token('new')));
    await tester.runAsync(renewal.dispose);
  });

  testWidgets(
      'timed out connection closes late socket and disposal cancels retries',
      (tester) async {
    final pending = Completer<ToolRenewalSocket>();
    final late = FakeSocket();
    var attempts = 0;
    final renewal = ToolTokenRenewal(
        endpoint: Uri.parse('wss://tool.example.test'),
        fullToken: token('old'),
        toolToken: 'old',
        roomId: 'r',
        roomSid: 's',
        userId: 'u',
        userSid: 'v',
        connectTimeout: const Duration(seconds: 2),
        connect: (_) {
          attempts++;
          return pending.future;
        },
        onCredentials: (_, __) {});
    renewal.start();
    await tester.pump(const Duration(seconds: 2));
    await tester.runAsync(renewal.dispose);
    pending.complete(late);
    await tester.pump(const Duration(minutes: 2));
    expect(late.closed, isTrue);
    expect(attempts, 1);
  });

  test('decoder rejects malformed/truncated/oversized fields safely', () {
    for (final bytes in <Object?>[
      'text',
      [0],
      [16, 128],
      [42, 127, 1],
      [42, 1, 255],
      [9, 0],
      [15],
      [16, -1],
      List<int>.filled(1024 * 1024 + 1, 0)
    ]) {
      expect(decodeToolResponse(bytes), isNull);
    }
  });
}
