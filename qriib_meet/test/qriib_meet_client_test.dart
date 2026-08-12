import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

void main() {
  test('creates a project-scoped client with Qriib resources', () {
    final client = QriibMeetClient.withProjectCredentials(
      apiKey: 'test-api-key',
      secretKey: 'test-secret-key',
      baseUrl: 'https://api.example.test',
    );
    addTearDown(client.close);

    expect(client.rooms, isA<QriibRooms>());
    expect(client.analytics, isA<QriibAnalytics>());
    expect(client.projects, isA<QriibProjects>());
    expect(client.recordings, isA<QriibRecordings>());
  });

  test('accepts both organization and project credentials', () {
    final client = QriibMeetClient.withCredentials(
      organization: const QriibOrganizationCredentials(
        apiKey: 'organization-key',
        secretKey: 'organization-secret',
      ),
      project: const QriibProjectCredentials(
        apiKey: 'project-key',
        secretKey: 'project-secret',
      ),
    );
    addTearDown(client.close);

    expect(client.projects, isA<QriibProjects>());
  });
}
