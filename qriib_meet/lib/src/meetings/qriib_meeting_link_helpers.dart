import 'dart:math';

final _clientRoomIdRandom = Random.secure();

/// Generates a random UUID v4-style client room ID for create-room requests.
///
/// Uses secure random bytes with version and variant bits set and returns a
/// lowercase hyphenated string. This creates a local identifier only; it neither
/// creates or reserves a room nor checks the server for an existing identifier,
/// and does not guarantee uniqueness across calls or clients.
String newClientRoomId() {
  final bytes = List<int>.generate(
    16,
    (_) => _clientRoomIdRandom.nextInt(256),
  );
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex =
      bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
      '${hex.substring(20)}';
}

/// Extracts a trimmed, non-empty `final_link` from a room API response.
///
/// Room APIs may return `final_link` directly or wrap the values inside a
/// `data` envelope. A map-valued `data` takes precedence over the outer map;
/// there is no fallback to the outer `final_link` in that case. Otherwise the
/// outer map is inspected. Returns a trimmed string, or null for absent,
/// non-string, or whitespace-only values.
///
/// This does not validate a URL, token, expiry, or signature. A nested `data`
/// map must have string keys; incompatible keys can fail the map conversion.
String? finalLinkFromResponse(Map<String, dynamic> response) {
  final payload = response['data'] is Map
      ? Map<String, dynamic>.from(response['data'] as Map)
      : response;
  final finalLink = payload['final_link'];
  if (finalLink is String && finalLink.trim().isNotEmpty) {
    return finalLink.trim();
  }
  return null;
}
