/// Optional local camera selection supported by a preview session.
abstract interface class QriibCameraSelector {
  Future<void> selectVideoInput(String deviceId);
}
