import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';

import 'config.dart';
import 'meeting_error_message.dart';

void main() => runApp(const VCloudTestApp());

class VCloudTestApp extends StatelessWidget {
  const VCloudTestApp({super.key, this.client});

  final VCloudClient? client;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    home: VCloudTestPage(client: client),
  );
}

class VCloudTestPage extends StatefulWidget {
  const VCloudTestPage({super.key, this.client});

  final VCloudClient? client;

  @override
  State<VCloudTestPage> createState() => _VCloudTestPageState();
}

class _VCloudTestPageState extends State<VCloudTestPage> {
  late final VCloudClient _client;
  late final bool _ownsClient;
  late final TextEditingController _projectIdController;
  late final TextEditingController _nameController;
  late final TextEditingController _clientRoomIdController;
  late final TextEditingController _moderatorIdController;
  late final TextEditingController _maxParticipantsController;
  late final TextEditingController _emptyTimeoutController;
  late final TextEditingController _roomTitleController;
  late final TextEditingController _welcomeMessageController;
  String _status = 'Ready to create a quick video meeting.';
  bool _joining = false;

  @override
  void initState() {
    super.initState();
    _projectIdController = TextEditingController(text: Config.projectId);
    _nameController = TextEditingController(text: 'sama');
    _clientRoomIdController = TextEditingController(text: 'testoo');
    _moderatorIdController = TextEditingController(text: 'kimoooo');
    _maxParticipantsController = TextEditingController(text: '20');
    _emptyTimeoutController = TextEditingController(text: '1000');
    _roomTitleController = TextEditingController(text: 'Test333 room');
    _welcomeMessageController = TextEditingController(text: 'Welcome to room');
    _ownsClient = widget.client == null;
    _client =
        widget.client ??
        VCloudClient(
          dio: Dio()
            ..interceptors.add(
              LogInterceptor(
                requestHeader: false,
                requestBody: false,
                responseHeader: false,
                responseBody: false,
                logPrint: (message) => debugPrint(message.toString()),
              ),
            ),
          organization: VCloudOrganizationCredentials(
            apiKey: Config.organizationApiKey,
            secretKey: Config.organizationSecretKey,
          ),
          project: VCloudProjectCredentials(
            apiKey: Config.projectApiKey,
            secretKey: Config.projectSecretKey,
          ),
          baseUrl: Config.baseUrl,
        );
  }

  @override
  void dispose() {
    if (_ownsClient) _client.close();
    _projectIdController.dispose();
    _nameController.dispose();
    _clientRoomIdController.dispose();
    _moderatorIdController.dispose();
    _maxParticipantsController.dispose();
    _emptyTimeoutController.dispose();
    _roomTitleController.dispose();
    _welcomeMessageController.dispose();
    super.dispose();
  }

  Future<void> _startQuickMeeting() async {
    if (_joining) return;
    setState(() {
      _joining = true;
      _status = 'Creating a fresh meeting link…';
    });

    try {
      final qriib = QriibMeetClient(_client);
      final room = await qriib.rooms.createQuickVideoRoom(
        projectId: _projectIdController.text.trim(),
        name: _nameController.text.trim(),
        clientRoomId: _clientRoomIdController.text.trim(),
        moderatorId: _moderatorIdController.text.trim(),
        maxParticipants: _maxParticipantsController.text.trim(),
        emptyTimeout: _emptyTimeoutController.text.trim(),
        metadata: V4RoomMetadata(
          roomTitle: _roomTitleController.text.trim(),
          welcomeMessage: _welcomeMessageController.text.trim(),
        ),
      );
      if (room['status'] == false) {
        throw QriibMeetException(
          messageFromRoomResponse(room) ?? 'The room request was rejected.',
        );
      }
      final finalLink = room['final_link'];
      if (finalLink is! String || finalLink.isEmpty) {
        throw const QriibMeetException(
          'The room response has no meeting link.',
        );
      }
      if (!mounted) return;
      setState(() => _status = 'Joining meeting…');
      await qriib.meetings.join(context: context, finalLink: finalLink);
      if (mounted) setState(() => _status = 'Meeting closed.');
    } on QriibMeetException catch (error) {
      if (mounted) setState(() => _status = error.message);
    } on VCloudError catch (error) {
      if (mounted) {
        setState(
          () => _status =
              messageFromResponseBody(error.response) ?? error.message,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _status = 'Could not create or join the meeting.');
      }
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('V.cloud meeting tester')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _projectIdController,
            decoration: const InputDecoration(labelText: 'Project ID'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _clientRoomIdController,
            decoration: const InputDecoration(labelText: 'Client room ID'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _moderatorIdController,
            decoration: const InputDecoration(labelText: 'Moderator ID'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _maxParticipantsController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Max participants'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emptyTimeoutController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Empty timeout'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _roomTitleController,
            decoration: const InputDecoration(labelText: 'Room title'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _welcomeMessageController,
            decoration: const InputDecoration(labelText: 'Welcome message'),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _joining ? null : _startQuickMeeting,
            child: Text(_joining ? 'Joining…' : 'Quick meeting'),
          ),
          const SizedBox(height: 16),
          Text(_status),
        ],
      ),
    ),
  );
}
