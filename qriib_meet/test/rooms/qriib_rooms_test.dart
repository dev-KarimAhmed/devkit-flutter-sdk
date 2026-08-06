import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:qriib_meet/src/http/qriib_api_transport.dart';

void main() {
  test('createQuickVideoRoom forwards its exact arguments', () async {
    RequestOptions? captured;
    final rooms = _rooms((options) => captured = options);

    await rooms.createQuickVideoRoom(
      projectId: 'project-1',
      clientRoomId: 'client-room-1',
      metadata: const QriibRoomMetadata(roomTitle: 'Daily'),
    );

    expect(captured!.uri.path, '/api/v4/rooms/create_quick_video_room');
    expect(
      jsonDecode(captured!.data as String),
      containsPair('project_id', 'project-1'),
    );
  });

  test('getRoomStatus forwards the room identifier', () async {
    RequestOptions? captured;
    final rooms = _rooms((options) => captured = options);

    await rooms.getRoomStatus('room-1');

    expect(captured!.uri.path, '/api/v4/rooms/room_status');
    expect(captured!.uri.queryParameters['room_id'], 'room-1');
  });

  test('fetchPastRooms forwards the project pagination body', () async {
    RequestOptions? captured;
    final rooms = _rooms((options) => captured = options);

    await rooms.fetchPastRooms(
      projectId: 'project-1',
      from: 0,
      limit: 10,
      orderBy: QriibPastRoomsOrder.desc,
    );

    expect(captured!.method, 'POST');
    expect(captured!.uri.path, '/api/v4/rooms/fetch_past_rooms');
    expect(
      jsonDecode(captured!.data as String),
      <String, dynamic>{
        'project_id': 'project-1',
        'from': 0,
        'limit': 10,
        'order_by': 'DESC',
      },
    );
  });

  test('scheduled rooms preserve string timeout values', () async {
    RequestOptions? captured;
    final rooms = _rooms((options) => captured = options);

    await rooms.createScheduledVideoRoom(
      projectId: 'project-1',
      clientRoomId: 'client-room-1',
      startAt: '2026-12-31T06:16',
      maxParticipants: '20',
      emptyTimeout: '300',
      metadata: const QriibRoomMetadata(roomTitle: 'Daily'),
    );

    final body = jsonDecode(captured!.data as String) as Map<String, dynamic>;
    expect(body['max_participants'], '20');
    expect(body['empty_timeout'], '300');
  });
}

QriibRooms _rooms(void Function(RequestOptions options) capture) {
  final dio = Dio()
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          capture(options);
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: <String, dynamic>{},
            ),
          );
        },
      ),
    );
  final transport = QriibApiTransport(
    dio: dio,
    project: const QriibProjectCredentials(
      apiKey: 'test-api-key',
      secretKey: 'test-secret-key',
    ),
  );
  return QriibRooms(transport);
}
