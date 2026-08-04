import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

void main() {
  testWidgets('default view delegates camera and microphone controls',
      (tester) async {
    final session = _FakeSession();

    await tester.pumpWidget(
      MaterialApp(home: QriibMeetingView(session: session)),
    );

    await tester.tap(find.byKey(const Key('qriib-toggle-camera')));
    await tester.tap(find.byKey(const Key('qriib-toggle-microphone')));

    expect(session.cameraCalls, <bool>[false]);
    expect(session.microphoneCalls, <bool>[false]);
    expect(find.byKey(const Key('qriib-meeting-top-bar')), findsOneWidget);
    expect(find.byKey(const Key('qriib-meeting-controls')), findsOneWidget);
  });

  testWidgets('uses supplied participant and controls builders',
      (tester) async {
    final session = _FakeSession();

    await tester.pumpWidget(
      MaterialApp(
        home: QriibMeetingView(
          session: session,
          configuration: QriibMeetingConfiguration(
            participantBuilder: (_, participant, __, ___) =>
                Text('tile:${participant.label}'),
            controlsBuilder: (_, __, ___) => const Text('custom controls'),
          ),
        ),
      ),
    );

    expect(find.text('tile:You'), findsOneWidget);
    expect(find.text('custom controls'), findsOneWidget);
  });

  testWidgets('leave callback can cancel the default leave action',
      (tester) async {
    final session = _FakeSession();

    await tester.pumpWidget(
      MaterialApp(
        home: QriibMeetingView(
          session: session,
          configuration: QriibMeetingConfiguration(
            onLeaveRequested: (_) async => false,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('qriib-leave-meeting')));
    await tester.pump();

    expect(session.leaveCalls, 0);
  });
}

class _FakeSession implements QriibMeetingSession {
  final stateNotifier = ValueNotifier(
    const QriibMeetingState(
      participants: <QriibMeetingParticipant>[
        QriibMeetingParticipant(id: 'local', label: 'You', isLocal: true),
      ],
    ),
  );
  final cameraCalls = <bool>[];
  final microphoneCalls = <bool>[];
  int leaveCalls = 0;

  @override
  ValueListenable<QriibMeetingState> get state => stateNotifier;

  @override
  Future<void> leave() async => leaveCalls++;

  @override
  Future<void> setCameraEnabled(bool enabled) async => cameraCalls.add(enabled);

  @override
  Future<void> setMicrophoneEnabled(bool enabled) async =>
      microphoneCalls.add(enabled);

  @override
  Widget videoViewFor(QriibMeetingParticipant participant) =>
      const ColoredBox(color: Colors.black);
}
