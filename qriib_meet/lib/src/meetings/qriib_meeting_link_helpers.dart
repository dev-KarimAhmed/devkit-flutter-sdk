import 'dart:math';

final _clientRoomIdRandom = Random.secure();

/// Generates a UUID v4-style client room id for create-room requests.
String newClientRoomId() {
  final bytes = List<int>.generate(
    16,
    (_) => _clientRoomIdRandom.nextInt(256),
  );
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
      '${hex.substring(20)}';
}

/// Reads a `final_link` from a room/meeting API response.
///
/// Room APIs may return `final_link` directly or wrap the values inside a
/// `data` envelope. Returns null when no usable, non-empty link is present.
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
