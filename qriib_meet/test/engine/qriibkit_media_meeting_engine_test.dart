import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/src/engine/final_link_parser.dart';
import 'package:qriib_wiisaal/src/engine/media_meeting_engine.dart';
import 'package:qriib_wiisaal/src/engine/meeting_engine.dart';
import 'package:qriib_wiisaal/src/meetings/qriib_meet_exception.dart';
import 'package:qriib_wiisaal/src/meetings/qriib_meeting_events.dart';

void main() {
  test(
      'event handler is attached before connecting and retained through cleanup',
      () async {
    final events = <QriibMeetingEvent>[];
    final room = _EventRoom();
    final session =
        await MediaMeetingEngine(roomFactory: () => room, onEvent: events.add)
            .connect(_credentials('token'));
    expect(events.single.name, 'RoomConnectedEvent');
    await session.leave();
    expect(events.last.name, 'RoomDisconnectedEvent');
  });
  test('optional recording source publishes status and stops after leave',
      () async {
    final room = _RecordingRoom();
    final session = await MediaMeetingEngine(roomFactory: () => room)
        .connect(_credentials('token'));
    expect(session.state.value.recordingStatus, MeetingRecordingStatus.unknown);
    room.publishRecording(MeetingRecordingStatus.active);
    expect(session.state.value.recordingStatus, MeetingRecordingStatus.active);
    room.publishRecording(MeetingRecordingStatus.inactive);
    expect(
        session.state.value.recordingStatus, MeetingRecordingStatus.inactive);
    room.publishRecording(MeetingRecordingStatus.unknown);
    expect(session.state.value.recordingStatus, MeetingRecordingStatus.unknown);
    await session.leave();
    expect(room.listenerCount, 0);
    room.publishRecording(MeetingRecordingStatus.active);
  });

  test('room without recording capability reports unknown', () async {
    final session = await MediaMeetingEngine(roomFactory: _FakeQriibKitRoom.new)
        .connect(_credentials('token'));
    expect(session.state.value.recordingStatus, MeetingRecordingStatus.unknown);
    await session.leave();
  });

  test('connect forwards Qriib signal URL and token and enables local media',
      () async {
    final room = _FakeQriibKitRoom();
    final engine = MediaMeetingEngine(roomFactory: () => room);

    await engine.connect(_credentials('connection-secret'));

    expect(room.connectedUrl, 'https://meet.qriib.live/');
    expect(room.connectedToken, 'connection-secret');
    expect(room.cameraCalls, <bool>[true]);
    expect(room.microphoneCalls, <bool>[true]);
  });

  test('adapter maps local and remote QriibKit participants and updates',
      () async {
    final room = _FakeQriibKitRoom(
      participants: const <QriibKitParticipantData>[
        QriibKitParticipantData(
          id: 'local-id',
          name: '',
          isLocal: true,
        ),
        QriibKitParticipantData(
          id: 'remote-id',
          name: 'Remote guest',
          isLocal: false,
        ),
      ],
    );
    final session = await MediaMeetingEngine(roomFactory: () => room)
        .connect(_credentials('token'));

    expect(
      session.state.value.participants,
      <Matcher>[
        isA<MeetingParticipant>()
            .having((participant) => participant.id, 'id', 'local-id')
            .having((participant) => participant.label, 'label', 'You')
            .having((participant) => participant.isLocal, 'isLocal', isTrue),
        isA<MeetingParticipant>()
            .having((participant) => participant.id, 'id', 'remote-id')
            .having(
              (participant) => participant.label,
              'label',
              'Remote guest',
            )
            .having((participant) => participant.isLocal, 'isLocal', isFalse),
      ],
    );

    room.publishParticipants(const <QriibKitParticipantData>[
      QriibKitParticipantData(
        id: 'remote-two',
        name: '',
        isLocal: false,
      ),
    ]);

    expect(session.state.value.participants.single.id, 'remote-two');
    expect(session.state.value.participants.single.label, 'remote-two');
    expect(session.state.value.participants.single.isLocal, isFalse);
  });

  test('video view selects the requested QriibKit participant track', () async {
    final room = _FakeQriibKitRoom(
      participants: const <QriibKitParticipantData>[
        QriibKitParticipantData(
          id: 'local-id',
          name: '',
          isLocal: true,
        ),
        QriibKitParticipantData(
          id: 'remote-id',
          name: 'Remote guest',
          isLocal: false,
        ),
      ],
    );
    final session = await MediaMeetingEngine(
      roomFactory: () => room,
      videoViewFactory: (track) => Text('video:${track.value}'),
    ).connect(_credentials('token'));
    final participant = session.state.value.participants
        .where((participant) => !participant.isLocal)
        .single;

    final selected = session.videoViewFor(participant);
    final missing = session.videoViewFor(
      const MeetingParticipant(
        id: 'missing-id',
        label: 'Missing',
        isLocal: false,
      ),
    );

    expect(selected,
        isA<Text>().having((widget) => widget.data, 'data', 'video:remote-id'));
    expect(
      missing,
      isA<ColoredBox>().having(
        (widget) => widget.color,
        'color',
        Colors.black,
      ),
    );
  });

  test('session controls update QriibKit local media and state', () async {
    final room = _FakeQriibKitRoom();
    final session = await MediaMeetingEngine(roomFactory: () => room)
        .connect(_credentials('token'));

    await session.setCameraEnabled(false);
    await session.setMicrophoneEnabled(false);

    expect(room.cameraCalls, <bool>[true, false]);
    expect(room.microphoneCalls, <bool>[true, false]);
    expect(session.state.value.cameraEnabled, isFalse);
    expect(session.state.value.microphoneEnabled, isFalse);
  });

  test('leave disconnects and disposes the QriibKit room exactly once',
      () async {
    final room = _FakeQriibKitRoom();
    final session = await MediaMeetingEngine(roomFactory: () => room)
        .connect(_credentials('token'));

    await session.leave();
    await session.leave();

    expect(room.disconnectCalls, 1);
    expect(room.disposeCalls, 1);
    expect(room.listenerCount, 0);
  });

  test('adapter error is Qriib named and never contains the token', () async {
    const connectionToken = 'do-not-expose-this-token';
    final room = _FakeQriibKitRoom(
      connectError: StateError('connection rejected: $connectionToken'),
    );
    final engine = MediaMeetingEngine(roomFactory: () => room);

    await expectLater(
      engine.connect(_credentials(connectionToken)),
      throwsA(
        isA<QriibMeetException>()
            .having((error) => error.message, 'message', contains('Qriib'))
            .having(
              (error) => error.message,
              'message',
              isNot(contains(connectionToken)),
            ),
      ),
    );
    expect(room.disposeCalls, 1);
  });

  test('room factory errors are Qriib named and never contain the token',
      () async {
    const connectionToken = 'factory-must-not-expose-this-token';
    final engine = MediaMeetingEngine(
      roomFactory: () => throw StateError('factory rejected: $connectionToken'),
    );

    await expectLater(
      engine.connect(_credentials(connectionToken)),
      throwsA(_sanitizedQriibError(connectionToken)),
    );
  });

  test('connect rejects a missing local participant with a sanitized error',
      () async {
    const connectionToken = 'missing-local-secret';
    final room = _FakeQriibKitRoom(
      participants: const <QriibKitParticipantData>[
        QriibKitParticipantData(
          id: 'remote-id',
          name: 'Remote guest',
          isLocal: false,
        ),
      ],
    );
    final engine = MediaMeetingEngine(roomFactory: () => room);

    await expectLater(
      engine.connect(_credentials(connectionToken)),
      throwsA(_sanitizedQriibError(connectionToken)),
    );
    expect(room.cameraCalls, isEmpty);
    expect(room.microphoneCalls, isEmpty);
    expect(room.disconnectCalls, 1);
    expect(room.disposeCalls, 1);
  });

  test('leave attempts every cleanup once and caches a sanitized failure',
      () async {
    const connectionToken = 'teardown-secret';
    final room = _FakeQriibKitRoom(
      removeListenerError: StateError('remove: $connectionToken'),
      disconnectError: StateError('disconnect: $connectionToken'),
      disposeError: StateError('dispose: $connectionToken'),
    );
    final session = await MediaMeetingEngine(roomFactory: () => room)
        .connect(_credentials(connectionToken));
    final state = session.state;

    await expectLater(
      session.leave(),
      throwsA(_sanitizedQriibError(connectionToken)),
    );
    await expectLater(
      session.leave(),
      throwsA(_sanitizedQriibError(connectionToken)),
    );

    expect(room.removeListenerCalls, 1);
    expect(room.disconnectCalls, 1);
    expect(room.disposeCalls, 1);
    expect(room.listenerCount, 0);
    expect(() => state.addListener(() {}), throwsFlutterError);
  });

  test('video lookup errors are Qriib named and never contain the token',
      () async {
    const connectionToken = 'video-lookup-secret';
    final room = _FakeQriibKitRoom(
      videoLookupError: StateError('lookup: $connectionToken'),
    );
    final session = await MediaMeetingEngine(roomFactory: () => room)
        .connect(_credentials(connectionToken));

    expect(
      () => session.videoViewFor(session.state.value.participants.single),
      throwsA(_sanitizedQriibError(connectionToken)),
    );
  });

  test('video renderer factory errors never expose the token', () async {
    const connectionToken = 'video-render-secret';
    final room = _FakeQriibKitRoom();
    final session = await MediaMeetingEngine(
      roomFactory: () => room,
      videoViewFactory: (_) =>
          throw StateError('render failed: $connectionToken'),
    ).connect(_credentials(connectionToken));

    expect(
      () => session.videoViewFor(session.state.value.participants.single),
      throwsA(_sanitizedQriibError(connectionToken)),
    );
  });

  test('engine session reflects room disconnection', () async {
    final room = _FakeQriibKitRoom();
    final session = await MediaMeetingEngine(roomFactory: () => room)
        .connect(_credentials('disconnect-test'));

    expect(session.state.value.isDisconnected, isFalse);

    room.triggerDisconnect();
    expect(session.state.value.isDisconnected, isTrue);
  });

  test('engine session uses supplied localUserName for local participant label',
      () async {
    final room = _FakeQriibKitRoom();
    final session = await MediaMeetingEngine(roomFactory: () => room).connect(
      _credentials('user-name-test'),
      localUserName: 'Kareem',
    );

    expect(session.state.value.participants.first.label, 'Kareem');
  });
}

