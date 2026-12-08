import 'dart:convert';

import '../meetings/qriib_meet_exception.dart';

class EngineJoinCredentials {
  const EngineJoinCredentials(
    this.connectionToken,
    this.expiresAt, {
    this.roomId,
    this.toolToken,
    this.fullToken,
    this.chatToken,
  });

  final String connectionToken;
  final DateTime expiresAt;
  final String? roomId;
  final String? toolToken;
  final String? fullToken;
  final String? chatToken;

  bool get isExpired => !expiresAt.isAfter(DateTime.now());
}

class FinalLinkParser {
  const FinalLinkParser();

  EngineJoinCredentials parse(String finalLink) {
    try {
      final uri = Uri.parse(finalLink);
      final token = uri.queryParameters['token'];
      if (token == null || token.isEmpty) {
        if (uri.path.contains('invite') ||
            uri.queryParameters.containsKey('role')) {
          throw const QriibMeetException(
            'Received an invitation link instead of a final_link. '
            'Use rooms.joinRoom() with this invitation link to obtain a fresh final_link before calling meetings.join().',
          );
        }
        throw const QriibMeetException.invalidMeetingLink();
      }
      final outerPayload = _payload(token);
      final connectionToken =
          outerPayload['livkit_token'] ?? outerPayload['livekit_token'];
      if (connectionToken is! String || connectionToken.isEmpty) {
        throw const QriibMeetException.invalidMeetingLink();
      }
      final connectionPayload = _payload(connectionToken);
      final expiry = connectionPayload['exp'];
      if (expiry is! num) throw const QriibMeetException.invalidMeetingLink();
      final credentials = EngineJoinCredentials(
        connectionToken,
        DateTime.fromMillisecondsSinceEpoch(expiry.toInt() * 1000),
        roomId: _string(outerPayload['room_id']) ??
            _string(connectionPayload['room_id']),
        // Only the outer tool token authorizes recording; the connection token
        // is a media credential and is rejected by the recording service.
        toolToken: _string(outerPayload['tool_token']),
        chatToken: _string(outerPayload['chat_token']),
        fullToken: token,
      );
      if (credentials.isExpired) {
        throw const QriibMeetException.expiredMeetingLink();
      }
      return credentials;
    } on QriibMeetException {
      rethrow;
    } catch (_) {
      throw const QriibMeetException.invalidMeetingLink();
    }
  }

  String? _string(Object? value) =>
      value is String && value.isNotEmpty ? value : null;

  Map<String, dynamic> _payload(String token) {
    final parts = token.split('.');
    if (parts.length < 2 || parts[1].isEmpty) {
      throw const FormatException();
    }
    final decoded =
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
    final value = jsonDecode(decoded);
    if (value is! Map<String, dynamic>) throw const FormatException();
    return value;
  }
}
