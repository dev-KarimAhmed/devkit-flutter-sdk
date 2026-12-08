import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/src/engine/final_link_parser.dart';
import 'package:qriib_wiisaal/src/meetings/qriib_meet_exception.dart';

void main() {
  final parser = FinalLinkParser();

  test('returns credentials from a non-expired final link', () {
    final credentials = parser.parse(_finalLink(expiry: _futureExpiry));

    expect(credentials.isExpired, isFalse);
    expect(credentials.connectionToken, isNotEmpty);
    expect(credentials.roomId, isNull);
    expect(credentials.toolToken, isNull);
  });

  test('reads recording credentials without exposing them in errors', () {
    final link = _recordingFinalLink(expiry: _futureExpiry);
    final credentials = parser.parse(link);

    expect(credentials.fullToken, Uri.parse(link).queryParameters['token']);
    expect(credentials.roomId, 'room-1');
    expect(credentials.toolToken, 'recording-token');
  });

  test('rejects an expired connection token without echoing it', () {
    expect(
      () => parser.parse(_finalLink(expiry: _pastExpiry)),
      throwsA(
        isA<QriibMeetException>().having(
          (error) => error.message,
          'message',
          isNot(contains('eyJ')),
        ),
      ),
    );
  });

  test('rejects a final link without a token parameter', () {
    expect(
      () => parser.parse('https://example.invalid/login'),
      throwsA(isA<QriibMeetException>()),
    );
  });

  test('reports clear error when an invitation link is passed instead of final_link', () {
    expect(
      () => parser.parse('https://example.invalid/rooms/invite?role=attendee'),
      throwsA(
        isA<QriibMeetException>().having(
          (e) => e.message,
          'message',
          contains('invitation link instead of a final_link'),
        ),
      ),
    );
  });

  test('accepts livekit_token as fallback to livkit_token', () {
    final connectionToken = _jwt(<String, Object>{'exp': _futureExpiry});
    final outer = _jwt(<String, Object>{'livekit_token': connectionToken});
    final credentials = parser.parse('https://example.invalid/login?token=$outer');
    expect(credentials.connectionToken, connectionToken);
  });
}

int get _futureExpiry =>
    DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000;
int get _pastExpiry =>
    DateTime.now().subtract(const Duration(hours: 1)).millisecondsSinceEpoch ~/
    1000;

String _finalLink({required int expiry}) {
  final connectionToken = _jwt(<String, Object>{'exp': expiry});
  final outer = _jwt(<String, Object>{'livkit_token': connectionToken});
  return 'https://example.invalid/login?token=$outer';
}

String _recordingFinalLink({required int expiry}) {
  final connectionToken = _jwt(<String, Object>{
    'exp': expiry,
    'room_id': 'room-1',
  });
  final outer = _jwt(<String, Object>{
    'livkit_token': connectionToken,
    'tool_token': 'recording-token',
  });
  return 'https://example.invalid/login?token=$outer';
}

String _jwt(Map<String, Object> payload) =>
    '${_segment(<String, Object>{'alg': 'none'})}.${_segment(payload)}.';

String _segment(Map<String, Object> value) =>
    base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
