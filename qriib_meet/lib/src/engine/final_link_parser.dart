import 'dart:convert';

import '../meetings/qriib_meet_exception.dart';

class EngineJoinCredentials {
  const EngineJoinCredentials(this.connectionToken, this.expiresAt);

  final String connectionToken;
  final DateTime expiresAt;

  bool get isExpired => !expiresAt.isAfter(DateTime.now());
}

class FinalLinkParser {
  const FinalLinkParser();

  EngineJoinCredentials parse(String finalLink) {
    try {
      final token = Uri.parse(finalLink).queryParameters['token'];
      if (token == null || token.isEmpty) {
        throw const QriibMeetException.invalidMeetingLink();
      }
      final outerPayload = _payload(token);
      final connectionToken = outerPayload['livkit_token'];
      if (connectionToken is! String || connectionToken.isEmpty) {
        throw const QriibMeetException.invalidMeetingLink();
      }
      final expiry = _payload(connectionToken)['exp'];
      if (expiry is! num) throw const QriibMeetException.invalidMeetingLink();
      final credentials = EngineJoinCredentials(
        connectionToken,
        DateTime.fromMillisecondsSinceEpoch(expiry.toInt() * 1000),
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
