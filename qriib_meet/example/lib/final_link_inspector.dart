import 'dart:convert';

/// What a `final_link` carries, described without exposing any token value.
class FinalLinkReport {
  const FinalLinkReport({
    required this.outerClaims,
    required this.connectionClaims,
    required this.toolToken,
    required this.toolTokenClaims,
    required this.roomId,
  });

  /// Claim names in the outer `?token=` JWT.
  final List<String> outerClaims;

  /// Claim names in the decoded `livkit_token`.
  final List<String> connectionClaims;

  /// The outer `tool_token`, or null when the link has none.
  final String? toolToken;

  /// Claim names in `tool_token` when it is itself a JWT.
  final List<String>? toolTokenClaims;

  /// `room_id` from the outer or connection payload.
  final String? roomId;

  /// A log-safe summary: claim names and presence only.
  Map<String, Object?> toLog() => {
        'outer claims': outerClaims,
        'livkit_token claims': connectionClaims,
        'tool_token present': toolToken != null,
        if (toolTokenClaims != null) 'tool_token claims': toolTokenClaims,
        'room_id present': roomId != null,
      };
}

/// Decodes [finalLink] the same way the SDK does (base64 only, no signature
/// check). Throws [FormatException] when the link is not a Qriib final link.
FinalLinkReport inspectFinalLink(String finalLink) {
  final token = Uri.parse(finalLink.trim()).queryParameters['token'];
  if (token == null || token.isEmpty) {
    throw const FormatException('The link has no ?token= parameter.');
  }
  final outer = _payload(token);
  final connectionToken = outer['livkit_token'];
  final connection = connectionToken is String && connectionToken.isNotEmpty
      ? _tryPayload(connectionToken) ?? const <String, dynamic>{}
      : const <String, dynamic>{};
  final toolToken = _string(outer['tool_token']);
  return FinalLinkReport(
    outerClaims: outer.keys.toList(),
    connectionClaims: connection.keys.toList(),
    toolToken: toolToken,
    toolTokenClaims:
        toolToken == null ? null : _tryPayload(toolToken)?.keys.toList(),
    roomId: _string(outer['room_id']) ?? _string(connection['room_id']),
  );
}

String? _string(Object? value) =>
    value is String && value.isNotEmpty ? value : null;

Map<String, dynamic>? _tryPayload(String token) {
  try {
    return _payload(token);
  } on FormatException {
    return null;
  }
}

Map<String, dynamic> _payload(String token) {
  final parts = token.split('.');
  if (parts.length < 2 || parts[1].isEmpty) {
    throw const FormatException('Not a JWT.');
  }
  final value = jsonDecode(
    utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
  );
  if (value is! Map<String, dynamic>) {
    throw const FormatException('JWT payload is not an object.');
  }
  return value;
}
