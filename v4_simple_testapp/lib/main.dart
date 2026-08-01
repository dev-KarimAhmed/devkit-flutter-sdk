import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:vcloud/vcloud.dart';

import 'config.dart';

void main() => runApp(const VCloudTestApp());

class VCloudTestApp extends StatelessWidget {
  const VCloudTestApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: VCloudTestPage(),
  );
}

class VCloudTestPage extends StatefulWidget {
  const VCloudTestPage({super.key});

  @override
  State<VCloudTestPage> createState() => _VCloudTestPageState();
}

class _VCloudTestPageState extends State<VCloudTestPage> {
  late final VCloudClient _client;
  String? _roomId;
  Object? _transportError;
  String _output = 'Ready.';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onError: (error, handler) {
            _transportError = error.error ?? error.message;
            handler.next(error);
          },
        ),
      );
    _client = VCloudClient.fromConfig(
      const VCloudConfig(
        apiKey: Config.projectApiKey,
        secretKey: Config.projectSecretKey,
          baseUrl: 'https://api.qriib.dev/api/v4',
      ),
      dio: dio,
    );
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }

  Future<void> _createRoom() async {
    await _run(() async {
      final room = await _client.rooms.createQuickVideoRoom(
        CreateQuickRoomParams(
          projectId: Config.projectId,
          clientRoomId: 'flutter-test-${DateTime.now().millisecondsSinceEpoch}',
          name: 'Flutter SDK test room',
          maxParticipants: 10,
          emptyTimeout: 300,
          metadata: const RoomMetadata(
            roomTitle: 'Flutter SDK test room',
            welcomeMessage: 'Created by the local SDK test app.',
          ),
        ),
      );
      _roomId = room.roomId;
      _output = 'Room created\nroomId: ${room.roomId}\nlink: ${room.finalLink}';
    });
  }

  Future<void> _endRoom() async {
    final roomId = _roomId;
    if (roomId == null) {
      setState(() => _output = 'Create a room first.');
      return;
    }

    await _run(() async {
      final response = await _client.rooms.endRoom(roomId);
      _output =
          'End room result\nroomId: $roomId\nended: ${response.ended}\n'
          'status: ${response.status}\nmessage: ${response.message}';
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true); 
    try {
      _transportError = null;
      await action();
    } on VCloudError catch (error) {
      _output =
          '${error.runtimeType}: ${error.message}\n'
          'status: ${error.statusCode}\nresponse: ${error.response}\n'
          'transport: ${_transportError ?? 'not available'}';
    } catch (error) {
      _output = 'Unexpected error: $error';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('V.cloud v4 test')),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Room ID: ${_roomId ?? 'none'}'),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _busy ? null : _createRoom,
            child: const Text('Create Quick Video Room'),
          ),
          ElevatedButton(
            onPressed: _busy ? null : _endRoom,
            child: const Text('End Room'),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(child: SelectableText(_output)),
          ),
        ],
      ),
    ),
  );
}
