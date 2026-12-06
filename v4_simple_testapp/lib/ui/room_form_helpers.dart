import 'package:flutter/material.dart';
import 'package:qriib_wesal/qriib_wesal.dart';

String requiredText(TextEditingController controller, String label) {
  final value = controller.text.trim();
  if (value.isEmpty) throw QriibMeetException('$label is required.');
  return value;
}

String? optionalText(TextEditingController controller) {
  final value = controller.text.trim();
  return value.isEmpty ? null : value;
}

QriibRoomMetadata roomMetadata({
  required TextEditingController title,
  required TextEditingController welcomeMessage,
  required TextEditingController duration,
}) => QriibRoomMetadata(
  roomTitle: requiredText(title, 'Room title'),
  welcomeMessage: optionalText(welcomeMessage),
  roomDuration: int.tryParse(duration.text.trim()),
);
