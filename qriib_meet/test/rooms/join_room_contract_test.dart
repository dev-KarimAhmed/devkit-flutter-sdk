import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:qriib_meet/src/http/qriib_api_transport.dart';

void main() {
  for (final status in [200, 401]) {
    test('V4 join_room signs the sent body and preserves HTTP $status',
        () async {
      final payload = status == 200
          ? <String, dynamic>{'joined': true}
          : <String, dynamic>{'error': 'Invalid signature'};
      final requests = <RequestOptions>[];
      final dio = Dio()
        ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
          requests.add(options);
          handler.resolve(Response<dynamic>(
            requestOptions: options,
            statusCode: status,
            data: payload,
          ));
        }));
      addTearDown(() => dio.close(force: true));
      final rooms = QriibRooms(QriibApiTransport(
        dio: dio,
        baseUrl: 'https://api.example.test/api/v4',
        project: const QriibProjectCredentials(
          apiKey: 'project-key',
          secretKey: 'project-secret',
        ),
      ));
      final result = rooms.joinRoom(
        roomId: 'room-123',
        userInfo: const QriibUserInfo(name: 'أمينة'),
      );
      if (status == 200) {
        expect(await result, payload);
      } else {
        await expectLater(
            result,
            throwsA(isA<QriibAuthenticationException>()
                .having((e) => e.statusCode, 'status', 401)
                .having((e) => e.message, 'message', 'Invalid signature')
                .having((e) => e.response, 'response', payload)));
      }
      expect(requests, hasLength(1));
      final request = requests.single;
      expect(request.method, 'POST');
      expect(request.uri.toString(),
          'https://api.example.test/api/v4/rooms/join_room');
      expect(request.headers['key'], 'project-key');
      expect(request.contentType, 'application/json');
      final body = request.data as String;
      expect(jsonDecode(body), {
        'room_id': 'room-123',
        'user_info': {'name': 'أمينة'},
      });
      expect(
          request.headers['hash-signature'],
          base64Encode(
            Hmac(sha256, utf8.encode('project-secret'))
                .convert(utf8.encode(body))
                .bytes,
          ));
    });
  }
}
