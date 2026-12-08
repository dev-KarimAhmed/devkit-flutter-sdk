import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

import '../meetings/qriib_meeting_events.dart';

/// Backend-issued service credentials. Obtain these from your application
/// backend; never put a chat/poll signing secret in a Flutter application.
class QriibServiceConfiguration {
  const QriibServiceConfiguration(
      {required this.serviceUrl,
      required this.tokenProvider,
      this.renewalInterval = const Duration(minutes: 1)});
  final Uri serviceUrl;
  final Future<String> Function() tokenProvider;
  final Duration renewalInterval;
}

class QriibServiceException implements Exception {
  const QriibServiceException(this.message);
  final String message;
  @override
  String toString() => 'QriibServiceException: $message';
}

/// Transport seam for applications with an existing Socket.IO connection layer.
abstract interface class QriibServiceTransport {
  void on(String name, void Function(Object?) handler);
  void connect();
  void emit(String name, Object? data);
  void updateToken(String token);
  void dispose();
}

typedef QriibServiceTransportFactory = QriibServiceTransport Function(
    Uri endpoint, String token);

class SocketIoServiceTransport implements QriibServiceTransport {
  SocketIoServiceTransport(Uri endpoint, String token)
      : _socket = io.io(
            endpoint.toString(),
            io.OptionBuilder()
                .setTransports(['websocket'])
                .setAuth({'token': token})
                .enableForceNew()
                .disableMultiplex()
                .disableAutoConnect()
                .build());
  final io.Socket _socket;
  @override
  void on(String name, void Function(Object?) handler) {
    if (name == 'error') _socket.io.on(name, handler);
    if (name.startsWith('reconnect') || name == 'ping' || name == 'close') {
      _socket.io.on(name, handler);
    } else {
      _socket.on(name, handler);
    }
  }

  @override
  void connect() => _socket.connect();
  @override
  void emit(String name, Object? data) => _socket.emit(name, data);
  @override
  void updateToken(String token) => _socket.auth = {'token': token};
  @override
  void dispose() {
    _socket.dispose();
    for (final name in [
      'reconnect',
      'reconnect_attempt',
      'reconnect_error',
      'reconnect_failed',
      'ping',
      'close',
      'error'
    ]) {
      _socket.io.off(name);
    }
  }
}

void validateServiceConfiguration(QriibServiceConfiguration configuration) {
  final uri = configuration.serviceUrl;
  if (uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      configuration.renewalInterval <= Duration.zero) {
    throw ArgumentError(
        'Service requires a trusted HTTPS URL and positive renewal interval');
  }
}

/// Shared lifecycle for the chat and polls protocols, with isolated sockets.
class ServiceConnection {
  ServiceConnection(
      {required this.configuration,
      required this.channel,
      required this.eventNames,
      required this.onData,
      required this.onEvent,
      this.onConnectionChanged,
      QriibServiceTransportFactory? transportFactory})
      : _factory = transportFactory ?? SocketIoServiceTransport.new {
    validateServiceConfiguration(configuration);
  }
  final QriibServiceConfiguration configuration;
  final QriibEventChannel channel;
  final List<String> eventNames;
  final void Function(String, Object?) onData;
  final void Function(QriibMeetingEvent) onEvent;
  final void Function(bool)? onConnectionChanged;
  final QriibServiceTransportFactory _factory;
  QriibServiceTransport? _transport;
  Timer? _renewal;
  Future<void>? _opening;
  bool _disposed = false, connected = false;
  String? _token;
  String? get token => _token;

  Future<void> connect() {
    if (_disposed) {
      return Future.error(const QriibServiceException('Service is closed.'));
    }
    if (_transport != null) return Future.value();
    return _opening ??= _connect().whenComplete(() => _opening = null);
  }

  Future<void> _connect() async {
    if (_disposed) throw const QriibServiceException('Service is closed.');
    try {
      final token = await configuration
          .tokenProvider()
          .timeout(const Duration(seconds: 15));
      if (_disposed) return;
      if (token.trim().isEmpty) throw const FormatException();
      _token = token;
      final transport = _factory(configuration.serviceUrl, token);
      _transport = transport;
      for (final name in [
        'connect',
        'disconnect',
        'close',
        'connect_error',
        'error',
        'reconnect',
        'reconnect_attempt',
        'reconnect_error',
        'reconnect_failed',
        'ping',
        'pong',
        'token-renewed',
        ...eventNames
      ]) {
        transport.on(name, (data) {
          if (_disposed) return;
          if (name == 'connect') {
            connected = true;
            onConnectionChanged?.call(true);
          } else if (name == 'disconnect' ||
              name == 'close' ||
              name == 'connect_error' ||
              name == 'reconnect_failed') {
            connected = false;
            onConnectionChanged?.call(false);
          }
          try {
            if (name == 'token-renewed') {
              if (data is! Map ||
                  data['token'] is! String ||
                  (data['token'] as String).isEmpty) {
                throw const FormatException();
              }
              _token = data['token'] as String;
              transport.updateToken(_token!);
              onEvent(QriibMeetingEvent(channel, name));
            } else if (eventNames.contains(name)) {
              onData(name, data);
              onEvent(QriibMeetingEvent(channel, name, {'payload': data}));
            } else {
              // Socket errors can contain auth headers/URLs. Never forward them.
              onEvent(QriibMeetingEvent(channel, name));
            }
          } catch (_) {
            onEvent(
                QriibMeetingEvent(channel, 'invalid-payload', {'event': name}));
          }
        });
      }
      transport.connect();
      if (_disposed) return;
      _renewal = Timer.periodic(configuration.renewalInterval, (_) {
        if (connected) {
          try {
            renewToken();
          } catch (_) {
            onEvent(QriibMeetingEvent(channel, 'renewal-failed'));
          }
        }
      });
    } catch (_) {
      if (_disposed) return;
      try {
        _transport?.dispose();
      } catch (_) {}
      _transport = null;
      onEvent(QriibMeetingEvent(channel, 'connect_error'));
      throw const QriibServiceException(
          'Unable to initialize service connection.');
    }
  }

  void send(String name, Object? data) {
    if (_disposed || !connected || _transport == null) {
      throw const QriibServiceException('Service is not connected.');
    }
    try {
      _transport!.emit(name, data);
    } catch (_) {
      throw const QriibServiceException('Unable to send service request.');
    }
  }

  void renewToken() => send('renew-token', null);
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    connected = false;
    _renewal?.cancel();
    try {
      _transport?.dispose();
    } catch (_) {}
    _transport = null;
    _token = null;
  }
}
