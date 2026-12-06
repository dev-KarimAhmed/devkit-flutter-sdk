import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:qriib_meet/src/http/qriib_api_transport.dart';
import 'package:qriib_meet/src/http/qriib_recorder_transport.dart';

import '../support/recording_test_adapter.dart';

void main() {
  late RecordingTestAdapter managementAdapter;
  late QriibApiTransport management;

  setUp(() {
    managementAdapter = RecordingTestAdapter(
      (_) => recorderResponse(200, body: '{"records":[]}'),
    );
    management = QriibApiTransport(
      dio: Dio()..httpClientAdapter = managementAdapter,
      baseUrl: 'https://management.example.test',
      project: const QriibProjectCredentials(
        apiKey: 'project-key',
        secretKey: 'project-secret',
      ),
    );
    addTearDown(management.close);
  });

  for (final action in ['start', 'stop']) {
    test(
        '$action without optional recorder gives configuration error before IO',
        () async {
      final recordings = QriibRecordings(management);
      final result = action == 'start'
          ? recordings.startRecording(meetingId: 'meeting', toolToken: 'token')
          : recordings.stopRecording(meetingId: 'meeting', toolToken: 'token');
      await expectLater(
          result,
          throwsA(isA<QriibApiException>()
              .having((e) => e.message, 'configuration hint',
                  contains('recorderBaseUrl'))
              .having((e) => e.statusCode, 'no HTTP status', isNull)));
      expect(managementAdapter.requests, isEmpty);
    });
  }

  test('delegates controls separately and leaves all V4 signed reads unchanged',
      () async {
    final recorderAdapter = RecordingTestAdapter((_) => recorderResponse(202));
    final recorder = QriibRecorderTransport(
      baseUrl: 'https://recorder.example.test/api',
      dio: Dio()..httpClientAdapter = recorderAdapter,
    );
    addTearDown(recorder.close);
    final recordings = QriibRecordings(management, recorder: recorder);

    final Future<void> start = recordings.startRecording(
      meetingId: 'recorder-meeting',
      toolToken: 'start-token',
    );
    await start;
    expect(await recordings.getRecord(roomId: 'room 1'), {'records': []});
    final Future<void> stop = recordings.stopRecording(
      meetingId: 'recorder-meeting',
      toolToken: 'stop-token',
    );
    await stop;
    expect(await recordings.getRecordingLink(recordingId: 'recording-1'),
        {'records': []});
    expect(
        await recordings.getRecords(projectId: 'project 1'), {'records': []});

    expect(recorderAdapter.requests.map((r) => r.uri.toString()), [
      'https://recorder.example.test/api/recorder/start',
      'https://recorder.example.test/api/recorder/stop',
    ]);
    for (var i = 0; i < 2; i++) {
      final request = recorderAdapter.requests[i];
      expect(request.headers['Authorization'],
          'Bearer ${i == 0 ? 'start' : 'stop'}-token');
      expect(jsonDecode(recorderAdapter.bodies[i]), {
        'meetingId': 'recorder-meeting',
        if (i == 0) 'layout': 'speaker',
      });
      expect(request.headers.containsKey('key'), isFalse);
      expect(request.headers.containsKey('hash-signature'), isFalse);
    }
    final targets = [
      '/api/v4/recordings/get_record?room_id=room+1',
      '/api/v4/recordings/get_recording_link/recording-1',
      '/api/v4/recordings/get_records?project_id=project+1',
    ];
    expect(managementAdapter.requests, hasLength(targets.length));
    for (var i = 0; i < targets.length; i++) {
      final request = managementAdapter.requests[i];
      expect(request.uri.toString(),
          'https://management.example.test${targets[i]}');
      expect(request.method, 'GET');
      expect(request.data, isNull);
      expect(request.headers['key'], 'project-key');
      expect(
          request.headers['hash-signature'],
          base64Encode(
            Hmac(sha256, utf8.encode('project-secret'))
                .convert(utf8.encode(targets[i]))
                .bytes,
          ));
      expect(request.headers.containsKey('Authorization'), isFalse);
    }
  });
}
