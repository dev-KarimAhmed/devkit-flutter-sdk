import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

void main() {
  test('API exception retains service context', () {
    const error = QriibValidationException(
      'Client room ID already exists',
      statusCode: 400,
      response: {'status': false},
    );

    expect(error.message, 'Client room ID already exists');
    expect(error.statusCode, 400);
    expect(error.response, {'status': false});
  });
}
