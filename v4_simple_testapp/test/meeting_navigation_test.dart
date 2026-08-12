import 'package:flutter_test/flutter_test.dart';
import 'package:v4_simple_testapp/features/meetings/meeting_navigation.dart';

void main() {
  test('reads a final link and room ID from a room response', () {
    final details = meetingDetailsFromResponse(<String, dynamic>{
      'final_link': 'https://meet.qriib.dev/join?token=example',
      'room_id': 'room-123',
    });

    expect(details.finalLink, 'https://meet.qriib.dev/join?token=example');
    expect(details.roomId, 'room-123');
  });

  test('uses a known room ID when the response does not return one', () {
    final details = meetingDetailsFromResponse(<String, dynamic>{
      'final_link': 'https://meet.qriib.dev/join?token=x',
    }, fallbackRoomId: 'room-from-form');

    expect(details.roomId, 'room-from-form');
  });

  test('rejects a response without a meeting link', () {
    expect(
      () => meetingDetailsFromResponse(<String, dynamic>{'room_id': 'room-1'}),
      throwsA(isA<MeetingLinkMissingException>()),
    );
  });
}
