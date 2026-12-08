import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/src/services/qriib_service_connection.dart';

void main() {
  test(
      'real Socket.IO handshake, events, commands and reconnect use current auth',
      () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final sockets = <WebSocket>[];
    final auth = <String>[];
    final first = Completer<void>(), second = Completer<void>();
    final command = Completer<Object?>();
    final serverSubscription = server.listen((request) async {
      final socket = await WebSocketTransformer.upgrade(request);
      sockets.add(socket);
      socket.add('0${jsonEncode({
            'sid': 'engine-${sockets.length}',
            'upgrades': [],
            'pingInterval': 25000,
            'pingTimeout': 20000,
            'maxPayload': 1000000
          })}');
      socket.listen((data) {
        final packet = data as String;
        if (packet.startsWith('40')) {
          auth.add((jsonDecode(packet.substring(2)) as Map)['token'] as String);
          socket.add('40${jsonEncode({'sid': 'socket-${sockets.length}'})}');
          socket.add('42${jsonEncode([
                'new-message',
                {'id': 'message'}
              ])}');
        } else if (packet.startsWith('42') && !command.isCompleted) {
          command.complete(jsonDecode(packet.substring(2)));
        }
      });
    });
    final transport = SocketIoServiceTransport(
        Uri.parse('http://127.0.0.1:${server.port}'), 'initial');
    addTearDown(() async {
      transport.dispose();
      for (final socket in sockets) {
        await socket.close();
      }
      await serverSubscription.cancel();
      await server.close(force: true);
    });
    var connections = 0;
    transport.on('connect', (_) {
      connections++;
      if (connections == 1) {
        first.complete();
      } else if (!second.isCompleted) {
        second.complete();
      }
    });
    final received = Completer<Object?>();
    transport.on('new-message', (data) {
      if (!received.isCompleted) received.complete(data);
    });
    transport.connect();
    await first.future.timeout(const Duration(seconds: 5));
    expect(await received.future, {'id': 'message'});
    transport.emit('send-message', {'content': 'hello', 'targetId': 'all'});
    expect(await command.future.timeout(const Duration(seconds: 5)), [
      'send-message',
      {'content': 'hello', 'targetId': 'all'}
    ]);
    transport.updateToken('renewed');
    await sockets.first.close();
    await second.future.timeout(const Duration(seconds: 8));
    expect(auth, ['initial', 'renewed']);
  });
}
