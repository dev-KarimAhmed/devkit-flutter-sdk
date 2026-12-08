import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'qriib_meeting_events.dart';
import 'tool_commands.dart';

void validateToolRenewalEndpoint(Uri endpoint) {
  if (endpoint.scheme != 'wss' ||
      endpoint.host.isEmpty ||
      endpoint.userInfo.isNotEmpty ||
      endpoint.hasQuery ||
      endpoint.hasFragment) {
    throw ArgumentError(
        'Renewal endpoint must be a trusted WSS URL without credentials, query or fragment');
  }
}

/// Internal implementation of the vconnct meeting-tool renewal protocol.
/// JWT payloads are decoded only to extract credentials, not to authorize them.
class ToolTokenRenewal {
  ToolTokenRenewal({
    required this.endpoint,
    required String fullToken,
    required String toolToken,
    required this.roomId,
    required this.roomSid,
    required this.userId,
    required this.userSid,
    required this.onCredentials,
    this.onEvent,
    this.connectTimeout = const Duration(seconds: 15),
    Future<ToolRenewalSocket> Function(Uri)? connect,
    this.interval = const Duration(minutes: 1),
  })  : connect = connect ?? _connect,
        _fullToken = fullToken,
        _toolToken = toolToken {
    validateToolRenewalEndpoint(endpoint);
    if (roomId.isEmpty ||
        roomSid.isEmpty ||
        userId.isEmpty ||
        userSid.isEmpty ||
        fullToken.isEmpty ||
        toolToken.isEmpty ||
        interval <= Duration.zero ||
        connectTimeout <= Duration.zero) {
      throw ArgumentError('Missing renewal credentials or identifiers');
    }
  }

  final Uri endpoint;
  final String roomId, roomSid, userId, userSid;
  final void Function(String fullToken, String toolToken) onCredentials;
  final void Function(QriibMeetingEvent)? onEvent;
  final Duration connectTimeout;
  final Future<ToolRenewalSocket> Function(Uri) connect;
  final Duration interval;
  String _fullToken, _toolToken;
  ToolRenewalSocket? _socket;
  StreamSubscription<Object?>? _subscription;
  Timer? _timer, _retry;
  bool _started = false, _disposed = false;
  int _generation = 0, _failures = 0;

  static Future<ToolRenewalSocket> _connect(Uri uri) async =>
      _IoSocket(await WebSocket.connect(uri.toString()));

  void start() {
    if (_started || _disposed) return;
    _started = true;
    _open();
    _timer = Timer.periodic(interval, (_) => _request());
  }

  Future<void> _open() async {
    final generation = ++_generation;
    _event('connecting');
    try {
      var expired = false;
      final pending =
          connect(endpoint.replace(queryParameters: {'token': _toolToken}));
      // A connector may finish after timeout. Close its late socket as well.
      unawaited(pending.then((socket) async {
        if (expired) await socket.close();
      }).catchError((Object _) {}));
      final socket = await pending.timeout(connectTimeout, onTimeout: () {
        expired = true;
        throw TimeoutException('Tool connection timed out');
      });
      if (_disposed || generation != _generation) {
        await socket.close();
        return;
      }
      _socket = socket;
      _failures = 0;
      _event('connected');
      if (_disposed || generation != _generation) return;
      _subscription = socket.messages.listen((event) {
        if (_disposed || generation != _generation) return;
        final frame = decodeToolResponse(event);
        if (frame == null) {
          _event('invalid-payload');
          return;
        }
        // Retired feature codes remain reserved on the wire.
        if (const {9, 22, 23, 25}.contains(frame.type)) return;
        _notify(QriibToolMessageEvent(
            typeCode: frame.type,
            id: frame.id,
            fromUserId: frame.fromUserId,
            toUserId: frame.toUserId,
            message: frame.message));
        if (frame.type != 7) return;
        final token = frame.message;
        final tool = _extractToolToken(token);
        if (tool == null) {
          _event('failed');
          return;
        }
        _fullToken = token;
        _toolToken = tool;
        try {
          onCredentials(token, tool);
        } catch (_) {/* Application callbacks must not disrupt the socket. */}
        _event('renewed');
      }, onError: (Object _, StackTrace __) {
        _disconnected(generation);
      }, onDone: () => _disconnected(generation), cancelOnError: true);
    } catch (_) {
      _disconnected(generation);
    }
  }

  void _disconnected(int generation) {
    if (_disposed || generation != _generation) return;
    ++_generation;
    final subscription = _subscription;
    _subscription = null;
    if (subscription != null) unawaited(subscription.cancel());
    final socket = _socket;
    _socket = null;
    if (socket != null) unawaited(socket.close().catchError((Object _) {}));
    final seconds = 1 << (_failures < 6 ? _failures++ : 6);
    _event('reconnecting');
    _retry?.cancel();
    _retry = Timer(Duration(seconds: seconds), _open);
  }

  void _request() {
    final socket = _socket;
    if (socket == null || _disposed) return;
    try {
      socket.send(encodeRenewalRequest(
          roomId: roomId,
          roomSid: roomSid,
          userId: userId,
          userSid: userSid,
          fullToken: _fullToken));
      _event('requested');
    } catch (_) {
      _disconnected(_generation);
    }
  }

  void renewNow() {
    if (_disposed || _socket == null) throw StateError('Tool is not connected');
    _request();
  }

  String get currentToolToken => _toolToken;

