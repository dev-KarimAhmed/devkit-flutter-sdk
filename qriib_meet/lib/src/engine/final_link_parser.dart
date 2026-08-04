import 'dart:convert';

import '../meetings/qriib_meet_exception.dart';

/// Credentials expected by the embedded meeting tool.
class ToolMeetingCredentials {
  const ToolMeetingCredentials({
    required this.fullToken,
    required this.toolToken,
    required this.liveKitToken,
    required this.chatToken,
  });

  final String fullToken;
  final String toolToken;
  final String liveKitToken;
  final String chatToken;
}

/// Extracts meeting-tool credentials from a V.cloud final link.
class FinalLinkParser {
  const FinalLinkParser();

  ToolMeetingCredentials parseForTool(String finalLink) {
    final fullToken = _fullToken(finalLink);
    try {
      final payload = _payload(fullToken);
      return ToolMeetingCredentials(
        fullToken: fullToken,
        toolToken: payload['tool_token'] as String? ?? '',
        liveKitToken: payload['livkit_token'] as String? ?? '',
        chatToken: payload['chat_token'] as String? ?? '',
      );
    } catch (_) {
      return ToolMeetingCredentials(
        fullToken: fullToken,
        toolToken: '',
        liveKitToken: '',
        chatToken: '',
      );
    }
  }

  String _fullToken(String finalLink) {
    try {
      final token = Uri.parse(finalLink).queryParameters['token']?.trim();
      if (token == null || token.isEmpty) {
        throw const QriibMeetException.invalidMeetingLink();
      }
      return token;
    } on QriibMeetException {
      rethrow;
    } catch (_) {
      throw const QriibMeetException.invalidMeetingLink();
    }
  }

  Map<String, dynamic> _payload(String token) {
    final parts = token.split('.');
    if (parts.length < 2 || parts[1].isEmpty) throw const FormatException();
    final decoded =
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
    final value = jsonDecode(decoded);
    if (value is! Map<String, dynamic>) throw const FormatException();
    return value;
  }
}
