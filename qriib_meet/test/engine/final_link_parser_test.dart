import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/src/engine/final_link_parser.dart';
import 'package:qriib_meet/src/meetings/qriib_meeting_link_helpers.dart';

void main() {
  const parser = FinalLinkParser();

  group('finalLinkFromResponse', () {
    for (final wrapped in [false, true]) {
      group(wrapped ? 'data envelope' : 'top-level response', () {
        Map<String, dynamic> response(Map<String, dynamic> payload) =>
            wrapped ? {'data': payload} : payload;

        test('trims a non-empty string without requiring a URL', () {
          expect(finalLinkFromResponse(response({'final_link': ' \tlink\n'})),
              'link');
        });

        test('returns null when final_link is missing', () {
          expect(finalLinkFromResponse(response({})), isNull);
        });

        for (final value in <Object?>[null, '', ' \t\n', 42, false, [], {}]) {
          test('returns null for ${value.runtimeType} value "$value"', () {
            expect(
                finalLinkFromResponse(response({'final_link': value})), isNull);
          });
        }
      });
    }

    test('a data map takes precedence without falling back to top-level', () {
      for (final payload in <Map<String, dynamic>>[
        {},
        {'final_link': ''},
        {'final_link': 42},
      ]) {
        expect(finalLinkFromResponse({'final_link': 'outer', 'data': payload}),
            isNull);
      }
      expect(
          finalLinkFromResponse({
            'final_link': 'outer',
            'data': {'final_link': ' inner '},
          }),
          'inner');
    });

    test('non-map data leaves the top-level response in use', () {
      for (final data in <Object?>[null, 'ignored', 42, []]) {
        expect(finalLinkFromResponse({'final_link': ' outer ', 'data': data}),
            'outer');
      }
    });
  });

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
    expect(credentials.mediaToken, 'livekit-token');
    expect(credentials.chatToken, 'chat-token');
  });

  test('returns empty nested credentials for a malformed JWT token', () {
    final credentials = parser.parseForTool(
      'https://example.invalid/login?token=not-a-jwt',
    );

    expect(credentials.fullToken, 'not-a-jwt');
    expect(credentials.toolToken, isEmpty);
    expect(credentials.mediaToken, isEmpty);
    expect(credentials.chatToken, isEmpty);
  });
}

String _jwt(Map<String, Object> payload) =>
    '${_segment(<String, Object>{'alg': 'none'})}.${_segment(payload)}.';

String _segment(Map<String, Object> value) =>
    base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
