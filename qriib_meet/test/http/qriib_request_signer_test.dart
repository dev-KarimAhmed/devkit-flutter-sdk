import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

void main() {
  test('signs a GET target including its query string', () {
    expect(
      QriibRequestSigner.sign(
        secretKey: 'secret',
        method: 'GET',
        requestTarget: '/api/v4/projects/get_project?project_id=p1',
      ),
      'vVik6amHyzqXppuiaCqryxFc6tps6I1eC51fozEWMEA=',
    );
  });

  test('normalizes CRLF and surrounding whitespace before a PUT signature', () {
    expect(
      QriibRequestSigner.sign(
        secretKey: 'secret',
        method: 'PUT',
        rawBody: ' \r\n{}\r\n ',
      ),
      'dzJZAsrKgS3CWXM6rNBGtzgXNyx3e42VtAJkdHRRbhM=',
    );
  });
}
