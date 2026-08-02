import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:vcloud/vcloud.dart';

import 'config.dart';

void main() => runApp(const VCloudTestApp());

class VCloudTestApp extends StatelessWidget {
  const VCloudTestApp({super.key, this.client, this.organizationClient});

  /// Client authenticated with the project API key.
  final VCloudClient? client;

  /// Client authenticated with the organization API key.
  final VCloudClient? organizationClient;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    home: VCloudTestPage(
      client: client,
      organizationClient: organizationClient,
    ),
  );
}

class VCloudTestPage extends StatefulWidget {
  const VCloudTestPage({super.key, this.client, this.organizationClient});

  final VCloudClient? client;
  final VCloudClient? organizationClient;

  @override
  State<VCloudTestPage> createState() => _VCloudTestPageState();
}

class _VCloudTestPageState extends State<VCloudTestPage> {
  late final VCloudClient _projectClient;
  late final VCloudClient _organizationClient;
  late final bool _ownsProjectClient;
  late final bool _ownsOrganizationClient;
  late final TextEditingController _organizationIdController;
  late final TextEditingController _projectIdController;
  late final TextEditingController _roomIdController;
  late final TextEditingController _recordingIdController;
  late final TextEditingController _roomNameController;
  String? _roomId;
  String _output = 'Ready. Select an endpoint to run.';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _organizationIdController = TextEditingController(
      text: Config.organizationId,
    );
    _projectIdController = TextEditingController(text: Config.projectId);
    _roomIdController = TextEditingController(text: Config.roomId);
    _recordingIdController = TextEditingController(text: Config.recordingId);
    _roomNameController = TextEditingController(
      text: 'Flutter V4 SDK test room',
    );
    _ownsProjectClient = widget.client == null;
    _projectClient =
        widget.client ??
        VCloudClient.fromConfig(
          VCloudConfig(
            apiKey: Config.projectApiKey,
            secretKey: Config.secretKey,
            baseUrl: Config.baseUrl,
          ),
        );
    _ownsOrganizationClient =
        widget.organizationClient == null && widget.client == null;
    _organizationClient =
        widget.organizationClient ??
        widget.client ??
        VCloudClient.fromConfig(
          VCloudConfig(
            apiKey: Config.organizationApiKey,
            secretKey: Config.organizationSecretKey,
            baseUrl: Config.baseUrl,
          ),
        );
  }

  @override
  void dispose() {
    if (_ownsProjectClient) _projectClient.close();
    if (_ownsOrganizationClient) _organizationClient.close();
    _organizationIdController.dispose();
    _projectIdController.dispose();
    _roomIdController.dispose();
    _recordingIdController.dispose();
    _roomNameController.dispose();
    super.dispose();
  }

  String get _organizationId => _organizationIdController.text.trim();
  String get _projectId => _projectIdController.text.trim();
  String get _recordingId => _recordingIdController.text.trim();
  String get _roomName => _roomNameController.text.trim();
  String get _roomIdForLookup => _roomId ?? _roomIdController.text.trim();

  String get _uniqueRoomId =>
      'flutter-v4-${DateTime.now().millisecondsSinceEpoch}';

  String get _scheduledStart =>
      DateTime.now().toUtc().add(const Duration(minutes: 10)).toIso8601String();

  RoomMetadata get _metadata => const RoomMetadata(
    roomTitle: 'Flutter V4 SDK test room',
    welcomeMessage: 'Created by the local V4 SDK test app.',
  );

  RoomUserInfo get _testUser =>
      const RoomUserInfo(name: 'Flutter SDK tester', role: 'attendee');

  Future<void> _run(String label, Future<Object> Function() request) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _output = 'Running $label...';
    });

    try {
      final response = await request();
      final responseRoomId = response is Map ? response['room_id'] : null;
      if (responseRoomId is String && responseRoomId.isNotEmpty) {
        _roomId = responseRoomId;
      }
      if (!mounted) return;
      setState(
        () => _output = '$label succeeded\n${_formatResponse(response)}',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _output = '$label failed\n$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _formatResponse(Object response) {
    if (response is Map || response is List) {
      return const JsonEncoder.withIndent('  ').convert(response);
    }
    return response.toString();
  }

  List<_EndpointAction> get _actions => <_EndpointAction>[
    _EndpointAction(
      'Create Project',
      () => _organizationClient.projects.create(
        CreateProjectParams(
          organizationId: _organizationId,
          projectName: 'Flutter V4 SDK test project',
        ),
      ),
    ),
    _EndpointAction(
      'Get Project',
      () => _organizationClient.projects.get(_projectId),
    ),
    _EndpointAction(
      'Get Projects',
      () =>
          _organizationClient.projects.getAll(organizationId: _organizationId),
    ),
    _EndpointAction(
      'Update Project',
      () => _organizationClient.projects.update(_projectId, const {
        'project_name': 'Flutter V4 SDK test project',
      }),
    ),
    _EndpointAction(
      'Update Project Status',
      () => _organizationClient.projects.updateStatus(
        _projectId,
        ProjectStatus.active,
      ),
    ),
    _EndpointAction(
      'Create Invitation Link',
      () => _projectClient.rooms.createInvitationLink(
        InvitationLinkParams(
          roomId: _roomIdForLookup,
          role: InvitationRole.viewer,
        ),
      ),
    ),
    _EndpointAction(
      'Create Quick Audio Room',
      () => _projectClient.rooms.createQuickAudioRoom(
        CreateQuickRoomParams(
          projectId: _projectId,
          clientRoomId: _uniqueRoomId,
          name: _roomName,
          metadata: _metadata,
        ),
      ),
    ),
    _EndpointAction(
      'Create Quick Video Room',
      () => _projectClient.rooms.createQuickVideoRoom(
        CreateQuickRoomParams(
          projectId: _projectId,
          clientRoomId: _uniqueRoomId,
          name: _roomName,
          metadata: _metadata,
        ),
      ),
    ),
    _EndpointAction(
      'Create Scheduled Audio Room',
      () => _projectClient.rooms.createScheduleAudioRoom(
        CreateScheduleRoomParams(
          projectId: _projectId,
          clientRoomId: _uniqueRoomId,
          name: _roomName,
          startAt: _scheduledStart,
          emptyTimeout: 300,
          metadata: _metadata,
        ),
      ),
    ),
    _EndpointAction(
      'Create Scheduled Video Room',
      () => _projectClient.rooms.createScheduleVideoRoom(
        CreateScheduleRoomParams(
          projectId: _projectId,
          clientRoomId: _uniqueRoomId,
          name: _roomName,
          startAt: _scheduledStart,
          emptyTimeout: 300,
          metadata: _metadata,
        ),
      ),
    ),
    _EndpointAction(
      'End Room',
      () => _projectClient.rooms.endRoom(_roomIdForLookup),
    ),
    _EndpointAction(
      'Fetch Past Rooms',
      () => _projectClient.rooms.fetchPastRooms(
        FetchPastRoomsParams(
          projectId: _projectId,
          roomIds: <String>[_roomIdForLookup],
          limit: 10,
        ),
      ),
    ),
    _EndpointAction(
      'Get Active Room Info',
      () => _projectClient.rooms.getActiveRoomInfo(_roomIdForLookup),
    ),
    _EndpointAction(
      'Get All Active Rooms',
      () => _projectClient.rooms.getAllActiveRooms(),
    ),
    _EndpointAction(
      'Join Room',
      () => _projectClient.rooms.joinRoom(
        RoomJoinParams(roomId: _roomIdForLookup, userInfo: _testUser),
      ),
    ),
    _EndpointAction(
      'Get Room Status',
      () => _projectClient.rooms.getRoomStatus(_roomIdForLookup),
    ),
    _EndpointAction(
      'Start Scheduled Room',
      () => _projectClient.rooms.startScheduledRoom(
        StartScheduleRoomParams(roomId: _roomIdForLookup),
      ),
    ),
    _EndpointAction(
      'Get Record',
      () => _projectClient.recordings.getRecording(_roomIdForLookup),
    ),
    _EndpointAction(
      'Get Recording Link',
      () => _projectClient.recordings.getRecordingLink(_recordingId),
    ),
    _EndpointAction(
      'Get Records',
      () => _projectClient.recordings.getProjectRecordings(_projectId),
    ),
    _EndpointAction(
      'Get Analytics',
      () => _projectClient.analytics.getAnalytics(_roomIdForLookup),
    ),
    _EndpointAction(
      'Create Branding',
      () =>
          _projectClient.branding.create(BrandingParams(projectId: _projectId)),
    ),
    _EndpointAction(
      'Update Branding',
      () =>
          _projectClient.branding.update(BrandingParams(projectId: _projectId)),
    ),
    _EndpointAction(
      'Get Room Events',
      () => _projectClient.webhooks.getRoomEvents(_roomIdForLookup),
    ),
    _EndpointAction(
      'Post Room Events',
      () => _projectClient.webhooks.joinRoom(
        RoomJoinParams(roomId: _roomIdForLookup, userInfo: _testUser),
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('V.cloud V4 endpoint tester')),
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text('Current room ID: ${_roomId ?? "not set yet"}'),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              _input(
                'Organization ID',
                'organization-id-input',
                _organizationIdController,
              ),
              _input('Project ID', 'project-id-input', _projectIdController),
              _input('Room ID', 'room-id-input', _roomIdController),
              _input(
                'Recording ID',
                'recording-id-input',
                _recordingIdController,
              ),
              _input('Room Name', 'room-name-input', _roomNameController),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final action in _actions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ElevatedButton(
                      onPressed: _busy
                          ? null
                          : () => _run(action.label, action.request),
                      child: Text(action.label),
                    ),
                  ),
                const SizedBox(height: 8),
                SelectableText(_output),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _input(String label, String key, TextEditingController controller) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextField(
        key: Key(key),
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );

class _EndpointAction {
  const _EndpointAction(this.label, this.request);

  final String label;
  final Future<Object> Function() request;
}
