import '../http/qriib_api_transport.dart';

/// Recording API entry point.
class QriibRecordings {
  const QriibRecordings(this._transport);

  final QriibApiTransport _transport;

  /// Returns the recording payload associated with [roomId].
  Future<Map<String, dynamic>> getRecord({required String roomId}) =>
      _request('/recordings/get_record', query: {'room_id': roomId});

  /// Returns the service payload for [recordingId].
  Future<Map<String, dynamic>> getRecordingLink({
    required String recordingId,
  }) =>
      _request('/recordings/get_recording_link/$recordingId');

  /// Returns all recording payloads associated with [projectId].
  Future<Map<String, dynamic>> getRecords({required String projectId}) =>
      _request('/recordings/get_records', query: {'project_id': projectId});

  Future<Map<String, dynamic>> _request(
    String path, {
    Map<String, dynamic>? query,
  }) =>
      _transport.request(
        scope: QriibCredentialScope.project,
        method: 'GET',
        path: path,
        queryParameters: query,
        signed: false,
      );
}
