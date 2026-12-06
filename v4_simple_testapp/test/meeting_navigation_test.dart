import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wesal/qriib_wesal.dart';
import 'package:v4_simple_testapp/examples/example_support.dart';

void main() {
  test('passes the response room ID to recording without inventing an ID', () {
    expect(
      meetingRoomIdFromResponse({
        'data': {'room_id': 'room-1'},
      }),
      'room-1',
    );
    expect(meetingRoomIdFromResponse({'room_id': 'room-2'}), 'room-2');
    expect(
      meetingRoomIdFromResponse({
        'data': {'id': 'unrelated'},
      }),
      isNull,
    );
  });
  group('published meeting-link helpers', () {
    test('reads a final link from an API data envelope', () {
      expect(
        finalLinkFromResponse(<String, dynamic>{
          'data': <String, dynamic>{
            'final_link': 'https://meet.qriib.dev/join?token=example',
          },
        }),
        'https://meet.qriib.dev/join?token=example',
      );
    });

    test('reads a final link from a top-level response', () {
      expect(
        finalLinkFromResponse(<String, dynamic>{
          'final_link': 'https://meet.qriib.dev/join?token=example',
        }),
        'https://meet.qriib.dev/join?token=example',
      );
    });

    test('returns null when no usable final link is present', () {
      expect(
        finalLinkFromResponse(<String, dynamic>{'room_id': 'room-1'}),
        isNull,
      );
      expect(
        finalLinkFromResponse(<String, dynamic>{'final_link': ''}),
        isNull,
      );
    });
  });
}
