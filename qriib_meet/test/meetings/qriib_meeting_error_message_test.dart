import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/src/meetings/qriib_media_permissions.dart';

void main() {
  test('hides engine details when a local media track cannot start', () {
    expect(
      qriibMediaStartFailureMessage(
        'LiveKit Exception: [TrackCreateException] Failed to create stream',
        source: QriibMeetingMediaSource.camera,
      ),
      'Unable to start the camera. Check camera permission and try again.',
    );
  });
}
