import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:vcloud/vcloud.dart';

void main() {
  test('client exposes the supplied V.cloud rooms resource', () {
    final vcloud = VCloudClient(
      project: const VCloudProjectCredentials(
        apiKey: 'test-api-key',
        secretKey: 'test-secret-key',
      ),
    );
    addTearDown(vcloud.close);

    final client = QriibMeetClient(vcloud);

    expect(identical(client.rooms.delegate, vcloud.rooms), isTrue);
  });
}
