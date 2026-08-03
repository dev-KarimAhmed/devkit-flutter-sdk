import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

void main() {
  test('createQuickVideoRoom forwards its exact arguments', () async {
    RequestOptions? captured;
    final rooms = _rooms((options) => captured = options);

    await rooms.createQuickVideoRoom(
      projectId: 'project-1',
      clientRoomId: 'client-room-1',
      metadata: const V4RoomMetadata(roomTitle: 'Daily'),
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
  final vcloud = VCloudClient(
    dio: dio,
    project: const VCloudProjectCredentials(
      apiKey: 'test-api-key',
      secretKey: 'test-secret-key',
    ),
  );
  return QriibMeetClient(vcloud).rooms;
}
