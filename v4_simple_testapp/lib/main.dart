import 'package:flutter/material.dart';
import 'package:qriib_wesal/qriib_wesal.dart';
import 'package:v4_simple_testapp/examples/active_room_info.dart';
import 'package:v4_simple_testapp/examples/active_rooms_info.dart';
import 'package:v4_simple_testapp/examples/end_room.dart';
import 'package:v4_simple_testapp/examples/invitation_link.dart';
import 'package:v4_simple_testapp/examples/join_room.dart';
import 'package:v4_simple_testapp/examples/past_rooms.dart';
import 'package:v4_simple_testapp/examples/quick_aroom.dart';
import 'package:v4_simple_testapp/examples/quick_vroom.dart';
import 'package:v4_simple_testapp/examples/room_status.dart';
import 'package:v4_simple_testapp/examples/scheduled_aroom.dart';
import 'package:v4_simple_testapp/examples/scheduled_vroom.dart';
import 'package:v4_simple_testapp/examples/start_scheduled_room.dart';

import 'config.dart';
import 'ui/tester_theme.dart';

void main() => runApp(const QriibTestApp());

class QriibTestApp extends StatelessWidget {
  const QriibTestApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: TesterTheme.materialTheme,
    home: const QriibTestPage(),
  );
}

class QriibTestPage extends StatefulWidget {
  const QriibTestPage({super.key});

  @override
  State<QriibTestPage> createState() => _QriibTestPageState();
}

class _QriibTestPageState extends State<QriibTestPage> {
  late final QriibMeetClient qriib;

  @override
  void initState() {
    super.initState();
    // _client = QriibMeetClient.withCredentials(
    //   organization: const QriibOrganizationCredentials(
    //     apiKey: Config.organizationApiKey,
    //     secretKey: Config.organizationSecretKey,
    //   ),
    //   project: const QriibProjectCredentials(
    //     apiKey: Config.projectApiKey,
    //     secretKey: Config.projectSecretKey,
    //   ),
    //   baseUrl: Config.baseUrl,
    // );

    qriib = QriibMeetClient.withProjectCredentials(
      apiKey: Config.projectApiKey,
      secretKey: Config.projectSecretKey,
      baseUrl: Config.baseUrl,
      enableNetworkLogging: false,
    );
  }

  @override
  void dispose() {
    qriib.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Qriib room examples')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Quickvideo(qriib: qriib),
          const SizedBox(height: 12),
          QuickAudioRoom(qriib: qriib),
          const SizedBox(height: 12),
          InvitationLinkExample(qriib: qriib),
          const SizedBox(height: 12),
          ScheduledVideoRoom(qriib: qriib),
          const SizedBox(height: 12),
          ScheduledAudioRoom(qriib: qriib),
          const SizedBox(height: 12),
          JoinRoomExample(qriib: qriib),
          const SizedBox(height: 12),
          StartScheduledRoomExample(qriib: qriib),
          const SizedBox(height: 12),
          EndRoomExample(qriib: qriib),
          const SizedBox(height: 12),
          PastRoomsExample(qriib: qriib),
          const SizedBox(height: 12),
          ActiveRoomInfoExample(qriib: qriib),
          const SizedBox(height: 12),
          ActiveRoomsInfoExample(qriib: qriib),
          const SizedBox(height: 12),
          RoomStatusExample(qriib: qriib),
        ],
      ),
    );
  }
}
