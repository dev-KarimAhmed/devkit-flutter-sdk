import 'package:vcloud/vcloud.dart';

import 'meetings/qriib_meetings.dart';
import 'rooms/qriib_rooms.dart';

/// A project-scoped V.cloud client with room and meeting capabilities.
class QriibMeetClient {
  QriibMeetClient(VCloudClient vcloud)
      : rooms = QriibRooms(vcloud.rooms),
        meetings = QriibMeetings();

  final QriibRooms rooms;
  final QriibMeetings meetings;
}
