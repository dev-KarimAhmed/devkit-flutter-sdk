import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Generates the `hash-signature` value required by signed Qriib V4 calls.
class QriibRequestSigner {
  const QriibRequestSigner._();

  /// Signs a request target for GET/DELETE or its exact JSON body otherwise.
  static String sign({
    required String secretKey,
    required String method,
    String? requestTarget,
    String? rawBody,
  }) {
    final isRead = switch (method.toUpperCase()) {
      'GET' || 'DELETE' => true,
      _ => false,
    };
    final source = isRead ? requestTarget : rawBody;
    if (source == null) {
      throw ArgumentError(
        isRead
            ? 'requestTarget is required for ${method.toUpperCase()}.'
            : 'rawBody is required for ${method.toUpperCase()}.',
      );
    }
    final normalized = source.replaceAll('\r\n', '\n').trim();
    return base64Encode(
      Hmac(sha256, utf8.encode(secretKey))
          .convert(utf8.encode(normalized))
          .bytes,
    );
  }
}
