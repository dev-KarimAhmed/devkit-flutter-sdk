import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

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

  test('public library exports organization credentials and API errors', () {
    const credentials = VCloudOrganizationCredentials(
      apiKey: 'test-api-key',
      secretKey: 'test-secret-key',
    );
    final error = VCloudError('Request rejected');

    expect(credentials.apiKey, 'test-api-key');
    expect(error.message, 'Request rejected');
  });

  test('creates a project-scoped client without exposing Dio', () {
    final client = QriibMeetClient.withProjectCredentials(
      apiKey: 'test-api-key',
      secretKey: 'test-secret-key',
      baseUrl: 'https://api.example.test',
    );
    addTearDown(client.close);

    expect(client.rooms, isA<QriibRooms>());
  });
}
