import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

void main() {
  test('standalone tool socket uses the same explicit WSS validation', () {
    expect(QriibMeetings.withToolWebSocket(url: 'wss://trusted.test/socket'),
        isA<QriibMeetings>());
    for (final url in ['ws://test', '', 'wss://test?token=secret']) {
      expect(
          () => QriibMeetings.withToolWebSocket(url: url), throwsArgumentError);
    }
  });

  testWidgets(
      'join delivers initial and failed connection events before a route exists',
      (tester) async {
    const permissions =
        MethodChannel('flutter.baseflow.com/permissions/methods');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      permissions,
      (_) async =>
          throw PlatformException(code: 'permission-service-unavailable'),
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(permissions, null));
    late BuildContext context;
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: Builder(builder: (value) {
        context = value;
        return const SizedBox();
      }),
    ));
    final payload = base64Url.encode(utf8.encode(jsonEncode({
      'livkit_token': 'fake-media-token',
    })));
    final events = <QriibMeetingEvent>[];
    await expectLater(
      QriibMeetings().join(
        context: context,
        finalLink: 'https://test.invalid/?token=e30.$payload.c2ln',
        onEvent: events.add,
      ),
      throwsA(isA<QriibSessionException>()),
    );
    await tester.pump();
    final connection = events.whereType<QriibMeetingConnectionEvent>().toList();
    expect(connection.map((e) => e.phase), [
      QriibMeetingConnectionPhase.connecting,
      QriibMeetingConnectionPhase.disconnected,
    ]);
    expect(connection.last.reason, QriibMeetingDisconnectReason.joinFailure);
    expect(find.byType(QriibMeetingView), findsNothing);
  });

  test('join accepts optional UI and renewal status callbacks', () {
    _acceptCustomizableJoin(QriibMeetings().join);
  });

  test('join forwards the renewal callback to the meeting view', () {
    final source =
        File('lib/src/meetings/qriib_meetings.dart').readAsStringSync();
    expect(
      source,
      matches(RegExp(
          r'QriibMeetingView\([\s\S]*?onToolRenewalStatusChanged:\s*onToolRenewalStatusChanged')),
    );
  });
}

void _acceptCustomizableJoin(
  Future<void> Function({
    required BuildContext context,
    required String finalLink,
    String? roomId,
    String? userName,
    String? userImage,
    String? mediaServerUrl,
    QriibMeetingUiConfig? ui,
    VoidCallback? onDisconnected,
    ValueChanged<QriibToolRenewalStatus>? onToolRenewalStatusChanged,
    ValueChanged<QriibMeetingEvent>? onEvent,
  }) join,
) {}
