import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qriib_meet/qriib_meet.dart';

import 'example_support.dart';

class InvitationLinkExample extends StatefulWidget {
  const InvitationLinkExample({required this.qriib, super.key});

  final QriibMeetClient qriib;

  @override
  State<InvitationLinkExample> createState() => _InvitationLinkExampleState();
}

class _InvitationLinkExampleState extends State<InvitationLinkExample> {
  final _roomId = TextEditingController();
  var _role = QriibInvitationRole.attendee;
  String? _link;

  @override
  void dispose() {
    _roomId.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final roomId = _roomId.text.trim();
    if (roomId.isEmpty) {
      throw const QriibMeetException('Room ID is required.');
    }

    final response = await widget.qriib.rooms.createInvitationLink(
      roomId: roomId,
      role: _role,
    );
    final payload = response['data'] is Map
        ? Map<String, dynamic>.from(response['data'] as Map)
        : response;
    final link =
        payload['invitation_link'] ?? payload['final_link'] ?? payload['link'];
    if (link is! String || link.isEmpty) {
      throw const QriibMeetException(
        'The invitation response has no shareable link.',
      );
    }
    if (mounted) setState(() => _link = link);
  }

  Future<void> _copy() async {
    final link = _link;
    if (link == null) return;
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Invitation link copied.')));
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Create invitation link',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _roomId,
            decoration: const InputDecoration(
              labelText: 'Room ID',
              hintText: 'Paste the room ID',
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<QriibInvitationRole>(
            initialValue: _role,
            decoration: const InputDecoration(labelText: 'Invitation role'),
            items: QriibInvitationRole.values
                .map(
                  (role) =>
                      DropdownMenuItem(value: role, child: Text(role.name)),
                )
                .toList(),
            onChanged: (role) {
              if (role != null) setState(() => _role = role);
            },
          ),
          const SizedBox(height: 16),
          ExampleRequestButton(
            label: 'Create invitation link',
            icon: Icons.link_rounded,
            onRequest: _create,
          ),
          if (_link case final link?) ...[
            const SizedBox(height: 16),
            const Text('Shareable invitation link'),
            const SizedBox(height: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SelectableText(link),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _copy,
              icon: const Icon(Icons.copy_rounded),
              label: const Text('Copy link'),
            ),
          ],
        ],
      ),
    ),
  );
}
