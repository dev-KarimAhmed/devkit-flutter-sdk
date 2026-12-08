import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Creates the HMAC signatures required by Qriib V4 endpoints.
class QriibRequestSigner {
  const QriibRequestSigner._();

  static String sign({
    required String secretKey,
    required String method,
    required String requestTarget,
    String? rawBody,
  }) {
    final isRead =
        method.toUpperCase() == 'GET' || method.toUpperCase() == 'DELETE';
    final payload = isRead ? requestTarget : rawBody ?? '';
    final digest =
        Hmac(sha256, utf8.encode(secretKey)).convert(utf8.encode(payload));
    return base64Encode(digest.bytes);
  }
}