  void sendCommand(int frame, Map<int, Object> fields) {
    if (_disposed || _socket == null) throw StateError('Tool is not connected');
    try {
      _socket!.send(encodeToolCommand(frame, fields));
    } catch (_) {
      _disconnected(_generation);
      throw StateError('Unable to send tool command');
    }
  }

  void sendMessage(QriibToolMessageType type, String message,
      {List<String> sendTo = const []}) {
    final socket = _socket;
    if (_disposed || socket == null) throw StateError('Tool is not connected');
    if (type == QriibToolMessageType.renewToken) {
      renewNow();
      return;
    }
    try {
      socket.send(encodeToolRequest(
          roomId: roomId,
          roomSid: roomSid,
          userId: userId,
          userSid: userSid,
          type: type.wireValue,
          message: message,
          sendTo: sendTo));
    } catch (_) {
      _disconnected(_generation);
      throw StateError('Unable to send tool message');
    }
  }

  void _event(String name) =>
      _notify(QriibMeetingEvent(QriibEventChannel.renewal, name));
  void _notify(QriibMeetingEvent event) {
    if (_disposed) return;
    try {
      onEvent?.call(event);
    } catch (_) {}
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    ++_generation;
    _timer?.cancel();
    _retry?.cancel();
    try {
      await _subscription?.cancel();
    } catch (_) {}
    try {
      await _socket?.close();
    } catch (_) {}
    _subscription = null;
    _socket = null;
  }
}

abstract class ToolRenewalSocket {
  Stream<Object?> get messages;
  void send(Uint8List bytes);
  Future<void> close();
}

class _IoSocket implements ToolRenewalSocket {
  _IoSocket(this.socket);
  final WebSocket socket;
  @override
  Stream<Object?> get messages => socket;
  @override
  void send(Uint8List bytes) => socket.add(bytes);
  @override
  Future<void> close() async {
    await socket.close();
  }
}

// Reference: vconnct-meeting-tool/assets/proto/meet_common_api.proto,
// DataMessageReq; ws_actions_extension.dart prepends message type 3.
Uint8List encodeRenewalRequest(
        {required String roomId,
        required String roomSid,
        required String userId,
        required String userSid,
        required String fullToken}) =>
    encodeToolRequest(
        roomId: roomId,
        roomSid: roomSid,
        userId: userId,
        userSid: userSid,
        type: 7,
        message: fullToken);

Uint8List encodeToolRequest(
    {required String roomId,
    required String roomSid,
    required String userId,
    required String userSid,
    required int type,
    required String message,
    List<String> sendTo = const []}) {
  final bytes = <int>[3];
  void put(int field, String value) {
    if (value.isEmpty) return;
    final encoded = utf8.encode(value);
    bytes.add(field << 3 | 2);
    _putVarint(bytes, encoded.length);
    bytes.addAll(encoded);
  }

  put(1, roomId);
  put(2, roomSid);
  put(3, userId);
  put(4, userSid);
  bytes.add(40);
  _putVarint(bytes, type);
  put(6, message);
  put(7, userId);
  for (final recipient in sendTo) {
    put(8, recipient);
  }
  return Uint8List.fromList(bytes);
}

void _putVarint(List<int> bytes, int value) {
  while (value >= 128) {
    bytes.add((value & 127) | 128);
    value >>= 7;
  }
  bytes.add(value);
}

// DataChannelMessage from meet_datamessage.proto is unframed on receive.
String? decodeRenewalResponse(Object? input) {
  final frame = decodeToolResponse(input);
  return frame?.type == 7 && frame!.message.isNotEmpty ? frame.message : null;
}

class ToolMessageFrame {
  const ToolMessageFrame(
      this.type, this.id, this.fromUserId, this.toUserId, this.message);
  final int type;
  final String id, fromUserId, toUserId, message;
}

ToolMessageFrame? decodeToolResponse(Object? input) {
  if (input is! List<int> || input.length > 1024 * 1024) return null;
  try {
    var pos = 0;
    int varint() {
      var value = 0;
      for (var shift = 0; shift < 70; shift += 7) {
        if (pos >= input.length) throw const FormatException();
        final b = input[pos++];
        if (b < 0 || b > 255) throw const FormatException();
        value |= (b & 127) << shift;
        if (b < 128) return value;
      }
      throw const FormatException();
    }

    // Proto3 omits zero-valued enum fields (RAISE_HAND).
    var type = 0;
    final strings = <int, String>{};
    while (pos < input.length) {
      final tag = varint(), field = tag >> 3, wire = tag & 7;
      if (field == 0) throw const FormatException();
      if (wire == 0) {
        final value = varint();
        if (field == 2) type = value;
      } else if (wire == 2) {
        final length = varint();
        if (length < 0 || length > input.length - pos) {
          throw const FormatException();
        }
        if (const [1, 3, 4, 5].contains(field)) {
          strings[field] = utf8.decode(input.sublist(pos, pos + length));
        }
        pos += length;
      } else if (wire == 1 || wire == 5) {
        pos += wire == 1 ? 8 : 4;
        if (pos > input.length) throw const FormatException();
      } else {
        throw const FormatException();
      }
    }
    return ToolMessageFrame(type, strings[1] ?? '', strings[3] ?? '',
        strings[4] ?? '', strings[5] ?? '');
  } catch (_) {
    return null;
  }
}

String? _extractToolToken(String token) {
  try {
    final parts = token.split('.');
    if (parts.length != 3 || parts.any((part) => part.isEmpty)) return null;
    final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
    if (payload is! Map<String, dynamic>) return null;
    final tool = payload['tool_token'];
    return tool is String && tool.isNotEmpty ? tool : null;
  } catch (_) {
    return null;
  }
}
