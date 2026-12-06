import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

void main() {
  for (final projectFactory in [true, false]) {
    final name = projectFactory ? 'withProjectCredentials' : 'withCredentials';
    QriibMeetClient create({String? recorderBaseUrl}) => projectFactory
        ? QriibMeetClient.withProjectCredentials(
            apiKey: 'key',
            secretKey: 'secret',
            recorderBaseUrl: recorderBaseUrl,
            enableNetworkLogging: false,
          )
        : QriibMeetClient.withCredentials(
            project: const QriibProjectCredentials(
                apiKey: 'key', secretKey: 'secret'),
            recorderBaseUrl: recorderBaseUrl,
            enableNetworkLogging: false,
          );

    group(name, () {
      for (final root in [
        '',
        'http://recorder.example.test',
        '/relative',
        'https://user:password@example.test',
        'https://example.test?token=x',
        'https://example.test#fragment'
      ]) {
        test('forwards invalid recorder root $root to validation', () {
          expect(() => create(recorderBaseUrl: root), throwsArgumentError);
        });
      }

      for (final configured in [true, false]) {
        for (final start in [true, false]) {
          test(
              '${start ? 'start' : 'stop'} ${configured ? 'uses configured recorder' : 'requires configuration'} without IO',
              () async {
            final client = create(
                recorderBaseUrl:
                    configured ? 'https://recorder.example.test/api/' : null);
            addTearDown(client.close);
            // Blank ID proves that the configured transport is reached without
            // issuing a request through the factories' private Dio instances.
            final Future<void> result = start
                ? client.recordings
                    .startRecording(meetingId: '', toolToken: 'token')
                : client.recordings
                    .stopRecording(meetingId: '', toolToken: 'token');
            await expectLater(
                result,
                throwsA(configured
                    ? isA<QriibValidationException>().having((e) => e.message,
                        'ID validation', contains('meeting ID'))
                    : isA<QriibApiException>().having((e) => e.message,
                        'configuration hint', contains('recorderBaseUrl'))));
          });
        }
      }
    });
  }

  test('organization-only factory also configures recorder independently',
      () async {
    final client = QriibMeetClient.withCredentials(
      organization: const QriibOrganizationCredentials(
          apiKey: 'org', secretKey: 'secret'),
      recorderBaseUrl: 'https://recorder.example.test',
      enableNetworkLogging: false,
    );
    addTearDown(client.close);
    await expectLater(
      client.recordings
          .startRecording(meetingId: 'meeting', toolToken: 'Bearer invalid'),
      throwsA(isA<QriibValidationException>()),
    );
    await expectLater(
      client.recordings
          .stopRecording(meetingId: 'meeting', toolToken: 'Bearer invalid'),
      throwsA(isA<QriibValidationException>()),
    );
  });
}
