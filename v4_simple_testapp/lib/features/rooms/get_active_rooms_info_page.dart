import 'package:flutter/material.dart';
import 'package:qriib_wesal/qriib_wesal.dart';

import '../../ui/endpoint_page.dart';

class GetActiveRoomsInfoPage extends StatelessWidget {
  const GetActiveRoomsInfoPage({required this.client, super.key});

  final QriibMeetClient client;

  @override
  Widget build(BuildContext context) => EndpointPage(
    title: 'Get active rooms info',
    description: 'List details for all currently active rooms.',
    fields: const [],
    action: client.rooms.getActiveRoomsInfo,
  );
}
