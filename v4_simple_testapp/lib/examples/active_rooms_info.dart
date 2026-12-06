import 'package:flutter/material.dart';
import 'package:qriib_wesal/qriib_wesal.dart';
import 'example_support.dart';

class ActiveRoomsInfoExample extends StatelessWidget {
  const ActiveRoomsInfoExample({required this.qriib, super.key});
  final QriibMeetClient qriib;
  @override
  Widget build(BuildContext context) => ExampleRequestButton(
    label: 'Get active rooms info',
    icon: Icons.groups_rounded,
    onRequest: () async {
      final response = await qriib.rooms.getActiveRoomsInfo();
      if (!context.mounted) return;
      showExampleResponse(context, response);
    },
  );
}
