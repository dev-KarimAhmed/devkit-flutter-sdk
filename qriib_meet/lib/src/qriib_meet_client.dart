import 'package:dio/dio.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import 'core/qriib_credentials.dart';
import 'http/qriib_api_transport.dart';
import 'meetings/qriib_meetings.dart';
import 'recordings/qriib_recordings.dart';
import 'rooms/qriib_rooms.dart';

/// Qriib client for room management and embedded meetings.
class QriibMeetClient {
  QriibMeetClient._(QriibApiTransport transport,
      {required QriibRecordings? recordings})
      : _transport = transport,
        _recordings = recordings,
        rooms = QriibRooms(transport),
        meetings = QriibMeetings(recordings: recordings);

  /// Creates room and meeting services using project authentication.
  ///
  /// [baseUrl] defaults to `https://api.qriib.dev/api/v4`. The room transport
  /// appends `/api/v4` to a URL with no non-root path; an explicit path is
  /// retained. The recording service derives its V5 URL separately. This URL
  /// does not configure the meeting media connection.
  ///
  /// [enableNetworkLogging] defaults to true for room HTTP requests. The logger
  /// omits headers and bodies but may log URLs and request outcomes; it does not
  /// configure logging for recording or media connections. Keep [secretKey]
  /// confidential; a secret embedded in a distributed client can be extracted.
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

  /// Creates services with organization credentials, project credentials, or both.
  ///
  /// Throws [ArgumentError] if neither credential set is supplied. Room
  /// operations require [project]; [organization] is not a fallback. An
  /// organization-only client can join from a final link but does not supply a
  /// recording service to meetings.
  ///
  /// [baseUrl] and [enableNetworkLogging] behave as in
  /// [QriibMeetClient.withProjectCredentials]. Credentials are held in memory,
  /// are not validated here, and must be protected by the caller.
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
      dio.interceptors.add(PrettyDioLogger(
        requestHeader: false,
        requestBody: false,
        responseHeader: false,
        responseBody: false,
      ));
    }
    final resolvedBaseUrl = baseUrl ?? 'https://api.qriib.dev/api/v4';
    // Recording requests are signed with the project credentials; without
    // them the meeting does not offer the Record control.
    final recordingClient = project == null
        ? null
        : QriibRecordings(
            baseUrl: resolvedBaseUrl,
            apiKey: project.apiKey,
            secretKey: project.secretKey,
          );
    return QriibMeetClient._(
      QriibApiTransport(
        dio: dio,
        baseUrl: resolvedBaseUrl,
        organization: organization,
        project: project,
      ),
      recordings: recordingClient,
    );
  }

  final QriibApiTransport _transport;
  final QriibRecordings? _recordings;

  /// Project-scoped room operations; requests require project credentials.
  final QriibRooms rooms;

  /// Meeting navigation and media entry point, with recording when configured.
  final QriibMeetings meetings;

  /// Closes the room and recording HTTP clients.
  ///
  /// This does not leave active media sessions or dismiss meeting routes.
  /// Do not issue further HTTP operations through this client after closing it.
  void close() {
    _transport.close();
    _recordings?.close();
  }
}
