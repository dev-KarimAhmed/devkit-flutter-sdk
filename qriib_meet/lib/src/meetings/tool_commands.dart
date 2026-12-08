import 'dart:convert';
import 'dart:typed_data';

/// Encodes the reference meet_common_api.proto request, including its frame ID.
/// Field numbers are protocol identifiers, never user-supplied JSON keys.
Uint8List encodeToolCommand(int frame, Map<int, Object> fields) {
  final bytes = <int>[frame];
  void varint(int value) {
    while (value >= 128) {
      bytes.add((value & 127) | 128);
      value >>= 7;
    }
    bytes.add(value);
  }

  for (final entry in fields.entries) {
    final value = entry.value;
    if (value is String) {
      if (value.isEmpty) continue;
      final encoded = utf8.encode(value);
      varint(entry.key << 3 | 2);
      varint(encoded.length);
      bytes.addAll(encoded);
    } else if (value is bool || value is int) {
      final number = value is bool ? (value ? 1 : 0) : value as int;
      if (number == 0) continue;
      if (number < 0) throw ArgumentError('Negative protocol enum');
      varint(entry.key << 3);
      varint(number);
    } else {
      throw ArgumentError('Unsupported protocol field');
    }
  }
  return Uint8List.fromList(bytes);
}
