import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/src/engine/final_link_parser.dart';

void main() {
  const parser = FinalLinkParser();

  test('extracts full and nested tool credentials from a final link', () {
    final outer = _jwt(<String, Object>{
      'tool_token': 'tool-token',
      'livkit_token': 'livekit-token',
      'chat_token': 'chat-token',
    });
    final credentials = parser.parseForTool(
      'https://example.invalid/login?token=$outer',
    );

    expect(credentials.fullToken, outer);
    expect(credentials.toolToken, 'tool-token');
    expect(credentials.liveKitToken, 'livekit-token');
    expect(credentials.chatToken, 'chat-token');
  });

  test('returns empty nested credentials for a malformed JWT token', () {
    final credentials = parser.parseForTool(
      'https://example.invalid/login?token=not-a-jwt',
    );

    expect(credentials.fullToken, 'not-a-jwt');
    expect(credentials.toolToken, isEmpty);
    expect(credentials.liveKitToken, isEmpty);
    expect(credentials.chatToken, isEmpty);
  });
}

String _jwt(Map<String, Object> payload) =>
    '${_segment(<String, Object>{'alg': 'none'})}.${_segment(payload)}.';

String _segment(Map<String, Object> value) =>
    base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
