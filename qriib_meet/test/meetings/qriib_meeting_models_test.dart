import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

void main() {
  test('meeting state exposes Qriib-only participant data', () {
    const state = QriibMeetingState(
      connection: QriibMeetingConnection.connected,
      isCameraEnabled: true,
      isMicrophoneEnabled: true,
      participants: [QriibMeetingParticipant(id: 'ada', name: 'Ada')],
    );

    expect(state.participants.single.name, 'Ada');
    expect(state.isCameraEnabled, isTrue);
  });
}
