import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/src/engine/meeting_engine.dart';

void main() {
  test('internal meeting state preserves media control defaults', () {
    const state = MeetingSessionState(participants: <MeetingParticipant>[]);

    expect(state.cameraEnabled, isTrue);
    expect(state.microphoneEnabled, isTrue);
  });
}
