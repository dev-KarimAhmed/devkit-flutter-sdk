import 'package:permission_handler/permission_handler.dart';

/// Private media inputs used by the embedded meeting implementation.
enum QriibMeetingMediaSource { camera, microphone }

/// Platform-independent permission boundary for the meeting implementation.
abstract interface class QriibMediaPermissionRequester {
  Future<bool> requestCamera();
  Future<bool> requestMicrophone();
}

/// The capture capabilities available when a meeting opens.
class QriibMeetingMediaAccess {
  const QriibMeetingMediaAccess({
    required this.cameraGranted,
    required this.microphoneGranted,
  });

  final bool cameraGranted;
  final bool microphoneGranted;
}

/// Requests local capture permissions before creating a camera or microphone
/// track. The room can still be joined when either permission is declined.
Future<QriibMeetingMediaAccess> requestQriibMeetingMediaAccess({
  QriibMediaPermissionRequester? requester,
  bool requestCamera = true,
}) async {
  return QriibMeetingMediaAccess(
    cameraGranted: requestCamera &&
        await requestQriibMeetingMediaPermission(
          QriibMeetingMediaSource.camera,
          requester: requester,
        ),
    microphoneGranted: await requestQriibMeetingMediaPermission(
      QriibMeetingMediaSource.microphone,
      requester: requester,
    ),
  );
}

/// Requests a single local media permission for an in-meeting control.
Future<bool> requestQriibMeetingMediaPermission(
  QriibMeetingMediaSource source, {
  QriibMediaPermissionRequester? requester,
}) {
  final permissions = requester ?? const _PermissionHandlerRequester();
  return switch (source) {
    QriibMeetingMediaSource.camera => permissions.requestCamera(),
    QriibMeetingMediaSource.microphone => permissions.requestMicrophone(),
  };
}

/// Returns a neutral, actionable message without exposing engine exceptions.
String qriibMediaStartFailureMessage(
  Object _, {
  required QriibMeetingMediaSource source,
}) =>
    switch (source) {
      QriibMeetingMediaSource.camera =>
        'Unable to start the camera. Check camera permission and try again.',
      QriibMeetingMediaSource.microphone =>
        'Unable to start the microphone. Check microphone permission and try again.',
    };

class _PermissionHandlerRequester implements QriibMediaPermissionRequester {
  const _PermissionHandlerRequester();

  @override
  Future<bool> requestCamera() async {
    final status = await Permission.camera.request();
    return status.isGranted || status.isLimited;
  }

  @override
  Future<bool> requestMicrophone() async {
    final status = await Permission.microphone.request();
    return status.isGranted || status.isLimited;
  }
}
