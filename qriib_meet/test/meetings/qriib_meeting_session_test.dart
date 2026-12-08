import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/src/engine/meeting_engine.dart';
import 'package:qriib_wiisaal/src/meetings/qriib_audio_device.dart';
import 'package:qriib_wiisaal/src/meetings/qriib_meeting_configuration.dart';
import 'package:qriib_wiisaal/src/meetings/qriib_meet_exception.dart';
import 'package:qriib_wiisaal/src/recordings/qriib_recordings.dart';
import 'package:qriib_wiisaal/src/meetings/qriib_meeting_session.dart';
import 'package:qriib_wiisaal/src/meetings/tool_token_renewal.dart';
import 'package:qriib_wiisaal/src/meetings/qriib_meeting_services.dart';
import 'package:qriib_wiisaal/src/meetings/qriib_meeting_events.dart';
import 'package:qriib_wiisaal/src/services/qriib_service_connection.dart';

class _RenewalSocket implements ToolRenewalSocket {
  final sent = <Uint8List>[];
  final controller = StreamController<Object?>.broadcast(sync: true);
  int closeCalls = 0;
  @override
  Stream<Object?> get messages => controller.stream;
  @override
  void send(Uint8List bytes) => sent.add(bytes);
  @override
  Future<void> close() async {
    closeCalls++;
    unawaited(controller.close());
  }
}

