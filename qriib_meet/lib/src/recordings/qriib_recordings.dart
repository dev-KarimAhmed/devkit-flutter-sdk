import '../core/qriib_api_exception.dart';
import '../http/qriib_api_transport.dart';
import '../http/qriib_recorder_transport.dart';

/// Recording API entry point.
class QriibRecordings {
  const QriibRecordings(this._transport, {QriibRecorderTransport? recorder})
      : _recorder = recorder;

  final QriibApiTransport _transport;
  final QriibRecorderTransport? _recorder;

  /// Requests recording start. Completion means HTTP 202 acceptance only.
  ///
  /// Requires a configured recorder API root, the recorder's meeting ID, and
  /// its authorized tool token (not a project key or media token).
  Future<void> startRecording({
    required String meetingId,
    required String toolToken,
  }) async =>
      _configuredRecorder.startRecording(
        meetingId: meetingId,
        toolToken: toolToken,
      );

  /// Requests recording stop. Completion does not mean the file is ready.
  ///
  /// Requires the same recorder configuration and authorization as start.
  Future<void> stopRecording({
    required String meetingId,
    required String toolToken,
  }) async =>
      _configuredRecorder.stopRecording(
        meetingId: meetingId,
        toolToken: toolToken,
      );

  QriibRecorderTransport get _configuredRecorder =>
      _recorder ??
      (throw const QriibApiException(
        'Configure recorderBaseUrl on QriibMeetClient to control recordings.',
      ));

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
      );
}
