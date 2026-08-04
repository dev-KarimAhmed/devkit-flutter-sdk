import 'package:flutter_test/flutter_test.dart';
import 'package:v4_simple_testapp/meeting_error_message.dart';

void main() {
  test('uses the API message from a rejected room response', () {
    expect(
      messageFromRoomResponse(<String, dynamic>{
        'message': 'Client room ID already exists',
        'status': false,
      }),
      'Client room ID already exists',
    );
  });

  test('uses the API error message from an SDK response body', () {
    expect(
      messageFromResponseBody(<String, dynamic>{
        'message': 'Project is inactive',
      }),
      'Project is inactive',
    );
  });
}
