import 'package:flutter/material.dart';
import 'package:qriib_wesal/qriib_wesal.dart';

import '../../config.dart';
import '../../ui/endpoint_page.dart';
import '../../ui/room_form_helpers.dart';

class FetchPastRoomsPage extends StatefulWidget {
  const FetchPastRoomsPage({required this.client, super.key});

  final QriibMeetClient client;

  @override
  State<FetchPastRoomsPage> createState() => _FetchPastRoomsPageState();
}

class _FetchPastRoomsPageState extends State<FetchPastRoomsPage> {
  final _projectId = TextEditingController(text: Config.projectId);
  final _roomIds = TextEditingController();
  final _from = TextEditingController(text: '0');
  final _limit = TextEditingController(text: '10');
  QriibPastRoomsOrder _order = QriibPastRoomsOrder.desc;

  @override
  void dispose() {
    _projectId.dispose();
    _roomIds.dispose();
    _from.dispose();
    _limit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EndpointPage(
    title: 'Fetch past rooms',
    description: 'List completed rooms with optional IDs and pagination.',
    fields: [
      EndpointTextField(controller: _projectId, label: 'Project ID'),
      EndpointTextField(
        controller: _roomIds,
        label: 'Room IDs (comma-separated)',
      ),
      EndpointTextField(controller: _from, label: 'From', number: true),
      EndpointTextField(controller: _limit, label: 'Limit', number: true),
      DropdownButtonFormField<QriibPastRoomsOrder>(
        initialValue: _order,
        decoration: const InputDecoration(labelText: 'Order by'),
        items: QriibPastRoomsOrder.values
            .map(
              (order) =>
                  DropdownMenuItem(value: order, child: Text(order.name)),
            )
            .toList(),
        onChanged: (order) => setState(() => _order = order!),
      ),
    ],
    action: () => widget.client.rooms.fetchPastRooms(
      projectId: requiredText(_projectId, 'Project ID'),
      roomIds: optionalText(_roomIds)
          ?.split(',')
          .map((id) => id.trim())
          .where((id) => id.isNotEmpty)
          .toList(),
      from: int.tryParse(_from.text.trim()),
      limit: int.tryParse(_limit.text.trim()),
      orderBy: _order,
    ),
  );
}
