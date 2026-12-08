import 'dart:async';

import 'package:flutter/widgets.dart' hide ConnectionState;
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/src/qriibkit/constants.dart';
import 'package:qriib_wiisaal/src/qriibkit/core/engine.dart';
import 'package:qriib_wiisaal/src/qriibkit/core/signal_client.dart';
import 'package:qriib_wiisaal/src/qriibkit/events.dart';
import 'package:qriib_wiisaal/src/qriibkit/internal/events.dart';
import 'package:qriib_wiisaal/src/qriibkit/options.dart';
import 'package:qriib_wiisaal/src/qriibkit/support/websocket.dart';
import 'package:qriib_wiisaal/src/qriibkit/types/internal.dart';
import 'package:qriib_wiisaal/src/qriibkit/types/other.dart';

const _options = ConnectOptions();
const _roomOptions = RoomOptions();
const _shortTimeout = ConnectOptions(
  timeouts: Timeouts(
    connection: Duration(seconds: 1),
    debounce: Duration(seconds: 1),
    publish: Duration(seconds: 1),
    subscribe: Duration(seconds: 1),
    peerConnection: Duration(seconds: 1),
    iceRestart: Duration(seconds: 1),
  ),
);

Future<void> _connect(SignalClient client,
        {ConnectOptions options = _options}) =>
    client.connect('wss://example.invalid', 'token',
        connectOptions: options, roomOptions: _roomOptions, reconnect: true);

class _Socket extends QriibKitWebSocket {
  int disposeCalls = 0;

  @override
  Future<bool> dispose() {
    disposeCalls++;
    return super.dispose();
  }

  @override
  void send(List<int> data) {}
}

class _NetworkControlledClient extends SignalClient {
  _NetworkControlledClient()
      : super((_, {options, headers}) =>
            throw StateError('Unexpected connector call'));

  final networkResult = Completer<bool>();
  int networkChecks = 0;

  @override
  Future<bool> networkIsAvailable() {
    networkChecks++;
    return networkResult.future;
  }
}

class _ScriptedClient extends SignalClient {
  _ScriptedClient()
      : super((_, {options, headers}) =>
            throw StateError('Unexpected connector call'));

  final results = <bool>[];
  int checks = 0;

  @override
  Future<bool> networkIsAvailable() async {
    checks++;
    return results.removeAt(0);
  }
}

class _TestEngine extends Engine {
  _TestEngine(SignalClient client)
      : super(
            connectOptions: _options,
            roomOptions: _roomOptions,
            signalClient: client);

  int resumes = 0;
  int restarts = 0;
  Completer<void>? pendingResume;

  @override
  Future<void> resumeConnection(ClientDisconnectReason reason) async {
    resumes++;
    await pendingResume?.future;
  }

