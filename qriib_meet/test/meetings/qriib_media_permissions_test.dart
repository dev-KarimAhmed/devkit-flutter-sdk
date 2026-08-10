import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/src/meetings/qriib_media_permissions.dart';

void main() {
  test('requests camera and microphone before a meeting starts', () async {
    final requester = _RecordingRequester(
      cameraGranted: true,
      microphoneGranted: false,
    );

    final access = await requestQriibMeetingMediaAccess(requester: requester);

    expect(requester.requested, ['camera', 'microphone']);
    expect(access.cameraGranted, isTrue);
    expect(access.microphoneGranted, isFalse);
  });

  test('requests only the selected media input for an in-meeting toggle',
      () async {
    final requester = _RecordingRequester(
      cameraGranted: true,
      microphoneGranted: true,
    );

    final granted = await requestQriibMeetingMediaPermission(
      QriibMeetingMediaSource.camera,
      requester: requester,
    );

    expect(granted, isTrue);
    expect(requester.requested, ['camera']);
  });
}

class _RecordingRequester implements QriibMediaPermissionRequester {
  _RecordingRequester({
    required this.cameraGranted,
    required this.microphoneGranted,
  });

  final bool cameraGranted;
  final bool microphoneGranted;
  final List<String> requested = [];

  @override
  Future<bool> requestCamera() async {
    requested.add('camera');
    return cameraGranted;
  }

  @override
  Future<bool> requestMicrophone() async {
    requested.add('microphone');
    return microphoneGranted;
  }
}
