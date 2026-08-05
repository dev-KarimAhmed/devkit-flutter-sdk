import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:qriib_meet/src/http/qriib_api_transport.dart';

void main() {
  test('gets room analytics with a key-only request', () async {
    RequestOptions? captured;
    final analytics =
        QriibAnalytics(_transport((options) => captured = options));

    await analytics.getAnalytics(roomId: 'room-1');

    expect(captured!.method, 'GET');
    expect(captured!.uri.path, '/api/v4/analytics/get_analytics');
    expect(captured!.uri.queryParameters['room_id'], 'room-1');
    expect(captured!.headers['key'], 'project-key');
    expect(captured!.headers.containsKey('hash-signature'), isFalse);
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
