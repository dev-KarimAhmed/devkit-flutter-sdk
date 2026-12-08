import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';
import 'package:qriib_wiisaal/src/meetings/tool_commands.dart';
import 'package:shared_preferences/shared_preferences.dart';

void expectCommand(
    (int, Map<int, Object>) actual, int frame, Map<int, Object> fields) {
  expect(actual.$1, frame);
  expect(actual.$2, fields);
}

QriibMeetingEvent person(String id, String role,
        {bool waiting = false, Map<String, Object?> locks = const {}}) =>
    QriibMeetingEvent(
        QriibEventChannel.media, 'ParticipantMetadataUpdatedEvent', {
      'participant': {
        'id': id,
        'name': id,
        'isLocal': id == 'me',
        'metadata': jsonEncode({
          'role': role,
          'wait_for_approval': waiting,
          'lock_settings': locks
        })
      }
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late QriibMeetingFeatureController controller;
  late List<(int, Map<int, Object>)> commands;
  late Dio dio;
  var token = 'old';
  setUp(() {
    commands = [];
    token = 'old';
    dio = Dio();
    SharedPreferences.setMockInitialValues({});
    controller = QriibMeetingFeatureController(
        configuration: QriibMeetingFeatures(
            livestreamEndpoint: Uri.parse('https://recorder.example/api/v1'),
            persistSettings: false),
        localUserId: 'me',
        roomId: 'room',
        roomSid: 'sid',
        events: const Stream.empty(),
        sendCommand: (f, v) => commands.add((f, v)),
        sendMessage: (_, __) {},
        toolToken: () => token,
        http: dio);
    controller.seed([
      person('me', 'host'),
      person('guest', 'attendee'),
      person('mod', 'moderator'),
      person('host', 'host'),
      QriibMeetingEvent(QriibEventChannel.renewal, 'connected')
    ]);
  });
  tearDown(() => controller.dispose());

  test('wire fixtures match proto3 frame byte, UTF8 and omitted defaults', () {
    expect(encodeToolCommand(1, {1: 's', 2: 'r', 3: 'u', 5: true, 6: 'h'}),
        [1, 10, 1, 115, 18, 1, 114, 26, 1, 117, 40, 1, 50, 1, 104]);
    expect(encodeToolCommand(6, {1: 0, 2: 'x', 4: 'r', 5: 'h'}),
        [6, 18, 1, 120, 34, 1, 114, 42, 1, 104]);
    expect(encodeToolCommand(12, {1: 'r', 2: 'ك', 3: 'u'}),
        [12, 10, 1, 114, 18, 2, 217, 131, 26, 1, 117]);
  });
  test('moderation targets participant and never optimistically updates role',
      () {
    controller.mute('guest');
    expect(commands.single.$1, 1);
    expect(commands.single.$2,
        {1: 'sid', 2: 'room', 3: 'guest', 5: true, 6: 'me'});
    controller.changeRole('guest', 'moderator');
    expect(controller.participants.firstWhere((p) => p.id == 'guest').role,
        'attendee');
    expect(commands.last.$1, 11);
    expect(commands.last.$2,
        {1: 'room', 2: 'guest', 3: 'moderator', 4: 'host', 5: 'me'});
    expect(
        () => controller.remove('host'), throwsA(isA<QriibServiceException>()));
    expect(
        () => controller.remove('me'), throwsA(isA<QriibServiceException>()));
  });
  test('moderators cannot manage other moderators or promote one', () {
    controller.receive(person('me', 'moderator'));
    expect(
        () => controller.remove('mod'), throwsA(isA<QriibServiceException>()));
    expect(() => controller.changeRole('guest', 'moderator'),
        throwsA(isA<QriibServiceException>()));
    controller.remove('guest', block: true);
    expect(commands.single.$2[5], true);
  });
  test('disconnect and waiting room prevent outgoing commands', () {
    controller.receive(person('me', 'host', waiting: true));
    expect(controller.locked('mic'), true);
    expect(
        () => controller.endMeeting(), throwsA(isA<QriibServiceException>()));
    controller.receive(person('me', 'host'));
    controller
        .receive(QriibMeetingEvent(QriibEventChannel.renewal, 'reconnecting'));
    expect(() => controller.mute('all'), throwsA(isA<QriibServiceException>()));
    expect(commands, isEmpty);
  });
  test(
      'participant and room locks, protocol rename service, and observed updates',
      () {
    controller.setLocked('guest', 'changeDisplayName', true);
    expect(commands.single.$2[4], 'changeDisplayName');
    controller
        .receive(person('me', 'attendee', locks: {'lock_microphone': true}));
    controller.receive(
        QriibMeetingEvent(QriibEventChannel.media, 'RoomMetadataChangedEvent', {
      'metadata': {
        'default_lock_settings': {'lock_chat': true},
        'room_features': {'allow_webcams': false}
      }
    }));
    expect(controller.locked('mic'), true);
    expect(controller.locked('chat'), true);
    expect(controller.locked('webcam'), true);
    expect(() => controller.mute('all'), throwsA(isA<QriibServiceException>()));
  });
  test('external content rejects privileged URLs and uses server url field',
      () {
    for (final url in [
      'javascript:alert(1)',
      'file:///tmp/file',
      'https://user:password@example.com',
      'data:text/plain,hi'
    ]) {
      expect(safeExternalUri(url), isNull);
    }
    controller.shareExternal(Uri.parse('https://example.com/video.mp4'),
        media: true);
    expect(controller.externalMedia, isNull);
    controller.receive(
        QriibMeetingEvent(QriibEventChannel.media, 'RoomMetadataChangedEvent', {
      'metadata': {
        'room_features': {
          'external_media_player_features': {
            'is_active': true,
            'url': 'https://example.com/video.mp4'
          }
        }
      }
    }));
    expect(controller.externalMedia?.path, '/video.mp4');
    expect(() => controller.controlExternal('seekTo', seconds: double.nan),
        throwsArgumentError);
  });
  test('caption interim replaced, history bounded, malformed event tolerated',
      () {
    controller.receive(QriibToolMessageEvent(typeCode: 16, message: 'invalid'));
    controller.receive(QriibToolMessageEvent(
        typeCode: 16,
        message: jsonEncode({
          'type': 'interim',
          'from': 'Sara',
          'result': {'en': 'hello'}
        })));
    expect(controller.captions, isEmpty);
    expect(controller.interimCaption?.inLanguage('ar'), 'hello');
    for (var i = 0; i < 502; i++) {
      controller.receive(QriibToolMessageEvent(
          typeCode: 16,
          message: jsonEncode({
            'type': 'final',
            'from': 'Sara',
            'result': {'ar': 'نص $i'}
          })));
    }
    expect(controller.captions.length, 500);
    expect(controller.interimCaption, isNull);
    expect(controller.captions.last.inLanguage('ar'), 'نص 501');
    expect(
        () => controller.receive(QriibMeetingEvent(
                QriibEventChannel.media, 'ParticipantConnectedEvent', {
              'participant': {
                'id': 'other',
                'name': 7,
                'metadata': {'role': 2}
              }
            })),
        returnsNormally);
    expect(controller.participants.last.role, 'attendee');
  });
  test(
      'livestream uses latest token and accepted status; metadata stays authoritative',
      () async {
    RequestOptions? request;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      request = options;
      handler.resolve(Response(
          requestOptions: options, statusCode: 202, data: {'accepted': true}));
    }));
    token = 'renewed';
    await controller.startLivestream(['rtmps://example.com/live/key']);
    expect(request!.uri.toString(),
        'https://recorder.example/api/v1/live-stream/start');
    expect(request!.headers['Authorization'], 'Bearer renewed');
    expect(request!.headers['X-Qriib-SDK'], 'qriib_meet-flutter/1.0.0');
    expect(request!.followRedirects, false);
    expect(request!.data, {
      'meetingId': 'room',
      'outputs': ['rtmps://example.com/live/key'],
      'layout': 'speaker'
    });
    expect(controller.streams, isEmpty);
    await expectLater(
        controller.startLivestream(['rtmp:missing-host']), throwsArgumentError);
  });
  test('livestream rejects non-202 responses without leaking server text',
      () async {
    dio.interceptors.add(InterceptorsWrapper(
        onRequest: (options, handler) => handler.resolve(Response(
            requestOptions: options,
            statusCode: 200,
            data: {'secret': 'sensitive'}))));
    await expectLater(
        controller.stopLivestream(['egress']),
        throwsA(predicate((e) =>
            e is QriibServiceException &&
            !e.toString().contains('sensitive'))));
  });
  test('preference writes stay ordered even when the app callback throws',
      () async {
    final prefs = await SharedPreferences.getInstance();
    final settings = QriibMeetingFeatureController(
        configuration: QriibMeetingFeatures(
            onSettingsChanged: (_) => throw StateError('Host callback failed')),
        localUserId: 'me',
        roomId: 'room',
        roomSid: 'sid',
        events: const Stream.empty(),
        sendCommand: (_, __) {},
        sendMessage: (_, __) {},
        toolToken: () => null);
    settings.updateSettings(language: 'ar', joinMuted: true);
    settings.updateSettings(joinMuted: false, chatPreviews: false);
    await Future<void>.delayed(Duration.zero);
    final saved =
        jsonDecode(prefs.getString('qriib_wiisaal.meeting_preferences')!) as Map;
    expect(saved['language'], 'ar');
    expect(saved['joinMuted'], false);
    expect(saved['chatPreviews'], false);
    settings.dispose();
  });

  test('invalid livestream endpoint disables start before making a request',
      () {
    final invalid = QriibMeetingFeatureController(
        configuration: QriibMeetingFeatures(
            livestreamEndpoint: Uri.parse('http://recorder.example')),
        localUserId: 'me',
        roomId: 'room',
        roomSid: 'sid',
        events: const Stream.empty(),
        sendCommand: (_, __) {},
        sendMessage: (_, __) {},
        toolToken: () => 'token');
    invalid.seed([
      person('me', 'host'),
      QriibMeetingEvent(QriibEventChannel.renewal, 'connected')
    ]);
    expect(invalid.canModerate, true);
    expect(invalid.canLivestream, false);
    invalid.dispose();
  });

  test('preferences load only UI settings, explicit app settings win',
      () async {
    SharedPreferences.setMockInitialValues({
      'qriib_wesal.meeting_preferences':
          jsonEncode({'joinMuted': true, 'language': 'ar'})
    });
    final loaded = await const QriibMeetingFeatures().loadSettings();
    expect(loaded.initialSettings?['joinMuted'], true);
    final explicit =
        await const QriibMeetingFeatures(initialSettings: {'joinMuted': false})
            .loadSettings();
    expect(explicit.initialSettings?['joinMuted'], false);
  });

  test('all outgoing tool actions stop during media reconnect and disconnect',
      () async {
    for (final event in ['RoomReconnectingEvent', 'RoomDisconnectedEvent']) {
      controller.receive(QriibMeetingEvent(QriibEventChannel.media, event));
      expect(controller.canModerate, false);
      expect(controller.canManage(controller.participants[1]), false);
      expect(controller.canLivestream, false);
      expect(controller.canSetPermissions('all'), false);
      for (final action in <void Function()>[
        () => controller.mute('all'),
        () => controller.rename('me', 'New name'),
        () => controller.setLocked('all', 'mic', true),
        () => controller.shareExternal(Uri.parse('https://example.com'),
            media: false),
        controller.endMeeting,
      ]) {
        expect(action, throwsA(isA<QriibServiceException>()));
      }
      controller
          .receive(QriibMeetingEvent(QriibEventChannel.renewal, 'connected'));
      expect(controller.canModerate, false);
      controller.receive(
          QriibMeetingEvent(QriibEventChannel.media, 'RoomReconnectedEvent'));
      expect(controller.canModerate, true);
    }
    expect(commands, isEmpty);
  });

  test(
      'admission, rejection, rename, presenter and end commands use reference fields',
      () {
    controller.receive(person('waiting', 'attendee', waiting: true));
    controller.approve('waiting');
    expectCommand(commands.last, 8, {1: 'room', 2: 'waiting'});
    expect(controller.participants.last.waiting, true);
    expect(() => controller.approve('guest'),
        throwsA(isA<QriibServiceException>()));
    controller.remove('waiting');
    expectCommand(commands.last, 2, {
      1: 'sid',
      2: 'room',
      3: 'waiting',
      4: 'Removed by moderator',
      5: false
    });
    controller.rename('guest', ' Sara ');
    expectCommand(commands.last, 12, {1: 'room', 2: 'Sara', 3: 'guest'});
    controller.setPresenter('guest', true);
    expectCommand(commands.last, 5, {1: 0, 2: 'guest', 3: 'room', 4: 'me'});
    controller.setPresenter('guest', false);
    expect(commands.last.$2[1], 1);
    controller.endMeeting();
    expectCommand(commands.last, 4, {1: 'room'});
  });

  test('permission indicators wait for server updates and roles are rechecked',
      () {
    expect(controller.permissionLocked('guest', 'mic'), false);
    controller.setLocked('guest', 'mic', true);
    expect(controller.permissionLocked('guest', 'mic'), false);
    controller
        .receive(person('guest', 'attendee', locks: {'lock_microphone': true}));
    expect(controller.permissionLocked('guest', 'mic'), true);
    controller.receive(person('me', 'attendee'));
    expect(controller.canSetPermissions('guest'), false);
    expect(controller.canSetPermissions('all'), false);
    expect(() => controller.setLocked('guest', 'mic', false),
        throwsA(isA<QriibServiceException>()));
  });

  test('room visibility and sharing restrictions are reflected in availability',
      () {
    controller.receive(
        QriibMeetingEvent(QriibEventChannel.media, 'RoomMetadataChangedEvent', {
      'metadata': {
        'room_features': {
          'allow_view_other_users_list': false,
          'allow_view_other_webcams': false,
          'external_media_player_features': {
            'allowed_external_media_player': false
          },
          'display_external_link_features': {'is_allow': false},
        }
      }
    }));
    expect(controller.canShareExternal(media: true), false);
    expect(controller.canShareExternal(media: false), false);
    controller.receive(person('me', 'attendee'));
    expect(controller.locked('viewOtherParticipants'), true);
    expect(controller.locked('viewOtherWebcams'), true);
  });

  test('transcript segment updates preserve language without duplicate history',
      () {
    void segment(String text, bool isFinal) => controller.receive(
            QriibMeetingEvent(QriibEventChannel.media, 'TranscriptionEvent', {
          'participant': {'id': 'guest', 'name': 'Sara'},
          'segments': [
            {
              'id': 'segment-1',
              'text': text,
              'language': 'ar',
              'isFinal': isFinal
            }
          ]
        }));
    segment('مرحبا', false);
    expect(controller.interimCaption!.text, {'ar': 'مرحبا'});
    segment('مرحبا بكم', true);
    segment('مرحبا بكم جميعًا', true);
    expect(controller.captions, hasLength(1));
    expect(controller.captions.single.inLanguage('ar'), 'مرحبا بكم جميعًا');
    expect(controller.interimCaption, isNull);
    segment('late interim', false);
    expect(controller.interimCaption, isNull);
  });

  test('livestream requests have bounded timeouts including stop', () async {
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      expect(options.sendTimeout, const Duration(seconds: 15));
      expect(options.receiveTimeout, const Duration(seconds: 20));
      handler.resolve(Response(requestOptions: options, statusCode: 202));
    }));
    await controller.startLivestream(['rtmps://example.com/live/key']);
    await controller.stopLivestream(['stream']);
  });

  test(
      'reclaim host requires observed eligibility and does not grant role locally',
      () {
    expect(controller.canReclaimHost, false);
    expect(controller.reclaimHost, throwsA(isA<QriibServiceException>()));
    controller.receive(QriibMeetingEvent(
        QriibEventChannel.media, 'ParticipantMetadataUpdatedEvent', {
      'participant': {
        'id': 'me',
        'isLocal': true,
        'metadata': {'role': 'attendee', 'reclaim_host': true}
      }
    }));
    expect(controller.canReclaimHost, true);
    controller.reclaimHost();
    expectCommand(commands.last, 3, {1: 'room', 5: 27, 6: 'true', 7: 'me'});
    expect(controller.local!.role, 'attendee');
  });
}
