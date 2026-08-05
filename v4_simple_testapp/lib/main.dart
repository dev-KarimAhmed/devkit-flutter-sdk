import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';

import 'config.dart';
import 'features/rooms/room_dashboard_page.dart';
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
  late final QriibMeetClient _client;

  @override
  void initState() {
    super.initState();
    _client = QriibMeetClient.withCredentials(
      organization: const QriibOrganizationCredentials(
        apiKey: Config.organizationApiKey,
        secretKey: Config.organizationSecretKey,
      ),
      project: const QriibProjectCredentials(
        apiKey: Config.projectApiKey,
        secretKey: Config.projectSecretKey,
      ),
      baseUrl: Config.baseUrl,
    );
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DashboardPage(client: _client);
}
