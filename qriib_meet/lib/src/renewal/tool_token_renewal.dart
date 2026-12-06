import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../http/qriib_recorder_transport.dart';
import '../meetings/qriib_meeting_events.dart';
import '../meetings/qriib_meeting_models.dart';
import 'proto/meet_common_api.pb.dart';
import 'proto/meet_datamessage.pb.dart';
import 'tool_message_parser.dart';

/// Validates an explicitly trusted endpoint without including it in errors.
Uri validateRenewalEndpoint(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null ||
      uri.scheme != 'wss' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasFragment ||
      uri.queryParameters.containsKey('token')) {
    throw ArgumentError(
        'The tool renewal endpoint must be a valid WSS URL without credentials, fragments or a token parameter.');
  }
  return uri;
}

class ToolTokenHolder {
  ToolTokenHolder(this.fullToken, this.toolToken);
  String fullToken;
  String toolToken;

  bool accept(String candidate) {
    try {
      final parts = candidate.split('.');
      if (parts.length != 3 || parts.any((part) => part.isEmpty)) return false;
      final payload = jsonDecode(
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      if (payload is! Map<String, dynamic>) return false;
      final token = payload['tool_token'];
      if (token is! String || !QriibRecorderTransport.isValidToolToken(token)) {
        return false;
      }
      fullToken = candidate;
      toolToken = token;
      return true;
    } catch (_) {
      // Invalid data must not replace the last usable credentials.
      return false;
    }
  }
}

class ToolTokenRenewal {
  ToolTokenRenewal({
    required this.endpoint,
    required this.tokens,
    required this.roomId,
    required this.roomSid,
    required this.userId,
    required this.userSid,
    this.onStatusChanged,
    this.onEvent,
    WebSocketChannel Function(Uri)? connect,
    this.interval = const Duration(minutes: 1),
    this.backoff = const Duration(seconds: 1),
    this.connectTimeout = const Duration(seconds: 10),
  }) : _connect = connect ?? WebSocketChannel.connect;

  final Uri endpoint;
  final ToolTokenHolder tokens;
  final String roomId, roomSid, userId, userSid;
  final WebSocketChannel Function(Uri) _connect;
  final Duration interval, backoff, connectTimeout;
  final void Function(QriibToolRenewalStatus)? onStatusChanged;
  final void Function(QriibMeetingEvent)? onEvent;
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _timer, _retry;
  bool _disposed = false;
  int _generation = 0, _attempt = 0;

  void start() {
    if (_disposed || _channel != null || _retry != null) return;
    if ([roomId, roomSid, userId, userSid, tokens.fullToken]
            .any((v) => v.trim().isEmpty) ||
        !QriibRecorderTransport.isValidToolToken(tokens.toolToken)) {
      onStatusChanged?.call(QriibToolRenewalStatus.unavailable);
      return;
    }
    onStatusChanged?.call(QriibToolRenewalStatus.connecting);
    unawaited(_open());
  }

  Future<void> _open() async {
    if (_disposed) return;
    final generation = ++_generation;
    try {
      final uri = endpoint.replace(queryParameters: {
        ...endpoint.queryParameters,
        'token': tokens.toolToken
      });
      final channel = _connect(uri);
      _channel = channel;
      await channel.ready.timeout(connectTimeout);
      if (_disposed || generation != _generation) return;
      _attempt = 0;
      onStatusChanged?.call(QriibToolRenewalStatus.connected);
      _subscription = channel.stream.listen((message) {
        if (_disposed || generation != _generation || message is! List<int>) {
          return;
        }
        try {
          final response = DataChannelMessage.fromBuffer(message);
          if (response.type == DataMsgBodyType.RENEW_TOKEN &&
              response.hasMessage()) {
            if (tokens.accept(response.message)) {
              onStatusChanged?.call(QriibToolRenewalStatus.renewed);
              onEvent?.call(const QriibToolTokenRenewedEvent());
            }
          } else {
            final event = parseToolMessage(response);
            if (event != null) onEvent?.call(event);
          }
        } catch (_) {
          // Ignore malformed frames without logging credential-bearing data.
        }
      },
          onError: (Object _, StackTrace __) => _failed(generation),
          onDone: () => _failed(generation));
      _timer = Timer.periodic(interval, (_) {
        if (_disposed || generation != _generation) return;
        try {
          final request = DataMessageReq(
              roomId: roomId,
              roomSid: roomSid,
              userId: userId,
              userSid: userSid,
              msgBodyType: DataMsgBodyType.RENEW_TOKEN,
              msg: tokens.fullToken,
              requestedUserId: userId);
          channel.sink.add(Uint8List.fromList([3, ...request.writeToBuffer()]));
        } catch (_) {
          _failed(generation);
        }
      });
    } catch (_) {
      _failed(generation);
    }
  }

  void _failed(int generation) {
    if (_disposed || generation != _generation) return;
    ++_generation;
    _timer?.cancel();
    _timer = null;
    unawaited(_subscription?.cancel());
    _subscription = null;
    final channel = _channel;
    _channel = null;
    if (channel != null) {
      try {
        unawaited(channel.sink.close().catchError((Object _) {}));
      } catch (_) {}
    }
    onStatusChanged?.call(QriibToolRenewalStatus.retrying);
    final multiplier = 1 << _attempt.clamp(0, 5);
    _attempt++;
    _retry = Timer(backoff * multiplier, () {
      _retry = null;
      start();
    });
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    ++_generation;
    _timer?.cancel();
    _retry?.cancel();
    unawaited(_subscription?.cancel());
    try {
      final channel = _channel;
      if (channel != null) {
        unawaited(channel.sink.close().catchError((Object _) {}));
      }
    } catch (_) {}
    _channel = null;
  }
}
