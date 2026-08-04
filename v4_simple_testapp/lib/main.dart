import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';

import 'config.dart';
import 'features/rooms/room_dashboard_page.dart';
import 'ui/tester_theme.dart';

void main() => runApp(const VCloudTestApp());

class VCloudTestApp extends StatelessWidget {
  const VCloudTestApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: TesterTheme.materialTheme,
    home: const VCloudTestPage(),
  );
}

class VCloudTestPage extends StatefulWidget {
  const VCloudTestPage({super.key});

  @override
  State<VCloudTestPage> createState() => _VCloudTestPageState();
}

class _VCloudTestPageState extends State<VCloudTestPage> {
  late final QriibMeetClient _client;

  @override
  void initState() {
    super.initState();
    _client = QriibMeetClient.withProjectCredentials(
      apiKey: Config.projectApiKey,
      secretKey: Config.projectSecretKey,
      baseUrl: Config.baseUrl,
    );
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RoomDashboardPage(client: _client);
}