Matcher _sanitizedQriibError(String secret) => isA<QriibMeetException>()
    .having((error) => error.message, 'message', contains('Qriib'))
    .having((error) => error.message, 'message', isNot(contains(secret)));

EngineJoinCredentials _credentials(String token) => EngineJoinCredentials(
      token,
      DateTime.now().add(const Duration(hours: 1)),
    );

class _RecordingRoom extends _FakeQriibKitRoom
    implements QriibKitRecordingStatusSource {
  @override
  MeetingRecordingStatus recordingStatus = MeetingRecordingStatus.unknown;

  void publishRecording(MeetingRecordingStatus status) {
    recordingStatus = status;
    for (final listener in List<VoidCallback>.of(_listeners)) {
      listener();
    }
  }
}

class _EventRoom extends _FakeQriibKitRoom implements QriibKitEventSource {
  void Function(QriibMeetingEvent)? handler;
  @override
  void setEventHandler(void Function(QriibMeetingEvent)? value) =>
      handler = value;
  @override
  Future<void> connect(String signalUrl, String connectionToken) async {
    handler?.call(
        QriibMeetingEvent(QriibEventChannel.media, 'RoomConnectedEvent'));
    await super.connect(signalUrl, connectionToken);
  }

  @override
  Future<void> dispose() async {
    await super.dispose();
    handler?.call(
        QriibMeetingEvent(QriibEventChannel.media, 'RoomDisconnectedEvent'));
  }
}

