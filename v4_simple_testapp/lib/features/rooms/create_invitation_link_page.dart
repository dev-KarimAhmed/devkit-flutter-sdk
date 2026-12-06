import 'package:flutter/material.dart';
import 'package:qriib_wesal/qriib_wesal.dart';

import '../../ui/endpoint_page.dart';
import '../../ui/room_form_helpers.dart';

class CreateInvitationLinkPage extends StatefulWidget {
  const CreateInvitationLinkPage({required this.client, super.key});

  final QriibMeetClient client;

  @override
  State<CreateInvitationLinkPage> createState() =>
      _CreateInvitationLinkPageState();
}

class _CreateInvitationLinkPageState extends State<CreateInvitationLinkPage> {
  final _roomId = TextEditingController();
  QriibInvitationRole _role = QriibInvitationRole.attendee;

  @override
  void dispose() {
    _roomId.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EndpointPage(
    title: 'Create invitation link',
    description: 'Generate a shareable link for an existing room.',
    fields: [
      EndpointTextField(controller: _roomId, label: 'Room ID'),
      DropdownButtonFormField<QriibInvitationRole>(
        initialValue: _role,
        decoration: const InputDecoration(labelText: 'Invitation role'),
        items: QriibInvitationRole.values
            .map(
              (role) => DropdownMenuItem(value: role, child: Text(role.name)),
            )
            .toList(),
        onChanged: (role) => setState(() => _role = role!),
      ),
    ],
    action: () => widget.client.rooms.createInvitationLink(
      roomId: requiredText(_roomId, 'Room ID'),
      role: _role,
    ),
  );
}
