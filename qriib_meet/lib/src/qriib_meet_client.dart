import 'package:dio/dio.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import 'analytics/qriib_analytics.dart';
import 'core/qriib_credentials.dart';
import 'http/qriib_api_transport.dart';
import 'http/qriib_recorder_transport.dart';
import 'meetings/qriib_meetings.dart';
import 'projects/qriib_projects.dart';
import 'recordings/qriib_recordings.dart';
import 'rooms/qriib_rooms.dart';

/// The Qriib client for room, meeting, and management APIs.
class QriibMeetClient {
  QriibMeetClient._(
    QriibApiTransport transport,
    QriibRecorderTransport? recorder,
    String? toolRenewalWebSocketUrl,
  )   : _transport = transport,
        _recorder = recorder,
        rooms = QriibRooms(transport),
        meetings = QriibMeetings(transport, recorder, toolRenewalWebSocketUrl),
        analytics = QriibAnalytics(transport),
        projects = QriibProjects(transport),
        recordings = QriibRecordings(transport, recorder: recorder);

  /// Creates a project-scoped client.
  ///
  /// Set [recorderBaseUrl] to an HTTPS recorder API root to enable recording
  /// start/stop commands. It is independent of the management [baseUrl].
  /// [toolRenewalWebSocketUrl] explicitly enables best-effort tool-token
  /// renewal through a trusted WSS endpoint; it is disabled by default.
  factory QriibMeetClient.withProjectCredentials({
    required String apiKey,
    required String secretKey,
    String? baseUrl,
    String? recorderBaseUrl,
    String? toolRenewalWebSocketUrl,
    bool enableNetworkLogging = true,
  }) =>
      QriibMeetClient.withCredentials(
        project: QriibProjectCredentials(apiKey: apiKey, secretKey: secretKey),
        baseUrl: baseUrl,
        recorderBaseUrl: recorderBaseUrl,
        toolRenewalWebSocketUrl: toolRenewalWebSocketUrl,
        enableNetworkLogging: enableNetworkLogging,
      );

  /// Creates a client that may use organization and project credentials.
  factory QriibMeetClient.withCredentials({
    QriibOrganizationCredentials? organization,
    QriibProjectCredentials? project,
    String? baseUrl,
    String? recorderBaseUrl,
    String? toolRenewalWebSocketUrl,
    bool enableNetworkLogging = true,
  }) {
    if (organization == null && project == null) {
      throw ArgumentError('Provide organization or project credentials.');
    }
    final dio = Dio();
    if (enableNetworkLogging) {
      dio.interceptors.add(
        PrettyDioLogger(
          requestHeader: false,
          requestBody: false,
          responseHeader: false,
          responseBody: false,
        ),
      );
    }
    return QriibMeetClient._(
      QriibApiTransport(
        dio: dio,
        baseUrl: baseUrl,
        organization: organization,
        project: project,
      ),
      recorderBaseUrl == null
          ? null
          : QriibRecorderTransport(baseUrl: recorderBaseUrl),
      toolRenewalWebSocketUrl,
    );
  }

  final QriibApiTransport _transport;
  final QriibRecorderTransport? _recorder;
  final QriibRooms rooms;
  final QriibMeetings meetings;
  final QriibAnalytics analytics;
  final QriibProjects projects;
  final QriibRecordings recordings;

  /// Releases the client-owned network resources.
  void close() {
    _transport.close();
    _recorder?.close();
  }
}