void main() {
  test('hand control sends tool commands, tracks host lowering and disconnects',
      () async {
    final socket = _RenewalSocket();
    final session = createQriibMeetingSession(_FakeEngineSession(),
        toolToken: 'tool',
        renewalEndpoint: Uri.parse('wss://tool.example.test'),
        renewalFullToken: 'full',
        renewalRoomId: 'r',
        renewalRoomSid: 's',
        renewalUserId: 'u',
        renewalUserSid: 'v',
        renewalConnect: (_) async => socket);
    final hands = session as QriibMeetingHandControls;
    await Future<void>.delayed(Duration.zero);
    expect(hands.handState.value.available, isTrue);
    await hands.setHandRaised(true);
    expect(hands.handState.value.raised, isTrue);
    // Reference DataMessageReq: frame=3, room/user IDs, enum field5=0,
    // JSON payload field6, requestedUserId field7.
    expect(socket.sent.single.take(16),
        [3, 10, 1, 114, 18, 1, 115, 26, 1, 117, 34, 1, 118, 40, 0, 50]);
    final payloadLength = socket.sent.single[16];
    final payload = jsonDecode(
        utf8.decode(socket.sent.single.sublist(17, 17 + payloadLength)));
    expect(payload['action'], 'raise_hand');
    expect(payload['userId'], 'u');
    // Another person's hand events must not change the local state.
    socket.controller.add([16, 1, 26, 1, 120]);
    expect(hands.handState.value.raised, isTrue);
    // Host lowers 'u': message holds the target ID, sender is the host.
    socket.controller.add([16, 2, 26, 1, 104, 42, 1, 117]);
    expect(hands.handState.value.raised, isFalse);
    await hands.setHandRaised(false);
    expect(socket.sent.last[14], 1);
    socket.controller.addError(StateError('offline'));
    expect(hands.handState.value.available, isFalse);
    await expectLater(
        hands.setHandRaised(true), throwsA(isA<QriibServiceException>()));
    await session.leave();
    await expectLater(
        hands.setHandRaised(true), throwsA(isA<QriibServiceException>()));
  });

  test('hand control stays unavailable without the tool connection', () async {
    final session = createQriibMeetingSession(_FakeEngineSession());
    final hands = session as QriibMeetingHandControls;
    expect(hands.handState.value.available, isFalse);
    await expectLater(
        hands.setHandRaised(true), throwsA(isA<QriibServiceException>()));
    await session.leave();
  });

  test('tool events and renewal work without a recording service', () async {
    final socket = _RenewalSocket();
    final engine = _FakeEngineSession();
    final session = createQriibMeetingSession(engine,
        toolToken: 'tool',
        renewalEndpoint: Uri.parse('wss://tool.example.test'),
        renewalFullToken: 'full',
        renewalRoomId: 'r',
        renewalRoomSid: 's',
        renewalUserId: 'u',
        renewalUserSid: 'v',
        renewalConnect: (_) async => socket);
    final services = session as QriibMeetingServices;
    final events = <QriibMeetingEvent>[];
    final listener = services.events.listen(events.add);
    await Future<void>.delayed(Duration.zero);
    services.renewToken();
    socket.controller.add([16, 27, 42, 2, 111, 107]);
    await Future<void>.delayed(Duration.zero);
    expect(events.whereType<QriibToolMessageEvent>().single.type,
        QriibToolMessageType.reclaimHost);
    await session.leave();
    expect(socket.closeCalls, 1);
    expect(engine.leaveCalls, 1);
    await listener.cancel();
  });
  test('concurrent leave callers both await the same resource cleanup',
      () async {
    final engine = _FakeEngineSession()..pendingLeave = Completer<void>();
    final session = createQriibMeetingSession(engine);
    final first = session.leave();
    var secondCompleted = false;
    final second = session.leave().then((_) => secondCompleted = true);
    await Future<void>.delayed(Duration.zero);
    expect(secondCompleted, isFalse);
    engine.pendingLeave!.complete();
    await Future.wait([first, second]);
    expect(engine.leaveCalls, 1);
  });

  test('session delegates controls and maps participants to Qriib models',
      () async {
    final engine = _FakeEngineSession();
    final session = createQriibMeetingSession(engine);

    await session.setCameraEnabled(false);
    await session.setMicrophoneEnabled(false);
    await session.leave();

    expect(engine.cameraCalls, <bool>[false]);
    expect(engine.microphoneCalls, <bool>[false]);
    expect(engine.leaveCalls, 1);
    expect(session.state.value.participants.single.label, 'You');
    expect(session.state.value.participants.single.isLocal, isTrue);
  });

  test('renewal updates subsequent recording commands and closes on leave',
      () async {
    final engine = _FakeEngineSession();
    final http = _RecordingHttp();
    final socket = _RenewalSocket();
    Uri? connected;
    final session = createQriibMeetingSession(engine,
        recordings: http.client,
        roomId: 'room',
        toolToken: 'old',
        renewalEndpoint: Uri.parse('wss://example.com/socket'),
        renewalFullToken: 'full',
        renewalRoomId: 'connected-room',
        renewalRoomSid: 'room-sid',
        renewalUserId: 'user',
        renewalUserSid: 'user-sid', renewalConnect: (uri) async {
      connected = uri;
      return socket;
    });
    await Future<void>.delayed(Duration.zero);
    expect(connected!.queryParameters['token'], 'old');
    await session.setRecordingEnabled(true);
    expect(jsonDecode(http.requests.first.data as String)['tool_token'], 'old');
    engine.recordingStatus(MeetingRecordingStatus.active);
    final payload = base64Url
        .encode(utf8.encode(jsonEncode({'tool_token': 'new'})))
        .replaceAll('=', '');
    final token = utf8.encode('header.$payload.signature');
    socket.controller.add([16, 7, 42, token.length, ...token]);
    await session.setRecordingEnabled(false);
    expect(jsonDecode(http.requests.last.data as String)['tool_token'], 'new');
    await session.leave();
    await session.leave();
    expect(socket.closeCalls, 1);
    expect(engine.leaveCalls, 1);
    http.client.close();
  });

  group('recording lifecycle', () {
    test('command callbacks receive targets and exceptions are isolated',
        () async {
      final engine = _FakeEngineSession();
      final http = _RecordingHttp();
      final events = <String>[];
      final session = createQriibMeetingSession(engine,
          recordings: http.client,
          roomId: 'room',
          toolToken: 'token', onRecordingCommandRequested: (v) {
        events.add('requested:$v');
        throw StateError('callback');
      }, onRecordingCommandAccepted: (v) {
        events.add('accepted:$v');
        throw StateError('callback');
      }, onRecordingCommandFailed: (v) {
        events.add('failed:$v');
        throw StateError('callback');
      });
      await session.setRecordingEnabled(true);
      engine.recordingStatus(MeetingRecordingStatus.active);
      await session.setRecordingEnabled(false);
      engine.recordingStatus(MeetingRecordingStatus.inactive);
      expect(events, [
        'requested:true',
        'accepted:true',
        'requested:false',
        'accepted:false'
      ]);
      await session.leave();
      http.client.close();
    });

    test('requested callback can leave before network request', () async {
      final engine = _FakeEngineSession();
      final http = _RecordingHttp();
      late final QriibMeetingSession session;
      session = createQriibMeetingSession(engine,
          recordings: http.client,
          roomId: 'room',
          toolToken: 'token', onRecordingCommandRequested: (_) {
        session.leave();
      });
      await session.setRecordingEnabled(true);
      expect(http.requests, isEmpty);
      expect(engine.leaveCalls, 1);
      http.client.close();
    });

    test('HTTP failure after matching event is not unconfirmed', () async {
      final engine = _FakeEngineSession();
      final http = _RecordingHttp(held: true, fail: true);
      final events = <String>[];
      final session = createQriibMeetingSession(engine,
          recordings: http.client,
          roomId: 'room',
          toolToken: 'token', onRecordingCommandFailed: (v) {
        events.add('failed:$v');
        throw StateError('callback');
      });
      final request = session.setRecordingEnabled(true);
      final assertion = expectLater(request, throwsA(isA<Exception>()));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      engine.recordingStatus(MeetingRecordingStatus.active);
      http.release();
      await assertion;
      expect(events, ['failed:true']);
      expect(session.state.value.recordingActionInProgress, isFalse);
      expect(session.state.value.recordingOutcomeUnconfirmed, isFalse);
      expect(session.state.value.recordingAwaitingConfirmation, isFalse);
      await session.leave();
      http.client.close();
    });

    test('requires recording access', () async {
      final session = createQriibMeetingSession(_FakeEngineSession());
      expect(session.state.value.canControlRecording, isFalse);
      await expectLater(session.setRecordingEnabled(true),
          throwsA(isA<QriibSessionException>()));
      await session.leave();
    });

    test('acceptance is distinct from status confirmation', () async {
      final engine = _FakeEngineSession();
      final http = _RecordingHttp();
      final statuses = <QriibRecordingStatus>[];
      final timeouts = <bool>[];
      final session = createQriibMeetingSession(engine,
          recordings: http.client,
          roomId: 'room',
          toolToken: 'token',
          recordingConfirmationTimeout: const Duration(milliseconds: 30),
          onRecordingStatusChanged: statuses.add,
          onRecordingConfirmationTimeout: timeouts.add);
      expect(session.state.value.canControlRecording, isTrue);
      await session.setRecordingEnabled(true);
      expect(http.requests.single.uri.path,
          endsWith('/rooms/room/recordings/start'));
      expect(jsonDecode(http.requests.single.data as String),
          {'tool_token': 'token', 'layout': 'speaker'});
      expect(session.state.value.isRecording, isTrue);
      expect(session.state.value.recordingStatus, QriibRecordingStatus.unknown);
      expect(session.state.value.recordingAwaitingConfirmation, isTrue);
      await session.setRecordingEnabled(false);
      expect(http.requests, hasLength(1));
      engine.recordingStatus(MeetingRecordingStatus.active);
      expect(session.state.value.recordingAwaitingConfirmation, isFalse);
      expect(statuses, [QriibRecordingStatus.active]);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(timeouts, isEmpty);
      await session.setRecordingEnabled(false);
      expect(http.requests.last.uri.path, endsWith('/recordings/stop'));
      expect(jsonDecode(http.requests.last.data as String),
          {'tool_token': 'token'});
      expect(session.state.value.recordingAwaitingConfirmation, isTrue);
      engine.recordingStatus(MeetingRecordingStatus.inactive);
      expect(session.state.value.recordingAwaitingConfirmation, isFalse);
      expect(session.state.value.isRecording, isFalse);
      expect(statuses,
          [QriibRecordingStatus.active, QriibRecordingStatus.inactive]);
      await session.leave();
      http.client.close();
    });

    test('status arriving during request confirms immediately', () async {
      final engine = _FakeEngineSession();
      final http = _RecordingHttp(held: true);
      final timeouts = <bool>[];
      final session = createQriibMeetingSession(engine,
          recordings: http.client,
          roomId: 'room',
          toolToken: 'token',
          recordingConfirmationTimeout: const Duration(milliseconds: 30),
          onRecordingConfirmationTimeout: timeouts.add);
      final request = session.setRecordingEnabled(true);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(session.state.value.recordingActionInProgress, isTrue);
      await session.setRecordingEnabled(true);
      expect(http.requests, hasLength(1));
      engine.recordingStatus(MeetingRecordingStatus.active);
      http.release();
      await request;
      expect(session.state.value.recordingActionInProgress, isFalse);
      expect(session.state.value.recordingAwaitingConfirmation, isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(timeouts, isEmpty);
      await session.setRecordingEnabled(true);
      expect(http.requests, hasLength(1));
      await session.leave();
      http.client.close();
    });

    test('timeout permits retry and late event clears uncertainty', () async {
      final engine = _FakeEngineSession();
      final http = _RecordingHttp();
      final timeouts = <bool>[];
      final session = createQriibMeetingSession(engine,
          recordings: http.client,
          roomId: 'room',
          toolToken: 'token',
          recordingConfirmationTimeout: const Duration(milliseconds: 30),
          onRecordingConfirmationTimeout: timeouts.add);
      await session.setRecordingEnabled(true);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(timeouts, [true]);
      expect(session.state.value.recordingAwaitingConfirmation, isFalse);
      expect(session.state.value.recordingOutcomeUnconfirmed, isTrue);
      await session.setRecordingEnabled(true);
      expect(http.requests, hasLength(2));
      expect(session.state.value.recordingOutcomeUnconfirmed, isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(timeouts, [true, true]);
      engine.recordingStatus(MeetingRecordingStatus.active);
      expect(session.state.value.recordingOutcomeUnconfirmed, isFalse);
      await session.setRecordingEnabled(true);
      expect(http.requests, hasLength(2));
      await session.leave();
      http.client.close();
    });

    for (final retryFails in [true, false]) {
      test(
          'stale matching status does not confirm ${retryFails ? 'failed' : 'accepted'} retry',
          () async {
        final engine = _FakeEngineSession();
        final http = _RecordingHttp(held: true, fail: true);
        final timeouts = <bool>[];
        final session = createQriibMeetingSession(engine,
            recordings: http.client,
            roomId: 'room',
            toolToken: 'token',
            recordingConfirmationTimeout: const Duration(milliseconds: 30),
            onRecordingConfirmationTimeout: timeouts.add);
        engine.recordingStatus(MeetingRecordingStatus.active);
        final initial = session.setRecordingEnabled(false);
        final initialFailure = expectLater(initial, throwsA(isA<Exception>()));
        await Future<void>.delayed(const Duration(milliseconds: 10));
        http.release();
        await initialFailure;
        expect(session.state.value.recordingOutcomeUnconfirmed, isTrue);

        http.fail = retryFails;
        final retry = session.setRecordingEnabled(true);
        final failure =
            retryFails ? expectLater(retry, throwsA(isA<Exception>())) : null;
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(http.requests, hasLength(2));
        expect(http.requests.last.uri.path, endsWith('/recordings/start'));
        engine.recordingStatus(MeetingRecordingStatus.active);
        http.release();
        if (failure != null) {
          await failure;
          expect(session.state.value.recordingOutcomeUnconfirmed, isTrue);
          expect(session.state.value.recordingAwaitingConfirmation, isFalse);
        } else {
          await retry;
          expect(session.state.value.recordingAwaitingConfirmation, isTrue);
          await Future<void>.delayed(const Duration(milliseconds: 60));
          expect(timeouts, [true]);
          expect(session.state.value.recordingOutcomeUnconfirmed, isTrue);
        }
        await session.leave();
        http.client.close();
      });
    }

    test(
        'matching transition during retry confirms despite stale initial status',
        () async {
      final engine = _FakeEngineSession();
      final http = _RecordingHttp(held: true, fail: true);
      final timeouts = <bool>[];
      final session = createQriibMeetingSession(engine,
          recordings: http.client,
          roomId: 'room',
          toolToken: 'token',
          recordingConfirmationTimeout: const Duration(milliseconds: 30),
          onRecordingConfirmationTimeout: timeouts.add);
      engine.recordingStatus(MeetingRecordingStatus.active);
      final initial = session.setRecordingEnabled(false);
      final initialFailure = expectLater(initial, throwsA(isA<Exception>()));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      http.release();
      await initialFailure;
      expect(session.state.value.recordingOutcomeUnconfirmed, isTrue);
      http.fail = false;
      final retry = session.setRecordingEnabled(true);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(http.requests, hasLength(2));
      engine.recordingStatus(MeetingRecordingStatus.inactive);
      engine.recordingStatus(MeetingRecordingStatus.active);
      http.release();
      await retry;
      expect(session.state.value.recordingAwaitingConfirmation, isFalse);
      expect(session.state.value.recordingOutcomeUnconfirmed, isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(timeouts, isEmpty);
      await session.leave();
      http.client.close();
    });

    test('leave cancels pending timeout and ignores later events', () async {
      final engine = _FakeEngineSession();
      final http = _RecordingHttp();
      final statuses = <QriibRecordingStatus>[];
      final timeouts = <bool>[];
      final session = createQriibMeetingSession(engine,
          recordings: http.client,
          roomId: 'room',
          toolToken: 'token',
          recordingConfirmationTimeout: const Duration(milliseconds: 30),
          onRecordingStatusChanged: statuses.add,
          onRecordingConfirmationTimeout: timeouts.add);
      await session.setRecordingEnabled(true);
      await session.leave();
      await session.leave();
      engine.recordingStatus(MeetingRecordingStatus.active);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      await session.setRecordingEnabled(false);
      expect(engine.leaveCalls, 1);
      expect(http.requests, hasLength(1));
      expect(statuses, isEmpty);
      expect(timeouts, isEmpty);
      http.client.close();
    });

    test('leave during HTTP request suppresses confirmation', () async {
      final engine = _FakeEngineSession();
      final http = _RecordingHttp(held: true);
      final timeouts = <bool>[];
      final session = createQriibMeetingSession(engine,
          recordings: http.client,
          roomId: 'room',
          toolToken: 'token',
          recordingConfirmationTimeout: const Duration(milliseconds: 30),
          onRecordingConfirmationTimeout: timeouts.add);
      final request = session.setRecordingEnabled(true);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await session.leave();
      http.release();
      await request;
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(timeouts, isEmpty);
      expect(http.requests, hasLength(1));
      http.client.close();
    });

    test('callback exceptions are isolated and statuses deduplicated',
        () async {
      final engine = _FakeEngineSession();
      final http = _RecordingHttp();
      final statuses = <QriibRecordingStatus>[];
      final session = createQriibMeetingSession(engine,
          recordings: http.client,
          roomId: 'room',
          toolToken: 'token',
          recordingConfirmationTimeout: const Duration(milliseconds: 30),
          onRecordingStatusChanged: (status) {
        statuses.add(status);
        throw StateError('callback');
      }, onRecordingConfirmationTimeout: (_) {
        throw StateError('callback');
      });
      engine.recordingStatus(MeetingRecordingStatus.inactive);
      engine.recordingStatus(MeetingRecordingStatus.inactive);
      expect(statuses, [QriibRecordingStatus.inactive]);
      await session.setRecordingEnabled(true);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(session.state.value.recordingOutcomeUnconfirmed, isTrue);
      engine.recordingStatus(MeetingRecordingStatus.active);
      expect(statuses,
          [QriibRecordingStatus.inactive, QriibRecordingStatus.active]);
      expect(session.state.value.recordingOutcomeUnconfirmed, isFalse);
      await session.leave();
      http.client.close();
    });
  });
}

class _FakeEngineSession implements MeetingEngineSession {
  final stateNotifier = ValueNotifier(
    const MeetingSessionState(
      participants: <MeetingParticipant>[
        MeetingParticipant(id: 'local', label: 'You', isLocal: true),
      ],
    ),
  );
  void recordingStatus(MeetingRecordingStatus status) {
    stateNotifier.value =
        MeetingSessionState(participants: const [], recordingStatus: status);
  }

  final cameraCalls = <bool>[];
  final microphoneCalls = <bool>[];
  final screenShareCalls = <bool>[];
  int switchCameraCalls = 0;
  int leaveCalls = 0;
  Completer<void>? pendingLeave;

  @override
  ValueListenable<MeetingSessionState> get state => stateNotifier;

  @override
  Future<void> leave() async {
    leaveCalls++;
    await pendingLeave?.future;
  }

  @override
  Future<void> setCameraEnabled(bool enabled) async => cameraCalls.add(enabled);

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async =>
      microphoneCalls.add(enabled);

  @override
  Future<void> setScreenShareEnabled(bool enabled) async =>
      screenShareCalls.add(enabled);

  @override
  Future<void> switchCamera() async => switchCameraCalls++;

  @override
  Future<void> selectAudioInput(QriibAudioDevice device) async {}

  @override
  Future<void> selectAudioOutput(QriibAudioDevice device) async {}

  @override
  Future<void> setSpeakerphoneOn(bool enabled) async {}

  @override
  Widget videoViewFor(MeetingParticipant participant) =>
      const ColoredBox(color: Colors.black);
}

class _RecordingHttp {
  _RecordingHttp({this.held = false, this.fail = false}) {
    final dio = Dio();
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      requests.add(options);
      if (held) {
        _pending = () => fail
            ? handler.reject(
                DioException(requestOptions: options, message: 'failure'))
            : handler.resolve(Response<dynamic>(
                requestOptions: options, statusCode: 200, data: {'ok': true}));
      } else {
        handler.resolve(Response<dynamic>(
            requestOptions: options, statusCode: 200, data: {'ok': true}));
      }
    }));
    client = QriibRecordings(
        baseUrl: 'https://example.test',
        apiKey: 'key',
        secretKey: 'secret',
        dio: dio);
  }
  final bool held;
  bool fail;
  final requests = <RequestOptions>[];
  late final QriibRecordings client;
  void Function()? _pending;
  void release() => _pending!();
}
