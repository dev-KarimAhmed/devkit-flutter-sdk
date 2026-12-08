import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';
import 'package:qriib_wiisaal/src/http/qriib_api_transport.dart';

void main() {
  test('sends project key and signature for exact POST JSON', () async {
    RequestOptions? captured;
    final transport = _transport((options, handler) {
      captured = options;
      handler.resolve(Response<dynamic>(
        requestOptions: options,
        statusCode: 200,
        data: <String, dynamic>{'status': true},
      ));
    });

    await transport.request(
      scope: QriibCredentialScope.project,
      method: 'POST',
      path: '/rooms/end_room',
      data: {'room_id': 'room-1'},
    );

    expect(captured!.headers['key'], 'project-key');
    expect(captured!.headers['X-Qriib-SDK'], 'qriib_meet-flutter/1.0.0');
    expect(captured!.headers['hash-signature'], isNotEmpty);
    expect(captured!.data, jsonEncode({'room_id': 'room-1'}));
  });

  test('uses organization credentials for organization scope', () async {
    RequestOptions? captured;
    final transport = _transport((options, handler) {
      captured = options;
      handler.resolve(Response<dynamic>(
        requestOptions: options,
        statusCode: 200,
        data: <String, dynamic>{},
      ));
    });

    await transport.request(
      scope: QriibCredentialScope.organization,
      method: 'GET',
      path: '/projects/get_projects',
    );

    expect(captured!.headers['key'], 'organization-key');
  });

  for (final entry in <int, Type>{
    400: QriibValidationException,
    401: QriibAuthenticationException,
    404: QriibNotFoundException,
    429: QriibRateLimitException,
  }.entries) {
    test('maps ${entry.key} to ${entry.value}', () async {
      final transport = _transport((options, handler) {
        handler.resolve(Response<dynamic>(
          requestOptions: options,
          statusCode: entry.key,
          data: {'message': 'Service message'},
        ));
      });

      expect(
        () => transport.request(
          scope: QriibCredentialScope.project,
          method: 'GET',
          path: '/rooms/room_status',
        ),
        throwsA(isA<QriibApiException>().having(
          (error) => error.statusCode,
          'status code',
          entry.key,
        )),
      );
    });
  }
}

QriibApiTransport _transport(
  void Function(RequestOptions options, RequestInterceptorHandler handler)
      onRequest,
) {
  final dio = Dio()
    ..interceptors.add(InterceptorsWrapper(onRequest: onRequest));
  return QriibApiTransport(
    dio: dio,
    project: const QriibProjectCredentials(
      apiKey: 'project-key',
      secretKey: 'project-secret',
    ),
    organization: const QriibOrganizationCredentials(
      apiKey: 'organization-key',
      secretKey: 'organization-secret',
    ),
  );
}
