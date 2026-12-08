import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/src/http/qriib_request_signer.dart';

void main() {
  test('signs the exact V4 GET request target including query', () {
    expect(
      QriibRequestSigner.sign(
        secretKey: 'test-secret',
        method: 'GET',
        requestTarget: '/api/v4/rooms/room_status?room_id=room-1',
      ),
      'hEwFokUTVTeT22W8lnEeohPBh2qRPVNxrTOZjG+6eYw=',
    );
  });
}