  @override
  Future<void> restartConnection({String? regionUrl}) async {
    restarts++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('resume rechecks connectivity after an offline result',
      (tester) async {
    final client = _ScriptedClient()..results.addAll([false, true]);
    final engine = _TestEngine(client);
    await engine.handleReconnect(ClientDisconnectReason.signal);
    engine.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    expect(client.checks, 1);
    expect(engine.resumes, 0);
    engine.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    expect(client.checks, 2);
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(engine.resumes, 1);
    await tester.runAsync(() => engine.dispose());
    await tester.runAsync(() => client.dispose());
  });

  testWidgets('disconnect during an active attempt schedules another retry',
      (tester) async {
    final client = _ScriptedClient()..results.addAll([true, true]);
    final engine = _TestEngine(client)..pendingResume = Completer<void>();
    await engine.handleReconnect(ClientDisconnectReason.signal);
    engine.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    expect(engine.resumes, 1);
    await engine.handleReconnect(ClientDisconnectReason.signal);
    engine.pendingResume!.complete();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    expect(engine.reconnectTimeout, isNotNull);
    engine.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    expect(engine.resumes, 2);
    await tester.runAsync(() => engine.dispose());
    await tester.runAsync(() => client.dispose());
  });

  testWidgets('stronger reason upgrades a scheduled retry to restart',
      (tester) async {
    final client = _ScriptedClient()..results.add(true);
    final engine = _TestEngine(client)..reconnectAttempts = 1;
    await engine.handleReconnect(ClientDisconnectReason.signal);
    final timer = engine.reconnectTimeout;
    await engine.handleReconnect(ClientDisconnectReason.peerConnectionFailed);
    expect(engine.reconnectTimeout, same(timer));
    expect(engine.fullReconnectOnNext, isTrue);
    engine.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    expect(engine.restarts, 1);
    expect(engine.resumes, 0);
    await tester.runAsync(() => engine.dispose());
    await tester.runAsync(() => client.dispose());
  });

  test('signal cleanup emits one disconnect for a connected client', () async {
    final client = SignalClient((_, {options, headers}) async => _Socket());
    final events = <SignalEvent>[];
    client.events.listen(events.add);
    await _connect(client);
    await client.cleanUp();
    await Future<void>.delayed(Duration.zero);
    expect(events.whereType<SignalDisconnectedEvent>(), hasLength(1));
    expect(client.connectionState, ConnectionState.disconnected);
    await client.cleanUp();
    await Future<void>.delayed(Duration.zero);
    expect(events.whereType<SignalDisconnectedEvent>(), hasLength(1));
    await client.dispose();
  });

  test('old socket callbacks cannot disconnect a newer socket', () async {
    final handlers = <WebSocketEventHandlers>[];
    final sockets = <_Socket>[];
    final client = SignalClient((_, {options, headers}) async {
      handlers.add(options!);
      final socket = _Socket();
      sockets.add(socket);
      return socket;
    });
    final events = <SignalEvent>[];
    client.events.listen(events.add);
    await _connect(client);
    await _connect(client);
    await Future<void>.delayed(Duration.zero);
    expect(sockets.first.disposeCalls, 1);
    events.clear();

    handlers.first.onDispose!();
    handlers.first.onError!(StateError('stale'));
    await Future<void>.delayed(Duration.zero);
    expect(client.connectionState, ConnectionState.connected);
    expect(events.whereType<SignalDisconnectedEvent>(), isEmpty);

    handlers.last.onDispose!();
    await Future<void>.delayed(Duration.zero);
    expect(client.connectionState, ConnectionState.disconnected);
    expect(events.whereType<SignalDisconnectedEvent>(), hasLength(1));
    await client.dispose();
  });

  testWidgets('a socket arriving after timeout is disposed', (tester) async {
    final pending = Completer<QriibKitWebSocket>();
    final invoked = Completer<void>();
    final client = SignalClient((_, {options, headers}) {
      invoked.complete();
      return pending.future;
    });
    final connect = _connect(client, options: _shortTimeout);
    final result = expectLater(connect, throwsA(isA<TimeoutException>()));
    await tester.pump();
    await invoked.future;
    await tester.pump(const Duration(seconds: 1));
    await result;
    expect(client.connectionState, ConnectionState.disconnected);

    final socket = _Socket();
    pending.complete(socket);
    await tester.pump();
    expect(socket.disposeCalls, 1);
    expect(client.connectionState, ConnectionState.disconnected);
    await tester.runAsync(() => client.dispose());
    expect(socket.disposeCalls, 1);
  });

  testWidgets('resume does nothing for healthy or disposed engines',
      (tester) async {
    final client = _NetworkControlledClient();
    final engine = Engine(
        connectOptions: _options,
        roomOptions: _roomOptions,
        signalClient: client);
    engine.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump();
    expect(client.networkChecks, 0);
    expect(engine.reconnectTimeout, isNull);

    await tester.runAsync(() => engine.dispose());
    await engine.handleReconnect(ClientDisconnectReason.signal);
    engine.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump();
    expect(client.networkChecks, 0);
    expect(engine.reconnectTimeout, isNull);
    await tester.runAsync(() => client.dispose());
  });

  testWidgets('resume expedites a pending retry once and cancels its timer',
      (tester) async {
    final client = _NetworkControlledClient();
    final engine = Engine(
        connectOptions: _options,
        roomOptions: _roomOptions,
        signalClient: client);
    engine.reconnectAttempts =
        1; // A 300ms pending retry, not the immediate first retry.
    await engine.handleReconnect(ClientDisconnectReason.signal);
    expect(engine.reconnectTimeout, isNotNull);
    engine.didChangeAppLifecycleState(AppLifecycleState.paused);
    expect(client.networkChecks, 0);
    expect(engine.reconnectTimeout, isNotNull);

    engine.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(engine.reconnectTimeout, isNull);
    expect(client.networkChecks, 1);
    expect(engine.attemptingReconnect, isTrue);
    engine.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 1));
    expect(client.networkChecks, 1);

    await tester.runAsync(() => engine.dispose());
    client.networkResult.complete(true);
    await tester.pump();
    expect(client.networkChecks, 1);
    expect(engine.reconnectTimeout, isNull);
    await tester.runAsync(() => client.dispose());
  });
}
