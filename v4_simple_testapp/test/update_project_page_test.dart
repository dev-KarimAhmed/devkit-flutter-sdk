import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wesal/qriib_wesal.dart';

void main() {
  test('creates a UUID-style client room ID for each create-room request', () {
    final first = newClientRoomId();
    final second = newClientRoomId();

    expect(
      first,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
    expect(second, isNot(first));
  });
}
