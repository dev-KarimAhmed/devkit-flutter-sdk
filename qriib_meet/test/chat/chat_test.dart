import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

class FakeServiceTransport implements QriibServiceTransport {
  final handlers = <String, void Function(Object?)>{};
  final sent = <(String, Object?)>[];
  String? token;
  bool disposed = false;
  @override
  void on(String name, void Function(Object?) handler) =>
      handlers[name] = handler;
  void receive(String name, [Object? value]) => handlers[name]!(value);
  @override
  void connect() => receive('connect');
  @override
  void emit(String name, Object? data) => sent.add((name, data));
  @override
  void updateToken(String value) => token = value;
  @override
  void dispose() => disposed = true;
}

QriibServiceConfiguration configuration(
        {Future<String> Function()? provider}) =>
    QriibServiceConfiguration(
        serviceUrl: Uri.parse('https://chat.example.test'),
        tokenProvider: provider ?? () async => 'initial-chat-token');

Map<String, Object?> message(String id,
        {String user = 'other', String target = 'all', int time = 1}) =>
    {
      'id': id,
      'roomId': 'room',
      'userId': user,
      'userName': user,
      'content': 'message-$id',
      'timestamp': time,
      'targetId': target,
    };

class UploadAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final bodies = <List<int>>[];
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body,
      Future<void>? cancelFuture) async {
    requests.add(options);
    bodies.add(body == null ? [] : await body.expand((e) => e).toList());
    return ResponseBody.fromString(
        options.method == 'POST'
            ? jsonEncode({
                'data': {
                  'uploadURL':
                      'https://storage.example.test/object?sig=example',
                  'viewURL': 'https://storage.example.test/file'
                }
              })
            : '',
        options.method == 'POST' ? 201 : 200,
        headers: {
          Headers.contentTypeHeader: ['application/json']
        });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  testWidgets(
      'disposal inside a connection callback does not leave a renewal timer',
      (tester) async {
    final transport = FakeServiceTransport();
    late QriibChatClient client;
    client = QriibChatClient(
        configuration: configuration(),
        transportFactory: (_, __) => transport,
        onEvent: (event) {
          if (event.name == 'connect') client.dispose();
        });
    await client.connect();
    await tester.pump(const Duration(minutes: 2));
    expect(transport.disposed, isTrue);
    expect(transport.sent, isEmpty);
  });
  test(
      'history and live echoes deduplicate and preserve public/private recipients',
      () async {
    final transport = FakeServiceTransport();
    final client = QriibChatClient(
        configuration: configuration(), transportFactory: (_, __) => transport);
    addTearDown(client.dispose);
    await client.connect();
    transport.receive('new-message', message('live', time: 3));
    transport.receive('initial-messages', {
      'public': [message('public'), message('live', time: 3)],
      'private': {
        'conversation': [message('private', target: 'me', time: 2)]
      }
    });
    expect(client.state.value.messages.map((m) => m.id),
        ['public', 'private', 'live']);
    client.sendMessage(content: 'hello', targetId: 'other');
    expect(transport.sent.single.$1, 'send-message');
    expect(transport.sent.single.$2, {'content': 'hello', 'targetId': 'other'});
    expect(client.state.value.messages, hasLength(3),
        reason: 'No optimistic delivery confirmation');
    expect(() => client.state.value.messages.clear(), throwsUnsupportedError);
  });

  test('participant updates, malformed data, and disconnect are observable',
      () async {
    final transport = FakeServiceTransport();
    final events = <QriibMeetingEvent>[];
    final client = QriibChatClient(
        configuration: configuration(),
        onEvent: events.add,
        transportFactory: (_, __) => transport);
    addTearDown(client.dispose);
    await client.connect();
    transport.receive('participants-list', [
      {'userId': 'a', 'userName': 'A'}
    ]);
    transport.receive('user-joined', {'userId': 'b', 'userName': 'B'});
    transport.receive('user-left', 'a');
    expect(client.state.value.participants.single.userId, 'b');
    transport.receive('new-message', {'broken': true});
    expect(events.last.name, 'invalid-payload');
    transport.receive('disconnect');
    expect(client.state.value.connected, isFalse);
    expect(() => client.sendMessage(content: 'offline'),
        throwsA(isA<QriibServiceException>()));
    expect(transport.sent, isEmpty);
    transport.receive('connect');
    expect(client.state.value.connected, isTrue);
  });

  testWidgets(
      'renewal updates reconnect auth and upload auth without exposing tokens',
      (tester) async {
    final transport = FakeServiceTransport();
    final events = <QriibMeetingEvent>[];
    final adapter = UploadAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    final client = QriibChatClient(
        configuration: configuration(),
        dio: dio,
        onEvent: events.add,
        transportFactory: (_, __) => transport);
    await client.connect();
    await tester.pump(const Duration(minutes: 1));
    expect(transport.sent.single, ('renew-token', null));
    transport.receive('token-renewed', {'token': 'replacement-secret'});
    expect(transport.token, 'replacement-secret');
    expect(events.last.data, isEmpty);
    final attachment = await tester.runAsync(() => client.uploadAttachment(
        filename: 'file.txt',
        mimeType: 'text/plain',
        bytes: Uint8List.fromList([65, 66])));
    expect(attachment!.url, 'https://storage.example.test/file');
    expect(adapter.requests.first.headers['Authorization'],
        'Bearer replacement-secret');
    expect(adapter.requests.last.headers['Authorization'], isNull);
    expect(adapter.requests.first.headers['X-Qriib-SDK'],
        'qriib_meet-flutter/1.0.0');
    expect(adapter.requests.last.headers['X-Qriib-SDK'], isNull);
    expect(adapter.bodies.last, [65, 66]);
    transport.receive('error', {'message': 'replacement-secret'});
    expect(events.last.data, isEmpty);
    client.dispose();
    await tester.pump(const Duration(minutes: 2));
    expect(transport.sent, hasLength(1));
    expect(transport.disposed, isTrue);
    dio.close();
  });

  test('disposing while credentials load does not create a socket', () async {
    final token = Completer<String>();
    var created = false;
    final client = QriibChatClient(
        configuration: configuration(provider: () => token.future),
        transportFactory: (_, __) {
          created = true;
          return FakeServiceTransport();
        });
    final opening = client.connect();
    client.dispose();
    token.complete('late-token');
    await opening;
    expect(created, isFalse);
    await expectLater(client.connect(), throwsA(isA<QriibServiceException>()));
  });

  test('failed token acquisition is sanitized and can be retried', () async {
    var calls = 0;
    final transport = FakeServiceTransport();
    final client = QriibChatClient(
        configuration: configuration(provider: () async {
          if (calls++ == 0) throw StateError('secret-provider-error');
          return 'token';
        }),
        transportFactory: (_, __) => transport);
    addTearDown(client.dispose);
    await expectLater(
        client.connect(),
        throwsA(isA<QriibServiceException>().having((e) => e.toString(),
            'message', isNot(contains('secret-provider-error')))));
    await client.connect();
    expect(client.state.value.connected, isTrue);
  });

  test(
      'all poll events retain immutable payloads and token renewals remain private',
      () async {
    final transport = FakeServiceTransport();
    final events = <QriibMeetingEvent>[];
    final polls = QriibPollsClient(
        configuration: configuration(),
        onEvent: events.add,
        transportFactory: (_, __) => transport);
    addTearDown(polls.dispose);
    await polls.connect();
    for (final name in QriibPollsClient.eventNames) {
      final payload = {
        'id': 'poll',
        'answers': <String>['A']
      };
      transport.receive(name, payload);
      (payload['answers'] as List).clear();
      expect((events.last.data['payload'] as Map)['answers'], ['A']);
      expect(events.last.name, name);
    }
    polls.send('read-poll', {'pollId': 'poll'});
    expect(transport.sent.single.$1, 'read-poll');
    expect(transport.sent.single.$2, {'pollId': 'poll'});
    expect(() => polls.send('arbitrary', {}), throwsArgumentError);
  });

  testWidgets('chat UI separates conversations and sends to the selected user',
      (tester) async {
    final transport = FakeServiceTransport();
    final client = QriibChatClient(
        configuration: configuration(), transportFactory: (_, __) => transport);
    await client.connect();
    transport.receive('participants-list', [
      {'userId': 'other', 'userName': 'Other user'}
    ]);
    transport.receive('initial-messages', {
      'public': [message('public')],
      'private': {
        'conversation': [message('private', target: 'me')]
      }
    });
    await tester.pumpWidget(MaterialApp(
        home:
            Scaffold(body: QriibChatView(client: client, localUserId: 'me'))));
    expect(find.text('message-public'), findsOneWidget);
    expect(find.text('message-private'), findsNothing);
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other user').last);
    await tester.pumpAndSettle();
    expect(find.text('message-public'), findsNothing);
    expect(find.text('message-private'), findsOneWidget);
    await tester.enterText(
        find.byKey(const Key('qriib-chat-input')), 'private reply');
    await tester.pump();
    await tester.tap(find.byKey(const Key('qriib-chat-send')));
    expect(transport.sent.single.$1, 'send-message');
    expect(transport.sent.single.$2,
        {'content': 'private reply', 'targetId': 'other'});
    await tester.pumpWidget(const SizedBox());
    client.dispose();
  });
}
