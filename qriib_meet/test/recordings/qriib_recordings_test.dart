import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

void main() {
  test('sends start layout and token-only stop with the meeting token',
      () async {
    final requests = <RequestOptions>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            handler.resolve(Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: <String, dynamic>{'ok': true},
            ));
          },
        ),
      );
    final recordings = QriibRecordings(
      baseUrl: 'https://vcloud.example/qriib/api/v4',
      apiKey: 'api-key-1',
      secretKey: 'secret-1',
      dio: dio,
    );

    await recordings.start(
      roomId: 'room / 1',
      toolToken: 'short-lived-token',
      layout: QriibRecordingLayout.gallery,
    );
    await recordings.stop(
      roomId: 'room / 1',
      toolToken: 'short-lived-token',
    );

    expect(
      requests.map((request) => request.uri.path),
      <String>[
        '/qriib/api/v5/rooms/room%20%2F%201/recordings/start',
        '/qriib/api/v5/rooms/room%20%2F%201/recordings/stop',
      ],
    );
    expect(jsonDecode(requests.first.data as String), <String, dynamic>{
      'tool_token': 'short-lived-token',
      'layout': 'gallery',
    });
    expect(jsonDecode(requests.last.data as String), <String, dynamic>{
      'tool_token': 'short-lived-token',
    });
  });

  test('signs each request with DK-HMAC-V5-1 like the Postman script',
      () async {
    final requests = <RequestOptions>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            handler.resolve(Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: <String, dynamic>{'ok': true},
            ));
          },
        ),
      );
    final recordings = QriibRecordings(
      baseUrl: 'https://vcloud.example/api/v4',
      apiKey: 'api-key-1',
      secretKey: 'secret-1',
      dio: dio,
    );

    await recordings.start(roomId: 'room-1', toolToken: 'short-lived-token');
    await recordings.start(roomId: 'room-1', toolToken: 'short-lived-token');

    final request = requests.first;
    final headers = request.headers;
    expect(headers['X-Qriib-SDK'], 'qriib_meet-flutter/1.0.0');
    final body = request.data as String;
    expect(headers['key'], 'api-key-1');
    expect(headers['api-key'], 'api-key-1');
    expect(headers['timestamp'], matches(RegExp(r'^\d{10}$')));
    expect(headers['Idempotency-Key'], isNotEmpty);
    expect(requests.last.headers['Idempotency-Key'],
        isNot(headers['Idempotency-Key']));

    // Recomputed independently from the Postman pre-request script.
    final canonical = [
      'DK-HMAC-V5-1',
      'POST',
      '/api/v5/rooms/room-1/recordings/start',
      headers['timestamp'],
      headers['Idempotency-Key'],
      body,
    ].join('\n');
    final expected = base64Encode(
      Hmac(sha256, utf8.encode('secret-1'))
          .convert(utf8.encode(canonical))
          .bytes,
    );
    expect(headers['hash-signature'], expected);
  });

  test('stop signs the exact token-only body and ignores legacy layout',
      () async {
    final requests = <RequestOptions>[];
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        requests.add(options);
        handler.resolve(Response<dynamic>(
          requestOptions: options,
          statusCode: 200,
          data: <String, dynamic>{'ok': true},
        ));
      }));
    final recordings = QriibRecordings(
      baseUrl: 'https://vcloud.example/api/v4',
      apiKey: 'api-key-1',
      secretKey: 'secret-1',
      dio: dio,
    );

    await recordings.stop(roomId: 'room-1', toolToken: 'short-lived-token');
    // Verify existing source callers can still pass the deprecated parameter.
    await recordings.stop(
      roomId: 'room-1',
      toolToken: 'short-lived-token',
      // ignore: deprecated_member_use_from_same_package
      layout: QriibRecordingLayout.gallery,
    );
    expect(requests.last.data, requests.first.data);
    expect(requests.first.data, '{"tool_token":"short-lived-token"}');
    final ids = <String>{};
    for (final request in requests) {
      final headers = request.headers;
      final id = headers['Idempotency-Key'] as String;
      expect(
          id,
          matches(RegExp(
              r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
      ids.add(id);
      expect(request.method, 'POST');
      expect(request.uri.path, '/api/v5/rooms/room-1/recordings/stop');
      expect(request.contentType, Headers.jsonContentType);
      expect(headers['key'], 'api-key-1');
      expect(headers['api-key'], 'api-key-1');
      expect(headers['timestamp'], matches(RegExp(r'^\d{10}$')));
      final canonical = [
        'DK-HMAC-V5-1',
        'POST',
        '/api/v5/rooms/room-1/recordings/stop',
        headers['timestamp'],
        id,
        request.data,
      ].join('\n');
      final expected = base64Encode(
        Hmac(sha256, utf8.encode('secret-1'))
            .convert(utf8.encode(canonical))
            .bytes,
      );
      expect(headers['hash-signature'], expected);
    }
    expect(ids, hasLength(2));
    recordings.close();
  });

  test('maps a stop transport failure to QriibApiException', () async {
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        handler.reject(DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          message: 'Connection unavailable',
        ));
      }));
    final recordings = QriibRecordings(
      baseUrl: 'https://vcloud.example/api/v4',
      apiKey: 'api-key-1',
      secretKey: 'secret-1',
      dio: dio,
    );
    await expectLater(
      recordings.stop(roomId: 'room-1', toolToken: 'short-lived-token'),
      throwsA(isA<QriibApiException>()
          .having((e) => e.statusCode, 'statusCode', isNull)
          .having((e) => e.message, 'message', 'Connection unavailable')),
    );
    recordings.close();
  });

  test('surfaces the server reason from the error envelope on 401', () async {
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.reject(
            DioException.badResponse(
              statusCode: 401,
              requestOptions: options,
              response: Response<dynamic>(
                requestOptions: options,
                statusCode: 401,
                data: <String, dynamic>{
                  'error': <String, dynamic>{
                    'code': 'TOOL_TOKEN_INVALID',
                    'message': 'The tool token has expired.',
                    'status': 401,
                  },
                },
              ),
            ),
          ),
        ),
      );
    final recordings = QriibRecordings(
      baseUrl: 'https://vcloud.example/api/v4',
      apiKey: 'api-key-1',
      secretKey: 'secret-1',
      dio: dio,
    );

    await expectLater(
      recordings.stop(roomId: 'room-1', toolToken: 'short-lived-token'),
      throwsA(
        isA<QriibApiException>()
            .having((e) => e.statusCode, 'statusCode', 401)
            .having((e) => e.message, 'message',
                'TOOL_TOKEN_INVALID: The tool token has expired.'),
      ),
    );
  });
}
