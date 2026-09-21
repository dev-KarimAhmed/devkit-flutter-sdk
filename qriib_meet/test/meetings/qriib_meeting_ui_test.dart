import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

void main() {
  test('UI configuration keeps optional visual slots unset by default', () {
    const config = QriibMeetingUiConfig();

    expect(config.participantTileBuilder, isNull);
    expect(config.controlsBuilder, isNull);
    expect(config.accentColor, isNull);
    expect(config.initialWhiteboardOpen, isFalse);
  });

  test('control icon builder uses only Qriib meeting values', () {
    const QriibMeetingControlIconBuilder builder = _iconBuilder;

    expect(builder, isA<QriibMeetingControlIconBuilder>());
  });
}

Widget _iconBuilder(
  BuildContext context,
  QriibMeetingControl control,
  QriibMeetingState state,
) =>
    const Icon(Icons.star);
