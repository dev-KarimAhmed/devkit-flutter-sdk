import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

void main() {
  late QriibSystemSessionCoordinator session;
  late List<String> calls;
  var locked = false;
  setUp(() {
    calls = [];
    locked = false;
    session = QriibSystemSessionCoordinator(
        microphoneEnabled: true,
        cameraEnabled: true,
        microphone: (v) async {
          calls.add('mic:$v');
        },
        camera: (v) async {
          calls.add('camera:$v');
        },
        playback: (v) async {
          calls.add('playback:$v');
        },
        stopShare: () async {
          calls.add('stopShare');
        },
        leave: () async {},
        allowed: (_) => !locked);
  });
  test('host UI follows observed media changes and suppresses duplicates', () {
    var microphone = true;
    final events = <QriibSystemSessionState>[];
    final observed = QriibSystemSessionCoordinator(
        microphoneEnabled: true,
        cameraEnabled: false,
        microphone: (_) async {},
        camera: (_) async {},
        playback: (_) async {},
        stopShare: () async {},
        leave: () async {},
        allowed: (_) => true,
        observedMicrophone: () => microphone,
        observedCamera: () => false,
        onChanged: events.add);
    observed.publishObservedState();
    microphone = false;
    observed.publishObservedState();
    observed.publishObservedState();
    expect(events.length, 2);
    expect(events.last.muted, true);
    observed.dispose();
  });
  tearDown(() => session.dispose());
  test(
      'hold suspends both directions and screen share; user mute while held persists',
      () async {
    await session.setHeld(true);
    expect(
        calls,
        containsAll(
            ['mic:false', 'camera:false', 'playback:false', 'stopShare']));
    calls.clear();
    await session.setMuted(true);
    await session.setCamera(false);
    expect(calls, isEmpty);
    await session.setHeld(false);
    expect(calls, ['playback:true', 'mic:false', 'camera:false']);
    expect(session.held, false);
  });
  test('rapid native hold/resume serializes and respects new server locks',
      () async {
    final hold = session.setHeld(true);
    locked = true;
    final resume = session.setHeld(false);
    await Future.wait([hold, resume]);
    expect(calls.where((c) => c == 'mic:true'), isEmpty);
    expect(calls.where((c) => c == 'camera:true'), isEmpty);
  });
  test('interruption end requires explicit resume, never automatically unmutes',
      () async {
    await session.requireRecovery(true);
    expect(session.held, true);
    expect(session.recoveryRequired, true);
    expect(calls, isNot(contains('mic:true')));
    await session.setHeld(false);
    expect(session.recoveryRequired, false);
    expect(calls, contains('mic:true'));
  });
}
