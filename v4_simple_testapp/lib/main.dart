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
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: VideoCallButton(),),
  );
}



class VideoCallButton extends StatefulWidget {
  const VideoCallButton({super.key});

  @override
  State<VideoCallButton> createState() => _VideoCallButtonState();
}

class _VideoCallButtonState extends State<VideoCallButton> {
  late final QriibMeetClient _qriib;

  @override
  void initState() {
    super.initState();
    _qriib = QriibMeetClient.withProjectCredentials(
      apiKey: 'b3b1f86d-203d-4171-9450-9a4c74c4a3a0',
      secretKey: '4a5ab640-7679-46e0-bc21-109041dd823c',
      baseUrl: 'https://api.qriib.dev',
      enableNetworkLogging: false,
    );
  }

  @override
  void dispose() {
    _qriib.close();
    super.dispose();
  }

  Future<void> _startCall() async {
    try {
      final response = await _qriib.rooms.createQuickVideoRoom(
        projectId: 'a099675b-2fe0-4297-8169-9c9a0bd073aa',
        clientRoomId: 'support-call-123',
        metadata: const QriibRoomMetadata(roomTitle: 'Support call' , welcomeMessage: "HIIII"),
        name: "Karim",
        moderatorId: "jhjkhuihiu",
        maxParticipants: 12,
        emptyTimeout: 12,
        
      );

      final finalLink = response['final_link'];
      if (finalLink is! String || finalLink.isEmpty) {
        throw const QriibMeetException(
          'The room response has no meeting link.',
        );
      }

      await _qriib.meetings.join(
        context: context,
        finalLink: finalLink,
        roomId: response['room_id'] as String?,
      );
    } on QriibMeetException catch (error) {
      _showError(error.message);
    } on QriibApiException catch (error) {
      _showError(error.message);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => ElevatedButton.icon(
        onPressed: _startCall,
        icon: const Icon(Icons.video_call),
        label: const Text('Start video call'),
      );
}