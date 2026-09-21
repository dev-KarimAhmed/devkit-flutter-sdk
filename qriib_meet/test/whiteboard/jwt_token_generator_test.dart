import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

void main() {
  group('JwtTokenGenerator', () {
    test('generates a valid HS256 JWT token with expected payload fields', () {
      final request = WhiteboardTokenRequest(
        roomId: 'room-abc-123',
        identity: 'user-789',
        name: 'John Doe',
        color: '#FF5733',
        canEdit: true,
        theme: 'dark',
        lang: 'ar',
      );

      final token = JwtTokenGenerator.generateToken(request);
      final parts = token.split('.');

      expect(parts.length, 3);

      // Verify Header
      final headerJson = utf8.decode(base64Url.decode(base64Url.normalize(parts[0])));
      final header = jsonDecode(headerJson) as Map<String, dynamic>;
      expect(header['alg'], 'HS256');
      expect(header['typ'], 'JWT');

      // Verify Payload
      final payloadJson = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final payload = jsonDecode(payloadJson) as Map<String, dynamic>;
      expect(payload['roomId'], 'room-abc-123');
      expect(payload['identity'], 'user-789');
      expect(payload['name'], 'John Doe');
      expect(payload['color'], '#FF5733');
      expect(payload['canEdit'], true);
      expect(payload['theme'], 'dark');
      expect(payload['lang'], 'ar');
      expect(payload['exp'], isNotNull);

      // Verify expiration is ~4 hours in the future
      final exp = payload['exp'] as int;
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      expect(exp, greaterThan(now + 3 * 3600));
      expect(exp, lessThanOrEqualTo(now + 4 * 3600 + 10));
    });

    test('supports custom secret', () {
      final request = WhiteboardTokenRequest(
        roomId: 'test-room',
        identity: 'test-user',
        name: 'Test',
        color: '#000000',
        canEdit: false,
        theme: 'light',
        lang: 'en',
      );

      final token1 = JwtTokenGenerator.generateToken(request, jwtSecret: 'secret-a');
      final token2 = JwtTokenGenerator.generateToken(request, jwtSecret: 'secret-b');

      final parts1 = token1.split('.');
      final parts2 = token2.split('.');

      // Payload and header match, signature differs
      expect(parts1[0], parts2[0]);
      expect(parts1[1], parts2[1]);
      expect(parts1[2], isNot(parts2[2]));
    });
  });
}
