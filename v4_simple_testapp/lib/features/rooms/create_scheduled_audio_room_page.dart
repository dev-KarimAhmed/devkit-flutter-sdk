import 'package:flutter/material.dart';
import 'package:qriib_meet/qriib_meet.dart';

import '../../config.dart';
import '../../ui/endpoint_page.dart';
import '../../ui/room_form_helpers.dart';

class CreateScheduledAudioRoomPage extends StatefulWidget {
  const CreateScheduledAudioRoomPage({required this.client, super.key});

  final QriibMeetClient client;

  @override
  State<CreateScheduledAudioRoomPage> createState() =>
      _CreateScheduledAudioRoomPageState();
}

class _CreateScheduledAudioRoomPageState
    extends State<CreateScheduledAudioRoomPage> {
  final _projectId = TextEditingController(text: Config.projectId);
  final _clientRoomId = TextEditingController();
  final _startAt = TextEditingController(text: '2026-12-31T06:16');
  final _maxParticipants = TextEditingController(text: '20');
  final _emptyTimeout = TextEditingController(text: '1000');
  final _roomTitle = TextEditingController(text: 'Scheduled audio room');
  final _welcomeMessage = TextEditingController(text: 'Welcome to the room');
  final _roomDuration = TextEditingController(text: '60');

  @override
  void dispose() {
    for (final controller in [
      _projectId,
      _clientRoomId,
      _startAt,
      _maxParticipants,
      _emptyTimeout,
      _roomTitle,
      _welcomeMessage,
      _roomDuration,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EndpointPage(
    title: 'Create scheduled audio room',
    description: 'Schedule an audio room for a future ISO-8601 start time.',
    fields: [
      EndpointTextField(controller: _projectId, label: 'Project ID'),
      EndpointTextField(controller: _clientRoomId, label: 'Client room ID'),
      EndpointTextField(
        controller: _startAt,
        label: 'Start at',
        hint: '2026-12-31T06:16',
      ),
      EndpointTextField(
        controller: _maxParticipants,
        label: 'Max participants',
        number: true,
      ),
      EndpointTextField(
        controller: _emptyTimeout,
        label: 'Empty timeout',
        number: true,
      ),
      EndpointTextField(controller: _roomTitle, label: 'Room title'),
      EndpointTextField(controller: _welcomeMessage, label: 'Welcome message'),
      EndpointTextField(
        controller: _roomDuration,
        label: 'Room duration (minutes)',
        number: true,
      ),
    ],
    action: () => widget.client.rooms.createScheduledAudioRoom(
      projectId: requiredText(_projectId, 'Project ID'),
      clientRoomId: requiredText(_clientRoomId, 'Client room ID'),
      startAt: requiredText(_startAt, 'Start time'),
      maxParticipants: optionalText(_maxParticipants),
      emptyTimeout: optionalText(_emptyTimeout),
      metadata: roomMetadata(
        title: _roomTitle,
        welcomeMessage: _welcomeMessage,
        duration: _roomDuration,
      ),
    ),
  );
}
