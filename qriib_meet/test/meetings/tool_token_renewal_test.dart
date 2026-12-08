import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/src/meetings/tool_token_renewal.dart';

class FakeSocket implements ToolRenewalSocket {
  final controller = StreamController<Object?>.broadcast(sync: true);
  final sent = <Uint8List>[];
  bool closed = false;
  @override
  Stream<Object?> get messages => controller.stream;
  @override
  void send(Uint8List bytes) => sent.add(bytes);
  @override
  Future<void> close() async {
    closed = true;
    unawaited(controller.close());
  }
}

String token(String tool) => 'header.${base64Url.encode(utf8.encode(jsonEncode({
          'tool_token': tool
        }))).replaceAll('=', '')}.signature';
List<int> response(String value) {
  final data = utf8.encode(value);
  assert(data.length < 128);
  return [16, 7, 42, data.length, ...data];
}

void main() {
  test('request matches reference protobuf and one-byte frame', () {
    expect(
        encodeRenewalRequest(
            roomId: 'r',
            roomSid: 's',
            userId: 'u',
            userSid: 'v',
            fullToken: 't'),
        [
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
  });
  test('rejects malformed and unrelated responses', () {
    expect(decodeRenewalResponse([16, 7, 42, 9, 1]), isNull);
    expect(decodeRenewalResponse([16, 6, 42, 1, 65]), isNull);
    expect(decodeRenewalResponse('text'), isNull);
  });
  test('requires trusted endpoint shape', () {
    expect(
        () => ToolTokenRenewal(
            endpoint: Uri.parse('ws://example.com'),
            fullToken: 'a',
            toolToken: 'b',
            roomId: 'r',
            roomSid: 's',
            userId: 'u',
            userSid: 'v',
            onCredentials: (_, __) {}),
        throwsArgumentError);
  });
  testWidgets('renews every minute, retains valid token and disposes',
      (tester) async {
    final socket = FakeSocket();
    final updates = <String>[];
    Uri? connected;
    final service = ToolTokenRenewal(
        endpoint: Uri.parse('wss://example.com/socket'),
        fullToken: token('old'),
        toolToken: 'old',
        roomId: 'r',
        roomSid: 's',
        userId: 'u',
        userSid: 'v',
        onCredentials: (_, tool) => updates.add(tool),
        connect: (uri) async {
          connected = uri;
          return socket;
        });
    service.start();
    await tester.pump();
    expect(connected!.queryParameters['token'], 'old');
    await tester.pump(const Duration(minutes: 1));
    expect(socket.sent, hasLength(1));
    socket.controller.add(response(token('new')));
    socket.controller.add(response('malformed'));
    expect(updates, ['new']);
    await tester.pump(const Duration(minutes: 1));
    expect(
        socket.sent.last,
        encodeRenewalRequest(
            roomId: 'r',
            roomSid: 's',
            userId: 'u',
            userSid: 'v',
            fullToken: token('new')));
    await tester.runAsync(() => service.dispose());
    expect(socket.closed, isTrue);
    await tester.pump(const Duration(minutes: 2));
    expect(socket.sent, hasLength(2));
  });
}
