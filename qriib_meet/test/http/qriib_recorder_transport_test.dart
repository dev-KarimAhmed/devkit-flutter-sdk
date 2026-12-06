import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:qriib_meet/src/http/qriib_recorder_transport.dart';

import '../support/recording_test_adapter.dart';

const _token = 'private.tool-token_123~+/==';

void main() {
  for (final action in ['start', 'stop']) {
    group(action, () {
      late Dio dio;
      late RecordingTestAdapter adapter;
      late QriibRecorderTransport transport;

      setUp(() {
        adapter = RecordingTestAdapter((_) => recorderResponse(202));
        dio = Dio()..httpClientAdapter = adapter;
        transport = QriibRecorderTransport(
          baseUrl: 'https://recorder.example.test:8443/api///',
          dio: dio,
        );
        addTearDown(transport.close);
      });

      Future<void> command(
              {String id = 'meeting /?&1', String token = _token}) =>
          action == 'start'
              ? transport.startRecording(meetingId: id, toolToken: token)
              : transport.stopRecording(meetingId: id, toolToken: token);

      test('accepts empty 202 and sends exact bearer JSON command', () async {
        final Future<void> result = command();
        await result;
        final request = adapter.requests.single;
        expect(request.uri.toString(),
            'https://recorder.example.test:8443/api/recorder/$action');
        expect(request.method, 'POST');
        expect(request.queryParameters, isEmpty);
        expect(request.data, {
          'meetingId': 'meeting /?&1',
          if (action == 'start') 'layout': 'speaker',
        });
        expect(
            adapter.bodies.single,
            jsonEncode({
              'meetingId': 'meeting /?&1',
              if (action == 'start') 'layout': 'speaker',
            }));
        expect(adapter.bodies.single, isNot(contains(_token)));
        expect(request.headers['Authorization'], 'Bearer $_token');
        expect(request.headers['accept'], 'application/json');
        expect(request.headers['X-Qriib-SDK'], 'qriib_meet-flutter/0.2.1');
        expect(request.contentType, Headers.jsonContentType);
        expect(request.headers.containsKey('key'), isFalse);
        expect(request.headers.containsKey('hash-signature'), isFalse);
        expect(request.followRedirects, isFalse);
        expect(request.sendTimeout, const Duration(seconds: 60));
        expect(request.receiveTimeout, const Duration(seconds: 60));
        expect(request.uri.toString(), isNot(contains(_token)));
        expect(request.data, isNot(contains(_token)));
        expect(dio.options.headers.containsKey('Authorization'), isFalse);
      });

      for (final status in [202, 401, 429]) {
        test('ignores malformed JSON body and preserves HTTP $status',
            () async {
          dio.httpClientAdapter = adapter = RecordingTestAdapter(
            (_) => recorderResponse(status,
                body: '{"message":"Bearer $_token", malformed JSON'),
          );
          if (status == 202) {
            await command();
          } else {
            await expectLater(command(), throwsA(_safeError(status)));
          }
          expect(adapter.requests, hasLength(1));
          expect(adapter.requests.single.responseType, ResponseType.plain);
        });
      }

      for (final status in [
        200,
        201,
        204,
        301,
        302,
        307,
        308,
        400,
        401,
        403,
        404,
        409,
        422,
        429,
        500,
        503
      ]) {
        test('maps HTTP $status safely instead of accepting it', () async {
          dio.httpClientAdapter = adapter = RecordingTestAdapter(
            (_) => recorderResponse(status,
                body:
                    jsonEncode({'message': 'Bearer $_token', 'token': _token})),
          );
          await expectLater(command(), throwsA(_safeError(status)));
          expect(adapter.requests, hasLength(1));
        });
      }

      for (final type in [
        DioExceptionType.connectionError,
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.badCertificate,
        DioExceptionType.cancel,
        DioExceptionType.unknown,
      ]) {
        test('sanitizes ${type.name} including message and cause', () async {
          dio.httpClientAdapter = RecordingTestAdapter((request) {
            throw DioException(
              requestOptions: request,
              type: type,
              message: 'Authorization: Bearer $_token',
              error: StateError('secret $_token'),
            );
          });
          await expectLater(command(), throwsA(_safeError(null)));
        });
      }

      test('sanitizes Dio bad responses and preserves their status', () async {
        dio.httpClientAdapter = RecordingTestAdapter((request) {
          throw DioException(
            requestOptions: request,
            type: DioExceptionType.badResponse,
            message: _token,
            response: Response<dynamic>(
              requestOptions: request,
              statusCode: 403,
              data: {'message': _token},
            ),
          );
        });
        await expectLater(command(), throwsA(_safeError(403)));
      });

      for (final token in [
        '',
        ' ',
        'Bearer abc',
        ' abc',
        'abc ',
        'a\rb',
        'a\nb',
        'abc\n',
        'abc\r',
        'abc\r\n',
        'abc\r\nInjected: yes',
        'a\tb',
        'a:b',
        'a=b',
        'a,b',
        'é'
      ]) {
        test('rejects invalid header token ${jsonEncode(token)} before IO',
            () async {
          await expectLater(
              command(token: token), throwsA(isA<QriibValidationException>()));
          expect(adapter.requests, isEmpty);
        });
      }

      for (final id in ['', ' ', '\r\n\t']) {
        test('rejects blank meeting ID ${jsonEncode(id)} before IO', () async {
          await expectLater(
              command(id: id), throwsA(isA<QriibValidationException>()));
          expect(adapter.requests, isEmpty);
        });
      }
    });
  }

  for (final root in [
    '',
    'http://recorder.example.test',
    '/api',
    'recorder.example.test',
    'https://',
    'https://user:pass@example.test/api',
    'https://example.test/api?secret=x',
    'https://example.test/api#fragment',
    'https://example.test/api?',
    'https://example.test/api#'
  ]) {
    test('rejects invalid API root ${jsonEncode(root)}', () {
      expect(() => QriibRecorderTransport(baseUrl: root), throwsArgumentError);
    });
  }

  test('keeps concurrent start/stop tokens request-local, even out of order',
      () async {
    final replies = <String, Completer<ResponseBody>>{};
    final bothArrived = Completer<void>();
    final adapter = RecordingTestAdapter((request) {
      final id = (request.data as Map)['meetingId'] as String;
      final reply = replies[id] = Completer<ResponseBody>();
      if (replies.length == 2) bothArrived.complete();
      return reply.future;
    });
    final dio = Dio()..httpClientAdapter = adapter;
    final transport = QriibRecorderTransport(
      baseUrl: 'https://recorder.example.test',
      dio: dio,
    );
    addTearDown(transport.close);
    final first =
        transport.startRecording(meetingId: 'first', toolToken: 'first-token');
    final second =
        transport.stopRecording(meetingId: 'second', toolToken: 'second-token');
    await bothArrived.future.timeout(const Duration(seconds: 5));
    expect(adapter.requests.map((r) => r.headers['Authorization']),
        ['Bearer first-token', 'Bearer second-token']);
    expect(dio.options.headers.containsKey('Authorization'), isFalse);
    replies['second']!.complete(recorderResponse(202));
    await second;
    replies['first']!.complete(recorderResponse(202));
    await first;
    expect(
        adapter.requests.first.headers['Authorization'], 'Bearer first-token');
    expect(dio.options.headers.containsKey('Authorization'), isFalse);
  });

  test('close force-closes its injected adapter without IO', () {
    final adapter =
        RecordingTestAdapter((_) => throw StateError('Unexpected IO'));
    final transport = QriibRecorderTransport(
      baseUrl: 'https://recorder.example.test',
      dio: Dio()..httpClientAdapter = adapter,
    );
    transport.close();
    expect(adapter.closeCalls, [true]);
    expect(adapter.requests, isEmpty);
  });
}

Matcher _safeError(int? status) => isA<QriibApiException>()
    .having(
        (e) => e.runtimeType,
        'mapped type',
        switch (status) {
          400 || 422 => QriibValidationException,
          401 || 403 => QriibAuthenticationException,
          404 => QriibNotFoundException,
          429 => QriibRateLimitException,
          _ => QriibApiException,
        })
    .having((e) => e.statusCode, 'status', status)
    .having((e) => e.response, 'no echoed server body', isNull)
    .having((e) => e.message, 'safe message', isNot(contains(_token)))
    .having((e) => e.toString(), 'safe exception', isNot(contains(_token)))
    .having((e) => e.message, 'recorder context', contains('record'))
    .having((e) => e.message, 'safe HTTP status',
        status == null ? isNot(contains('HTTP')) : contains('HTTP $status'));
