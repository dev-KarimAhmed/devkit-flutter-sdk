import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:qriib_meet/src/http/qriib_api_transport.dart';

void main() {
  test('uses a normalized API root and a key-only request', () async {
    final captured = await _capture((transport) {
      return transport.request(
        scope: QriibCredentialScope.project,
        method: 'GET',
        path: '/analytics/get_analytics',
        queryParameters: const {'room_id': 'room 1'},
        signed: false,
      );
    });

    expect(captured.uri.path, '/api/v4/analytics/get_analytics');
    expect(captured.uri.queryParameters['room_id'], 'room 1');
    expect(captured.headers['key'], 'project-key');
    expect(captured.headers.containsKey('hash-signature'), isFalse);
  });

  test('serializes and signs an empty JSON PUT body', () async {
    final captured = await _capture((transport) {
      return transport.request(
        scope: QriibCredentialScope.project,
        method: 'PUT',
        path: '/projects/update_project/project-1',
        data: const <String, dynamic>{},
      );
    });

    expect(captured.data, '{}');
    expect(captured.headers['content-type'], contains('application/json'));
    expect(captured.headers['hash-signature'], isNotEmpty);
  });

  test('uses the API message instead of Dio text for an error response',
      () async {
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 409,
              data: const {'message': 'Client room ID already exists'},
            ),
          ),
        ),
      );
    final transport = QriibApiTransport(
      dio: dio,
      baseUrl: 'https://api.example.test',
      project: const QriibProjectCredentials(
        apiKey: 'project-key',
        secretKey: 'project-secret',
      ),
    );

    await expectLater(
      transport.request(
        scope: QriibCredentialScope.project,
        method: 'GET',
        path: '/recordings/get_record',
        queryParameters: const {'room_id': 'room-1'},
        signed: false,
      ),
      throwsA(
        isA<QriibApiException>()
            .having((error) => error.message, 'message',
                'Client room ID already exists')
            .having((error) => error.statusCode, 'status code', 409),
      ),
    );
  });
}

Future<RequestOptions> _capture(
  Future<Map<String, dynamic>> Function(QriibApiTransport transport) request,
) async {
  RequestOptions? captured;
  final dio = Dio()
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          captured = options;
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: jsonDecode('{}'),
            ),
          );
        },
      ),
    );
  final transport = QriibApiTransport(
    dio: dio,
    baseUrl: 'https://api.example.test',
    project: const QriibProjectCredentials(
      apiKey: 'project-key',
      secretKey: 'project-secret',
    ),
  );

  await request(transport);
  return captured!;
}
