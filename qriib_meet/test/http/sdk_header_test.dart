import 'dart:io';
import 'package:qriib_meet/src/whiteboard/data/datasources/whiteboard_remote_datasource.dart';
import '../support/recording_test_adapter.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:qriib_meet/src/http/qriib_api_transport.dart';
import 'package:qriib_meet/src/http/qriib_sdk_version.dart';

void main() {
  test('whiteboard configuration requests identify the SDK', () async {
    final adapter = RecordingTestAdapter(
        (_) => recorderResponse(200, body: '{"success":true}'));
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(dio.close);
    final source = WhiteboardRemoteDataSource(
        configDio: dio,
        config: const QriibWhiteboardConfig(
            apiUrl: 'https://whiteboard.example.test',
            apiKey: 'test-key',
            jwtSecret: 'test-secret'));
    await source.updateConfig(WhiteboardConfigUpdateRequest(
        roomId: 'room', config: WhiteboardConfig(canEdit: false)));
    expect(adapter.requests.single.headers['X-Qriib-SDK'], qriibSdkHeader);
    expect(adapter.requests.single.headers['X-API-Key'], 'test-key');
    expect(adapter.requests.single.uri.path, '/api/config-update');
  });

  test('SDK header matches the package version', () {
    final version = RegExp(r'^version: (.+)$', multiLine: true)
        .firstMatch(File('pubspec.yaml').readAsStringSync())!
        .group(1)!;
    expect(qriibSdkHeader, 'qriib_meet-flutter/$version');
  });
  for (final method in ['GET', 'DELETE', 'POST', 'PUT', 'PATCH']) {
    for (final signed in [true, false]) {
      test('$method signed=$signed identifies the SDK', () async {
        RequestOptions? captured;
        final dio = Dio()
          ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
            captured = options;
            handler.resolve(
                Response(requestOptions: options, data: {}, statusCode: 200));
          }));
        final transport = QriibApiTransport(
            dio: dio,
            project: const QriibProjectCredentials(
                apiKey: 'key', secretKey: 'secret'));
        addTearDown(transport.close);
        await transport.request(
            scope: QriibCredentialScope.project,
            method: method,
            path: '/probe',
            signed: signed);
        expect(captured!.headers['X-Qriib-SDK'], qriibSdkHeader);
        expect(captured!.headers['key'], 'key');
        expect(captured!.headers.containsKey('hash-signature'), signed);
      });
    }
  }
}
