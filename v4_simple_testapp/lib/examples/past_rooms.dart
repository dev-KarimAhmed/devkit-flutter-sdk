import 'package:flutter/material.dart';
import 'package:qriib_wesal/qriib_wesal.dart';

import 'example_support.dart';

class PastRoomsExample extends StatefulWidget {
  const PastRoomsExample({required this.qriib, super.key});
  final QriibMeetClient qriib;
  @override
  State<PastRoomsExample> createState() => _PastRoomsExampleState();
}

class _PastRoomsExampleState extends State<PastRoomsExample> {
  final _projectId = TextEditingController();
  final _from = TextEditingController(text: '0');
  final _limit = TextEditingController(text: '10');
  var _order = QriibPastRoomsOrder.desc;

  @override
  void dispose() {
    _projectId.dispose();
    _from.dispose();
    _limit.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    final projectId = _projectId.text.trim();
    if (projectId.isEmpty) {
      throw const QriibMeetException('Project ID is required.');
    }
    final response = await widget.qriib.rooms.fetchPastRooms(
      projectId: projectId,
      from: int.tryParse(_from.text.trim()) ?? 0,
      limit: int.tryParse(_limit.text.trim()) ?? 10,
      orderBy: _order,
    );
    if (!mounted) return;
    showExampleResponse(context, response);
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Fetch past rooms',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _projectId,
            decoration: const InputDecoration(labelText: 'Project ID'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _from,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'From'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _limit,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Limit'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<QriibPastRoomsOrder>(
            initialValue: _order,
            decoration: const InputDecoration(labelText: 'Order by'),
            items: QriibPastRoomsOrder.values
                .map(
                  (value) => DropdownMenuItem(
                    value: value,
                    child: Text(value.name.toUpperCase()),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _order = value);
            },
          ),
          const SizedBox(height: 16),
          ExampleRequestButton(
            label: 'Fetch past rooms',
            icon: Icons.history_rounded,
            onRequest: _fetch,
          ),
        ],
      ),
    ),
  );
}
