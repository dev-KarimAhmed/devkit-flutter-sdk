import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

import 'package:qriib_wiisaal/src/http/qriib_api_transport.dart' as internal;
import 'package:qriib_wiisaal/src/rooms/qriib_rooms.dart' as internal;

void main() {
  test(
      'protected invitations use project-signed POST bodies and preserve responses',
      () async {
    final calls = <RequestOptions>[];
    final rooms = _rooms(calls.add, response: {'token': 'invite'});
    final invitation = await rooms.createProtectedInvitation(
      projectId: 'p',
      roomId: 'r',
      accessMode: QriibProtectedInvitationAccessMode.recipientRestrictedLink,
      participantRole: QriibProtectedInvitationRole.moderator,
      recipientExternalUserId: ' u ',
      oneTimeUsage: false,
      expiresAt: '2030-01-01T00:00:00Z',
    );
    final redeemed =
        await _rooms(calls.add, response: {'final_link': 'meeting-link'})
            .redeemProtectedInvitation(
      projectId: 'p',
      roomId: 'r',
      token: invitation['token'] as String,
      userInfo: const QriibProtectedInvitationUserInfo(
        externalUserId: ' u ',
        name: 'أمينة',
        userMetadata: {'raised_hand': false},
      ),
    );
    expect(redeemed['final_link'], 'meeting-link');
    expect(calls.map((call) => call.uri.path), [
      '/api/v4/rooms/create_protected_invitation',
      '/api/v4/rooms/redeem_protected_invitation',
    ]);
    expect(jsonDecode(calls.first.data as String), {
      'project_id': 'p',
      'room_id': 'r',
      'access_mode': 'recipient_restricted_link',
      'participant_role': 'moderator',
      'recipient_external_user_id': ' u ',
      'one_time_usage': false,
      'expires_at': '2030-01-01T00:00:00Z',
    });
    expect(jsonDecode(calls.last.data as String), {
      'project_id': 'p',
      'room_id': 'r',
      'token': 'invite',
      'user_info': {
        'external_user_id': ' u ',
        'name': 'أمينة',
        'user_metadata': {'raised_hand': false}
      },
    });
    for (final call in calls) {
      expect(call.method, 'POST');
      expect(call.headers['key'], 'test-api-key');
      final digest = Hmac(sha256, utf8.encode('test-secret-key'))
          .convert(utf8.encode(call.data as String));
      expect(call.headers['hash-signature'], base64Encode(digest.bytes));
    }
  });

  test('protected invitation constraints are enforced before sending',
      () async {
    final calls = <RequestOptions>[];
    final rooms = _rooms(calls.add);
    Future<Map<String, dynamic>> create(QriibProtectedInvitationAccessMode mode,
            {String? recipient, bool? once}) =>
        rooms.createProtectedInvitation(
          projectId: 'p',
          roomId: 'r',
          accessMode: mode,
          participantRole: QriibProtectedInvitationRole.attendee,
          recipientExternalUserId: recipient,
          oneTimeUsage: once,
        );
    const restricted =
        QriibProtectedInvitationAccessMode.recipientRestrictedLink;
    const controlled = QriibProtectedInvitationAccessMode.accessControlledLink;
    expect(() => create(restricted), throwsArgumentError);
    expect(() => create(restricted, recipient: ' '), throwsArgumentError);
    expect(() => create(controlled, recipient: 'u'), throwsArgumentError);
    expect(() => create(controlled, once: true), throwsArgumentError);
    expect(
        () => rooms.redeemProtectedInvitation(
              projectId: 'p',
              roomId: 'r',
              token: 't',
              userInfo: const QriibProtectedInvitationUserInfo(
                  externalUserId: 'u',
                  name: 'n',
                  userMetadata: {'role': 'host'}),
            ),
        throwsArgumentError);
    expect(calls, isEmpty);
    await create(controlled);
    expect(jsonDecode(calls.single.data as String), {
      'project_id': 'p',
      'room_id': 'r',
      'access_mode': 'access_controlled_link',
      'participant_role': 'attendee',
    });
  });

  test('quick video rejects missing and blank messages before sending', () {
    final rooms = _rooms((_) => fail('Unexpected request'));
    for (final message in [null, '', '   ']) {
      expect(
          () => rooms.createQuickVideoRoom(
                projectId: 'p',
                clientRoomId: 'r',
                metadata: QriibRoomMetadata(
                    roomTitle: 'Daily', welcomeMessage: message),
              ),
          throwsArgumentError);
    }
  });

  test('createQuickVideoRoom forwards its exact arguments', () async {
    RequestOptions? captured;
    final rooms = _rooms((options) => captured = options);

    await rooms.createQuickVideoRoom(
      projectId: 'project-1',
      clientRoomId: 'client-room-1',
      metadata: const QriibRoomMetadata(
          roomTitle: 'Daily', welcomeMessage: ' Welcome '),
    );

    expect(captured!.uri.path, '/api/v4/rooms/create_quick_video_room');
    expect(jsonDecode(captured!.data as String)['metadata']['welcome_message'],
        ' Welcome ');
    expect(jsonDecode(captured!.data as String),
        containsPair('project_id', 'project-1'));
  });

  test('getRoomStatus forwards the room identifier', () async {
    RequestOptions? captured;
    final rooms = _rooms((options) => captured = options);

    await rooms.getRoomStatus('room-1');

    expect(captured!.uri.path, '/api/v4/rooms/room_status');
    expect(captured!.uri.queryParameters['room_id'], 'room-1');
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

  test('fetchPastRooms includes the project and sort direction', () async {
    RequestOptions? captured;
    final rooms = _rooms((options) => captured = options);

    await rooms.fetchPastRooms(
      projectId: 'project-1',
      from: 0,
      limit: 10,
      orderBy: QriibPastRoomsOrder.desc,
    );

    expect(jsonDecode(captured!.data as String), {
      'project_id': 'project-1',
      'from': 0,
      'limit': 10,
      'order_by': 'DESC',
    });
  });

  test('joinAuthenticated posts exact payload and validates required IDs',
      () async {
    RequestOptions? captured;
    final rooms = _rooms((options) => captured = options);

    await rooms.joinAuthenticated(
      projectId: 'project-1',
      roomId: 'room-1',
      userInfo: const QriibAuthenticatedUserInfo(
        name: 'Amina Hassan',
        externalUserId: ' employee-8271 ',
        userMetadata: QriibAuthenticatedUserMetadata(
          role: QriibAuthenticatedRole.attendee,
          preferredLang: 'en-US',
          lockSettings: {'lock_microphone': false},
        ),
      ),
    );

    expect(captured!.uri.path, '/api/v4/rooms/join_authenticated');
    expect(jsonDecode(captured!.data as String), {
      'project_id': 'project-1',
      'room_id': 'room-1',
      'user_info': {
        'name': 'Amina Hassan',
        'external_user_id': ' employee-8271 ',
        'user_metadata': {
          'role': 'attendee',
          'preferred_lang': 'en-US',
          'lock_settings': {'lock_microphone': false},
        },
      },
    });

    expect(
      () => rooms.joinAuthenticated(
        projectId: '   ',
        roomId: 'room-1',
        userInfo: const QriibAuthenticatedUserInfo(
          name: 'Amina',
          externalUserId: 'u1',
        ),
      ),
      throwsArgumentError,
    );
  });
}

internal.QriibRooms _rooms(void Function(RequestOptions options) capture,
    {Map<String, dynamic> response = const {}}) {
  final dio = Dio()
    ..interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        capture(options);
        handler.resolve(Response<dynamic>(
          requestOptions: options,
          statusCode: 200,
          data: response,
        ));
      },
    ));
  return internal.QriibRooms(internal.QriibApiTransport(
    dio: dio,
    project: const QriibProjectCredentials(
      apiKey: 'test-api-key',
      secretKey: 'test-secret-key',
    ),
  ));
}
