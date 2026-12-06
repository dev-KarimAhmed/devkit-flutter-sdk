import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';
import 'package:qriib_meet/src/http/qriib_api_transport.dart';

const user = QriibProtectedInvitationUserInfo(
  externalUserId: ' employee-8271 ',
  name: 'أمينة',
  userMetadata: {
    'preferred_lang': 'en-US',
    'lock_settings': {'lock_microphone': false}
  },
);

void main() {
  for (final mode in QriibProtectedInvitationAccessMode.values) {
    for (final role in QriibProtectedInvitationRole.values) {
      test('creates $mode / $role with exact signed JSON', () async {
        final response = {
          'status': true,
          'invitation_id': 'inv-id',
          'token': 'inv-token',
          'room_id': 'r',
          'access_mode': mode.wireValue,
          'participant_role': role.name,
          'redemption_endpoint': '/api/v4/rooms/redeem_protected_invitation',
        };
        final f = fixture(status: 201, payload: response);
        final restricted =
            mode == QriibProtectedInvitationAccessMode.recipientRestrictedLink;
        final result = await f.rooms.createProtectedInvitation(
          projectId: 'p',
          roomId: 'r',
          accessMode: mode,
          participantRole: role,
          recipientExternalUserId: restricted ? ' employee-8271 ' : null,
          expiresAt: restricted ? '2099-01-20T16:00:00+02:00' : null,
          oneTimeUsage: restricted ? false : null,
        );
        expect(result, response);
        expect(result.containsKey('final_link'), isFalse);
        expect(f.requests, hasLength(1));
        expect(f.requests.single.uri.path,
            '/api/v4/rooms/create_protected_invitation');
        expect(jsonDecode(f.requests.single.data as String), {
          'project_id': 'p',
          'room_id': 'r',
          'access_mode': mode.wireValue,
          'participant_role': role.name,
          if (restricted) 'recipient_external_user_id': ' employee-8271 ',
          if (restricted) 'expires_at': '2099-01-20T16:00:00+02:00',
          if (restricted) 'one_time_usage': false,
        });
      });
    }
  }

  test('redeems without changing user identity or response credentials',
      () async {
    final payload = {
      'status': true,
      'room_id': 'r',
      'participant_id': 'opaque',
      'invitation_id': 'inv-id',
      'final_link': 'https://meeting.example/?token=credential'
    };
    final f = fixture(payload: payload);
    expect(
        await f.rooms.redeemProtectedInvitation(
          projectId: 'p',
          roomId: 'r',
          token: 'inv-token',
          userInfo: user,
        ),
        payload);
    expect(f.requests.single.uri.path,
        '/api/v4/rooms/redeem_protected_invitation');
    expect(jsonDecode(f.requests.single.data as String), {
      'project_id': 'p',
      'room_id': 'r',
      'token': 'inv-token',
      'user_info': {
        'external_user_id': ' employee-8271 ',
        'name': 'أمينة',
        'user_metadata': {
          'preferred_lang': 'en-US',
          'lock_settings': {'lock_microphone': false}
        },
      },
    });
  });

  for (final operation in ['create', 'redeem']) {
    final statuses = operation == 'create'
        ? [400, 401, 403, 404, 500, 503]
        : [400, 401, 403, 404, 409, 410, 500, 502, 503];
    for (final status in statuses) {
      test('$operation preserves HTTP $status without retry or fallback',
          () async {
        final payload = status == 401
            ? {'error': 'Invalid signature'}
            : {'status': false, 'message': 'Rejected'};
        final f = fixture(status: status, payload: payload);
        final result = operation == 'create'
            ? f.rooms.createProtectedInvitation(
                projectId: 'p',
                roomId: 'r',
                accessMode:
                    QriibProtectedInvitationAccessMode.accessControlledLink,
                participantRole: QriibProtectedInvitationRole.attendee)
            : f.rooms.redeemProtectedInvitation(
                projectId: 'p', roomId: 'r', token: 't', userInfo: user);
        await expectLater(
            result,
            throwsA(isA<QriibApiException>()
                .having((e) => e.statusCode, 'status', status)
                .having((e) => e.response, 'response', payload)
                .having((e) => e.message, 'message',
                    status == 401 ? 'Invalid signature' : 'Rejected')));
        expect(f.requests, hasLength(1));
      });
    }
  }

  test('validates creation fields before sending', () async {
    final f = fixture();
    for (final args in <Map<String, dynamic>>[
      {'projectId': ''},
      {'roomId': ' '},
      {'recipient': 'u'},
      {'oneTime': true},
      {'expiry': ''},
      {'restricted': true},
      {'restricted': true, 'recipient': ' '},
      {'restricted': true, 'recipient': List.filled(256, '🎉').join()},
    ]) {
      await expectLater(
          f.rooms.createProtectedInvitation(
            projectId: args['projectId'] as String? ?? 'p',
            roomId: args['roomId'] as String? ?? 'r',
            accessMode: args['restricted'] == true
                ? QriibProtectedInvitationAccessMode.recipientRestrictedLink
                : QriibProtectedInvitationAccessMode.accessControlledLink,
            participantRole: QriibProtectedInvitationRole.attendee,
            recipientExternalUserId: args['recipient'] as String?,
            oneTimeUsage: args['oneTime'] as bool?,
            expiresAt: args['expiry'] as String?,
          ),
          throwsArgumentError);
    }
    expect(f.requests, isEmpty);
  });

  test('validates identity limits and role overrides before redemption',
      () async {
    final f = fixture();
    final long = List.filled(256, '🎉').join();
    for (final identity in [
      const QriibProtectedInvitationUserInfo(externalUserId: '', name: 'Amina'),
      const QriibProtectedInvitationUserInfo(externalUserId: 'u', name: ' '),
      QriibProtectedInvitationUserInfo(externalUserId: long, name: 'Amina'),
      QriibProtectedInvitationUserInfo(externalUserId: 'u', name: long),
      for (final key in ['role', 'participant_role', 'is_admin', 'is_hidden'])
        QriibProtectedInvitationUserInfo(
            externalUserId: 'u', name: 'Amina', userMetadata: {key: 'admin'}),
    ]) {
      await expectLater(
          f.rooms.redeemProtectedInvitation(
            projectId: 'p',
            roomId: 'r',
            token: 't',
            userInfo: identity,
          ),
          throwsArgumentError);
    }
    for (final args in [
      ['', 'r', 't'],
      ['p', '', 't'],
      ['p', 'r', '']
    ]) {
      await expectLater(
          f.rooms.redeemProtectedInvitation(
            projectId: args[0],
            roomId: args[1],
            token: args[2],
            userInfo: user,
          ),
          throwsArgumentError);
    }
    expect(f.requests, isEmpty);
    final boundary = List.filled(255, '🎉').join();
    await f.rooms.redeemProtectedInvitation(
        projectId: 'p',
        roomId: 'r',
        token: 't',
        userInfo: QriibProtectedInvitationUserInfo(
            externalUserId: boundary, name: boundary));
    expect((jsonDecode(f.requests.single.data as String) as Map)['user_info'],
        {'external_user_id': boundary, 'name': boundary});
    await f.rooms.createProtectedInvitation(
        projectId: 'p',
        roomId: 'r',
        accessMode: QriibProtectedInvitationAccessMode.recipientRestrictedLink,
        participantRole: QriibProtectedInvitationRole.moderator,
        recipientExternalUserId: boundary);
    expect(f.requests, hasLength(2));
  });

  test('preserves expiry for server timezone and future-time validation',
      () async {
    final f = fixture(status: 400, payload: {'message': 'Invalid expiry'});
    await expectLater(
        f.rooms.createProtectedInvitation(
            projectId: 'p',
            roomId: 'r',
            accessMode: QriibProtectedInvitationAccessMode.accessControlledLink,
            participantRole: QriibProtectedInvitationRole.attendee,
            expiresAt: '2020-01-20T16:00:00'),
        throwsA(isA<QriibValidationException>()
            .having((e) => e.message, 'message', 'Invalid expiry')));
    expect(jsonDecode(f.requests.single.data as String)['expires_at'],
        '2020-01-20T16:00:00');
  });
}

({QriibRooms rooms, List<RequestOptions> requests}) fixture({
  int status = 200,
  Map<String, dynamic> payload = const {},
}) {
  final requests = <RequestOptions>[];
  final dio = Dio()
    ..interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      requests.add(request);
      expect(request.method, 'POST');
      expect(request.headers['key'], 'project-key');
      expect(request.contentType, 'application/json');
      final body = request.data as String;
      expect(
          request.headers['hash-signature'],
          base64Encode(Hmac(sha256, utf8.encode('project-secret'))
              .convert(utf8.encode(body))
              .bytes));
      expect(body, isNot(contains('project-secret')));
      expect(request.headers.values, isNot(contains('project-secret')));
      handler.resolve(Response<dynamic>(
          requestOptions: request, statusCode: status, data: payload));
    }));
  addTearDown(() => dio.close(force: true));
  return (
    rooms: QriibRooms(QriibApiTransport(
      dio: dio,
      baseUrl: 'https://api.example.test/api/v4',
      project: const QriibProjectCredentials(
          apiKey: 'project-key', secretKey: 'project-secret'),
      organization: const QriibOrganizationCredentials(
          apiKey: 'org-key', secretKey: 'org-secret'),
    )),
    requests: requests
  );
}
