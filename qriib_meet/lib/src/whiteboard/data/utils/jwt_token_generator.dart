import 'dart:convert';
import 'package:crypto/crypto.dart';

import '../../qriib_whiteboard_config.dart';
import '../models/whiteboard_token_request.dart';

/// Generates JWT tokens locally for whiteboard authentication using HS256.
class JwtTokenGenerator {
  /// Generate JWT token from token request
  /// Algorithm: HS256
  /// Expiration: 4 hours from now
  static String generateToken(
    WhiteboardTokenRequest request, {
    String? jwtSecret,
  }) {
    final secret = jwtSecret ?? QriibWhiteboardConfig.defaultWhiteboardJwtSecret;

    // Calculate expiration (4 hours from now)
    final now = DateTime.now();
    final exp =
        now.add(const Duration(hours: 4)).millisecondsSinceEpoch ~/ 1000;

    // Create payload
    final payload = {
      'roomId': request.roomId,
      'identity': request.identity,
      'name': request.name,
      'color': request.color,
      'canEdit': request.canEdit,
      'theme': request.theme,
      'lang': request.lang,
      'exp': exp,
    };

    // Create header
    final header = {
      'alg': 'HS256',
      'typ': 'JWT',
    };

    // Encode header and payload
    final encodedHeader = _base64UrlEncode(jsonEncode(header));
    final encodedPayload = _base64UrlEncode(jsonEncode(payload));

    // Create signature
    final signature = _createSignature(
      '$encodedHeader.$encodedPayload',
      secret,
    );

    // Combine to create JWT
    return '$encodedHeader.$encodedPayload.$signature';
  }

  /// Base64URL encode (without padding)
  static String _base64UrlEncode(String input) {
    return base64Encode(utf8.encode(input))
        .replaceAll('+', '-')
        .replaceAll('/', '_')
        .replaceAll('=', '');
  }

  /// Create HMAC SHA256 signature
  static String _createSignature(String data, String secret) {
    final key = utf8.encode(secret);
    final bytes = utf8.encode(data);
    final hmac = Hmac(sha256, key);
    final digest = hmac.convert(bytes);
    return _base64UrlEncodeFromBytes(digest.bytes);
  }

  /// Base64URL encode from bytes (without padding)
  static String _base64UrlEncodeFromBytes(List<int> bytes) {
    return base64Encode(bytes)
        .replaceAll('+', '-')
        .replaceAll('/', '_')
        .replaceAll('=', '');
  }
}
