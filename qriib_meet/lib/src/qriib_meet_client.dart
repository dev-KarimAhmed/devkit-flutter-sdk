import 'package:dio/dio.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import 'analytics/qriib_analytics.dart';
import 'core/qriib_credentials.dart';
import 'http/qriib_api_transport.dart';
import 'meetings/qriib_meetings.dart';
import 'projects/qriib_projects.dart';
import 'recordings/qriib_recordings.dart';
import 'rooms/qriib_rooms.dart';

/// The Qriib client for room, meeting, and management APIs.
class QriibMeetClient {
  QriibMeetClient._(QriibApiTransport transport)
      : _transport = transport,
        rooms = QriibRooms(transport),
        meetings = QriibMeetings(transport),
        analytics = QriibAnalytics(transport),
        projects = QriibProjects(transport),
        recordings = QriibRecordings(transport);

  /// Creates a project-scoped client.
  factory QriibMeetClient.withProjectCredentials({
    required String apiKey,
    required String secretKey,
    String? baseUrl,
    bool enableNetworkLogging = true,
  }) =>
      QriibMeetClient.withCredentials(
        project: QriibProjectCredentials(apiKey: apiKey, secretKey: secretKey),
        baseUrl: baseUrl,
        enableNetworkLogging: enableNetworkLogging,
      );

  /// Creates a client that may use organization and project credentials.
  factory QriibMeetClient.withCredentials({
    QriibOrganizationCredentials? organization,
    QriibProjectCredentials? project,
    String? baseUrl,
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
    );
  }

  final QriibApiTransport _transport;
  final QriibRooms rooms;
  final QriibMeetings meetings;
  final QriibAnalytics analytics;
  final QriibProjects projects;
  final QriibRecordings recordings;

  /// Releases the client-owned network resources.
  void close() => _transport.close();
}