class _FakeQriibKitRoom implements QriibKitRoom {
  _FakeQriibKitRoom({
    List<QriibKitParticipantData> participants = const [
      QriibKitParticipantData(
        id: 'local-id',
        name: '',
        isLocal: true,
      ),
    ],
    this.connectError,
    this.removeListenerError,
    this.disconnectError,
    this.disposeError,
    this.videoLookupError,
  }) : _participants = participants;

  final Object? connectError;
  final Object? removeListenerError;
  final Object? disconnectError;
  final Object? disposeError;
  final Object? videoLookupError;
  final cameraCalls = <bool>[];
  final microphoneCalls = <bool>[];
  final screenShareCalls = <bool>[];
  int switchCameraCalls = 0;
  final _listeners = <VoidCallback>[];
  List<QriibKitParticipantData> _participants;
  String? connectedUrl;
  String? connectedToken;
  int disconnectCalls = 0;
  int disposeCalls = 0;
  int removeListenerCalls = 0;

  int get listenerCount => _listeners.length;

  @override
  List<QriibKitParticipantData> get participants => _participants;

  @override
  bool get hasLocalParticipant =>
      _participants.any((participant) => participant.isLocal);

  @override
  bool isDisconnected = false;

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  Future<void> connect(String signalUrl, String connectionToken) async {
    connectedUrl = signalUrl;
    connectedToken = connectionToken;
    if (connectError case final error?) throw error;
  }

  @override
  Future<void> disconnect() async {
    disconnectCalls++;
    if (disconnectError case final error?) throw error;
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
    if (disposeError case final error?) throw error;
  }

  void publishParticipants(List<QriibKitParticipantData> participants) {
    _participants = participants;
    for (final listener in List<VoidCallback>.of(_listeners)) {
      listener();
    }
  }

  void triggerDisconnect() {
    isDisconnected = true;
    for (final listener in List<VoidCallback>.of(_listeners)) {
      listener();
    }
  }

  @override
  void removeListener(VoidCallback listener) {
    removeListenerCalls++;
    _listeners.remove(listener);
    if (removeListenerError case final error?) throw error;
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
  QriibKitVideoTrackHandle? videoTrackFor(String participantId) {
    if (videoLookupError case final error?) throw error;
    if (!_participants.any((participant) => participant.id == participantId)) {
      return null;
    }
    return QriibKitVideoTrackHandle(participantId);
  }
}
