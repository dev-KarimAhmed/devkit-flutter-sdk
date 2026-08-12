import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

void main() {
  test('retains server status and response details', () {
    final error = QriibApiException(
      'Client room ID already exists',
      statusCode: 409,
      response: const {'message': 'Client room ID already exists'},
    );

    expect(error.message, 'Client room ID already exists');
    expect(error.statusCode, 409);
    expect(error.response, const {'message': 'Client room ID already exists'});
  });
}
