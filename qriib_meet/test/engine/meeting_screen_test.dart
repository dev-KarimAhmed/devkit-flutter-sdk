import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/src/engine/meeting_engine.dart';
import 'package:qriib_meet/src/engine/meeting_screen.dart';

void main() {
  testWidgets('camera and microphone controls delegate to the session',
      (tester) async {
    final session = _FakeSession();

    await tester.pumpWidget(
      MaterialApp(home: MeetingScreen(session: session)),
    );

    await tester.tap(find.byKey(const Key('qriib-toggle-camera')));
    await tester.tap(find.byKey(const Key('qriib-toggle-microphone')));

    expect(session.cameraCalls, <bool>[false]);
    expect(session.microphoneCalls, <bool>[false]);
  });
}

class _FakeSession implements MeetingEngineSession {
  final stateNotifier = ValueNotifier(
    const MeetingSessionState(
      participants: <MeetingParticipant>[
        MeetingParticipant(id: 'local', label: 'You', isLocal: true),
      ],
    ),
  );
  final cameraCalls = <bool>[];
  final microphoneCalls = <bool>[];

  @override
  ValueListenable<MeetingSessionState> get state => stateNotifier;

  @override
  Future<void> leave() async {}

  @override
  Future<void> setCameraEnabled(bool enabled) async => cameraCalls.add(enabled);

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async =>
      microphoneCalls.add(enabled);

  @override
  Widget videoViewFor(MeetingParticipant participant) =>
      const ColoredBox(color: Colors.black);
}
