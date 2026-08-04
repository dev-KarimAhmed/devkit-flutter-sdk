import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/src/engine/meeting_engine.dart';
import 'package:qriib_meet/src/meetings/qriib_meeting_session.dart';

void main() {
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
}

class _FakeEngineSession implements MeetingEngineSession {
  final stateNotifier = ValueNotifier(
    const MeetingSessionState(
      participants: <MeetingParticipant>[
        MeetingParticipant(id: 'local', label: 'You', isLocal: true),
      ],
    ),
  );
  final cameraCalls = <bool>[];
  final microphoneCalls = <bool>[];
  int leaveCalls = 0;

  @override
  ValueListenable<MeetingSessionState> get state => stateNotifier;

  @override
  Future<void> leave() async => leaveCalls++;

  @override
  Future<void> setCameraEnabled(bool enabled) async => cameraCalls.add(enabled);

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async =>
      microphoneCalls.add(enabled);

  @override
  Widget videoViewFor(MeetingParticipant participant) =>
      const ColoredBox(color: Colors.black);
}
