import 'package:dio/dio.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:vcloud/vcloud.dart';

import 'meetings/qriib_meetings.dart';
import 'rooms/qriib_rooms.dart';

/// A project-scoped V.cloud client with room and meeting capabilities.
class QriibMeetClient {
  QriibMeetClient(VCloudClient vcloud) : this._(vcloud);

  QriibMeetClient._(VCloudClient vcloud, {VCloudClient? ownedVCloud})
      : _ownedVCloud = ownedVCloud,
        rooms = QriibRooms(vcloud.rooms),
        meetings = QriibMeetings();

  /// Creates a project-scoped client and owns all HTTP configuration.
  ///
  /// The optional logger prints coloured request and response summaries while
  /// keeping request headers and bodies out of logs.
  factory QriibMeetClient.withProjectCredentials({
    required String apiKey,
    required String secretKey,
    String? baseUrl,
    bool enableNetworkLogging = true,
  }) {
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
    final vcloud = VCloudClient(
      dio: dio,
      baseUrl: baseUrl,
      project: VCloudProjectCredentials(apiKey: apiKey, secretKey: secretKey),
    );
    return QriibMeetClient._(vcloud, ownedVCloud: vcloud);
  }

  final VCloudClient? _ownedVCloud;
  final QriibRooms rooms;
  final QriibMeetings meetings;

  /// Disposes the HTTP client when this instance created it.
  void close() => _ownedVCloud?.close();
}
