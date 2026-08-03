import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/src/engine/final_link_parser.dart';
import 'package:qriib_meet/src/meetings/qriib_meet_exception.dart';

void main() {
  final parser = FinalLinkParser();

  test('returns credentials from a non-expired final link', () {
    final credentials = parser.parse(_finalLink(expiry: _futureExpiry));

    expect(credentials.isExpired, isFalse);
    expect(credentials.connectionToken, isNotEmpty);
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

String _jwt(Map<String, Object> payload) =>
    '${_segment(<String, Object>{'alg': 'none'})}.${_segment(payload)}.';

String _segment(Map<String, Object> value) =>
    base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
