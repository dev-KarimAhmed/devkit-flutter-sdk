import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

void main() {
  test('creates a project-scoped Qriib client without exposing Dio', () {
    final client = QriibMeetClient.withProjectCredentials(
      apiKey: 'test-api-key',
      secretKey: 'test-secret-key',
      enableNetworkLogging: false,
    );
    addTearDown(client.close);

    expect(client.rooms, isA<QriibRooms>());
  });

  test('requires at least one credential scope', () {
    expect(() => QriibMeetClient.withCredentials(), throwsArgumentError);
  });

  test('public library exports Qriib organization credentials and API errors',
      () {
    const credentials = QriibOrganizationCredentials(
      apiKey: 'test-api-key',
      secretKey: 'test-secret-key',
    );
    const error = QriibApiException('Request rejected');

    expect(credentials.apiKey, 'test-api-key');
    expect(error.message, 'Request rejected');
  });

  test('public barrel does not export media engine implementation libraries',
      () {
    final barrel = File('lib/qriib_wiisaal.dart').readAsStringSync();

    expect(barrel, isNot(contains('qriibkit')));
    expect(barrel, isNot(contains('flutter_webrtc')));
    expect(barrel, isNot(contains('livekit')));
  });
}
