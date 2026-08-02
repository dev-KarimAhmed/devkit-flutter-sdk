import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:vcloud/vcloud.dart';

import 'config.dart';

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
  String? _roomId;
  String _output = 'Ready. Select an endpoint to run.';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _ownsClient = widget.client == null;
    _client =
        widget.client ??
        VCloudClient(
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
    super.dispose();
  }

  String get _roomIdForLookup => _roomId ?? Config.roomId;

  String get _uniqueRoomId =>
      'flutter-v4-${DateTime.now().millisecondsSinceEpoch}';

  String get _scheduledStart =>
      DateTime.now().toUtc().add(const Duration(minutes: 10)).toIso8601String();

  V4RoomMetadata get _metadata => const V4RoomMetadata(
    roomTitle: 'Flutter V4 SDK test room',
    welcomeMessage: 'Created by the local V4 SDK test app.',
  );

  V4UserInfo get _testUser =>
      const V4UserInfo(name: 'Flutter SDK tester', role: 'attendee');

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
    if (response is RecordingDownload) {
      return 'Downloaded ${response.bytes.length} bytes'
          '${response.fileName == null ? '' : ' (${response.fileName})'}';
    }
    return const JsonEncoder.withIndent('  ').convert(response);
  }

  List<_EndpointAction> get _actions => <_EndpointAction>[
    _EndpointAction(
      'Create Project',
      () => _client.projects.createProject(
        organizationId: Config.organizationId,
        projectName: 'Flutter V4 SDK test project',
      ),
    ),
    _EndpointAction(
      'Get Project',
      () => _client.projects.getProject(Config.projectId),
    ),
    _EndpointAction(
      'Get Projects',
      () => _client.projects.getProjects(Config.organizationId),
    ),
    _EndpointAction(
      'Update Project',
      () => _client.projects.updateProject(
        Config.projectId,
        updates: const {'project_name': 'Flutter V4 SDK test project'},
      ),
    ),
    _EndpointAction(
      'Update Project Status',
      () => _client.projects.updateProjectStatus(
        Config.projectId,
        status: 'active',
      ),
    ),
    _EndpointAction(
      'Create Invitation Link',
      () => _client.rooms.createInvitationLink(
        roomId: _roomIdForLookup,
        role: V4InvitationRole.attendee,
      ),
    ),
    _EndpointAction(
      'Create Quick Audio Room',
      () => _client.rooms.createQuickAudioRoom(
        projectId: Config.projectId,
        clientRoomId: _uniqueRoomId,
        metadata: _metadata,
      ),
    ),
    _EndpointAction(
      'Create Quick Video Room',
      () => _client.rooms.createQuickVideoRoom(
        projectId: Config.projectId,
        clientRoomId: _uniqueRoomId,
        metadata: _metadata,
      ),
    ),
    _EndpointAction(
      'Create Scheduled Audio Room',
      () => _client.rooms.createScheduledAudioRoom(
        projectId: Config.projectId,
        clientRoomId: _uniqueRoomId,
        startAt: _scheduledStart,
        metadata: _metadata,
      ),
    ),
    _EndpointAction(
      'Create Scheduled Video Room',
      () => _client.rooms.createScheduledVideoRoom(
        projectId: Config.projectId,
        clientRoomId: _uniqueRoomId,
        startAt: _scheduledStart,
        metadata: _metadata,
      ),
    ),
    _EndpointAction('End Room', () => _client.rooms.endRoom(_roomIdForLookup)),
    _EndpointAction(
      'Fetch Past Rooms',
      () => _client.rooms.fetchPastRooms(
        roomIds: <String>[_roomIdForLookup],
        limit: 10,
      ),
    ),
    _EndpointAction(
      'Get Active Room Info',
      () => _client.rooms.getActiveRoomInfo(_roomIdForLookup),
    ),
    _EndpointAction(
      'Get All Active Rooms',
      () => _client.rooms.getActiveRoomsInfo(),
    ),
    _EndpointAction(
      'Join Room',
      () =>
          _client.rooms.joinRoom(roomId: _roomIdForLookup, userInfo: _testUser),
    ),
    _EndpointAction(
      'Get Room Status',
      () => _client.rooms.getRoomStatus(_roomIdForLookup),
    ),
    _EndpointAction(
      'Start Scheduled Room',
      () => _client.rooms.startScheduledRoom(_roomIdForLookup),
    ),
    _EndpointAction(
      'Get Record',
      () => _client.recordings.getRecord(_roomIdForLookup),
    ),
    _EndpointAction(
      'Get Recording Link',
      () => _client.recordings.downloadRecording(Config.recordingId),
    ),
    _EndpointAction(
      'Get Records',
      () => _client.recordings.getRecords(Config.projectId),
    ),
    _EndpointAction(
      'Get Analytics',
      () => _client.analytics.getAnalytics(_roomIdForLookup),
    ),
    _EndpointAction(
      'Create Branding',
      () => _client.branding.createBranding(projectId: Config.projectId),
    ),
    _EndpointAction(
      'Update Branding',
      () => _client.branding.updateBranding(projectId: Config.projectId),
    ),
    _EndpointAction(
      'Get Room Events',
      () => _client.webhooks.getRoomEvents(_roomIdForLookup),
    ),
    _EndpointAction(
      'Post Room Events',
      () => _client.webhooks.postRoomEvents(
        roomId: _roomIdForLookup,
        userInfo: _testUser,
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
          child: Text('Current room ID: ${_roomId ?? Config.roomId}'),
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

class _EndpointAction {
  const _EndpointAction(this.label, this.request);

  final String label;
  final Future<Object> Function() request;
}
