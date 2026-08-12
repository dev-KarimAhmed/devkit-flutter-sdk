import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:qriib_meet/src/http/qriib_api_transport.dart';

void main() {
  test('gets one record by room ID with a signed project request', () async {
    RequestOptions? captured;
    final recordings =
        QriibRecordings(_transport((options) => captured = options));

    await recordings.getRecord(roomId: 'room-1');

    expect(captured!.uri.path, '/api/v4/recordings/get_record');
    expect(captured!.uri.queryParameters['room_id'], 'room-1');
    expect(captured!.headers['hash-signature'], isNotEmpty);
  });

  test('gets a recording link by its path identifier', () async {
    RequestOptions? captured;
    final recordings =
        QriibRecordings(_transport((options) => captured = options));

    await recordings.getRecordingLink(recordingId: 'recording-1');

    expect(
      captured!.uri.path,
      '/api/v4/recordings/get_recording_link/recording-1',
    );
    expect(captured!.headers['hash-signature'], isNotEmpty);
  });

  test('gets records by project ID', () async {
    RequestOptions? captured;
    final recordings =
        QriibRecordings(_transport((options) => captured = options));

    await recordings.getRecords(projectId: 'project-1');

    expect(captured!.uri.path, '/api/v4/recordings/get_records');
    expect(captured!.uri.queryParameters['project_id'], 'project-1');
    expect(captured!.headers['hash-signature'], isNotEmpty);
  });
}

QriibApiTransport _transport(void Function(RequestOptions) capture) {
  final dio = Dio()
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          capture(options);
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: const <String, dynamic>{},
            ),
          );
        },
      ),
    );
  return QriibApiTransport(
    dio: dio,
    baseUrl: 'https://api.example.test',
    project: const QriibProjectCredentials(
      apiKey: 'project-key',
      secretKey: 'project-secret',
    ),
  );
}
