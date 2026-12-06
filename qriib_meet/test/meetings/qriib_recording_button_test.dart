import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_meet/qriib_meet.dart';

void main() {
  Widget app(_Session session,
          {QriibMeetingUiConfig? ui, bool audioOnly = false}) =>
      MaterialApp(
          home:
              QriibMeetingView(session: session, ui: ui, audioOnly: audioOnly));

  testWidgets('recording button confirms consent, starts, and stops',
      (tester) async {
    final session = _Session();
    await tester.pumpWidget(app(session));
    await tester.tap(find.byTooltip('Start recording'));
    await tester.pumpAndSettle();
    expect(find.text('Start recording?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(session.requests, isEmpty);
    await tester.tap(find.byTooltip('Start recording'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Start recording'));
    await tester.pumpAndSettle();
    expect(session.requests, [true]);
    expect(find.byTooltip('Stop recording'), findsOneWidget);
    await tester.tap(find.byTooltip('Stop recording'));
    await tester.pumpAndSettle();
    expect(session.requests, [true, false]);
    expect(find.byTooltip('Start recording'), findsOneWidget);
  });

  testWidgets('pending request disables duplicates until confirmed',
      (tester) async {
    final session = _Session()..completion = Completer<void>();
    await tester.pumpWidget(app(session));
    await tester.tap(find.byTooltip('Start recording'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Start recording'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Sending recording request'), findsOneWidget);
    final button = tester.widget<IconButton>(find.byWidgetPredicate(
      (widget) =>
          widget is IconButton && widget.tooltip == 'Sending recording request',
    ));
    expect(button.onPressed, isNull);
    expect(session.state.isRecording, isFalse);
    session.publish(recording: true);
    session.completion!.complete();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Stop recording'), findsOneWidget);
    expect(session.requests, [true]);
  });

  for (final initiallyRecording in [false, true]) {
    testWidgets(
        '${initiallyRecording ? 'stop' : 'start'} acceptance remains unconfirmed until status changes',
        (tester) async {
      final session = _Session()
        ..recording = initiallyRecording
        ..autoConfirm = false
        ..completion = Completer<void>();
      await tester.pumpWidget(app(session));
      await tester.tap(find.byTooltip(
          initiallyRecording ? 'Stop recording' : 'Start recording'));
      if (!initiallyRecording) {
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Start recording'));
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byTooltip('Sending recording request'), findsOneWidget);
      expect(session.recording, initiallyRecording);
      session.completion!.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final acceptedTooltip =
          initiallyRecording ? 'Stop requested' : 'Start requested';
      final button = tester.widget<IconButton>(find.byWidgetPredicate(
        (widget) => widget is IconButton && widget.tooltip == acceptedTooltip,
      ));
      expect(button.onPressed, isNull);
      expect(session.recording, initiallyRecording);
      expect(session.requests, [!initiallyRecording]);
      session.confirm(!initiallyRecording);
      await tester.pump();
      expect(
          find.byTooltip(
              initiallyRecording ? 'Start recording' : 'Stop recording'),
          findsOneWidget);
    });
  }

  testWidgets('expired reconciliation warns of unknown outcome and retry',
      (tester) async {
    final session = _Session()..autoConfirm = false;
    await tester.pumpWidget(app(session));
    await tester.tap(find.byTooltip('Start recording'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Start recording'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
        find.text('Recording request accepted; waiting for server confirmation.'),
        findsOneWidget);
    expect(find.byTooltip('Start requested'), findsOneWidget);

    // Reconciliation expires without a matching server status update.
    session.pending = false;
    session.accepted = false;
    session.publish(recording: false);
    await tester.pump();
    const warning =
        'Recording outcome unconfirmed. Check status before retrying; a retry may duplicate the accepted request.';
    expect(find.text(warning), findsOneWidget);
    expect(find.byTooltip('Start recording'), findsOneWidget);
    expect(session.requests, [true]);

    // A retry requires consent again and clears the expired-outcome notice.
    await tester.tap(find.byTooltip('Start recording'));
    await tester.pumpAndSettle();
    expect(find.text('Start recording?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Start recording'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(session.requests, [true, true]);
    expect(find.text(warning), findsNothing);
    expect(find.byTooltip('Start requested'), findsOneWidget);
    session.confirm(true);
    await tester.pump();
    expect(find.byTooltip('Stop recording'), findsOneWidget);
    expect(find.text(warning), findsNothing);
  });

  testWidgets('stop status arriving before acceptance remains authoritative',
      (tester) async {
    final session = _Session()
      ..recording = true
      ..completion = Completer<void>();
    await tester.pumpWidget(app(session));
    await tester.tap(find.byTooltip('Stop recording'));
    await tester.pump();
    session.publish(recording: false);
    await tester.pump();
    expect(session.state.isRecording, isFalse);
    expect(find.byTooltip('Sending recording request'), findsOneWidget);
    session.completion!.complete();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Start recording'), findsOneWidget);
    expect(session.requests, [false]);
  });

  testWidgets('unavailable reason is visible and control can be hidden',
      (tester) async {
    final session = _Session()..available = false;
    await tester.pumpWidget(app(session));
    expect(find.byTooltip('Recording unavailable: configure recorderBaseUrl'),
        findsOneWidget);
    await tester.pumpWidget(app(session,
        ui: const QriibMeetingUiConfig(showRecordingControl: false)));
    expect(find.byIcon(Icons.fiber_manual_record), findsNothing);
  });

  testWidgets('safe recording errors are displayed', (tester) async {
    final session = _Session()..fail = true;
    await tester.pumpWidget(app(session));
    await tester.tap(find.byTooltip('Start recording'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Start recording'));
    await tester.pumpAndSettle();
    expect(find.text('Recording request rejected.'), findsOneWidget);
  });

  for (final width in [320.0, 360.0]) {
    testWidgets('all controls fit a $width pixel phone', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(app(_Session()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byTooltip('Whiteboard'), findsNothing);
      for (final tooltip in [
        'Start recording',
        'Leave meeting',
        'Participants'
      ]) {
        final rect = tester.getRect(find.byTooltip(tooltip));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(width));
      }
    });
  }

  testWidgets('recording remains available in audio-only meetings',
      (tester) async {
    await tester.pumpWidget(app(_Session(), audioOnly: true));
    expect(find.byTooltip('Start recording'), findsOneWidget);
    expect(find.byTooltip('Turn camera off'), findsNothing);
  });

  testWidgets('custom controls can invoke safe recording actions',
      (tester) async {
    final session = _Session();
    await tester.pumpWidget(app(session,
        ui: QriibMeetingUiConfig(
          controlsBuilder: (_, controls) => TextButton(
            onPressed: () => (controls.actions as QriibMeetingRecordingActions)
                .requestStartRecording(),
            child: const Text('Custom record'),
          ),
        )));
    await tester.tap(find.text('Custom record'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Start recording'));
    await tester.pumpAndSettle();
    expect(session.requests, [true]);
  });

  testWidgets('zero-width startup does not crash the participant grid',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Align(
      child: SizedBox(
          width: 0,
          height: 800,
          child: QriibMeetingView(
              session: _Session(),
              ui: QriibMeetingUiConfig(
                  controlsBuilder: (_, __) => const SizedBox.shrink(),
                  appBarBuilder: (_, __) => const PreferredSize(
                      preferredSize: Size.zero, child: SizedBox.shrink())))),
    )));
    expect(tester.takeException(), isNull);
  });

  testWidgets('custom recording icons and tooltips are used', (tester) async {
    await tester.pumpWidget(app(_Session(),
        ui: QriibMeetingUiConfig(
          controlIconBuilder: (_, control, __) => Icon(
              control == QriibMeetingControl.recording
                  ? Icons.radio_button_checked
                  : Icons.circle),
          controlTooltipBuilder: (control, _) => 'Custom ${control.name}',
        )));
    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
    expect(find.byTooltip('Custom recording'), findsOneWidget);
  });
}

class _Session implements QriibMeetingSession, QriibMeetingRecordingSession {
  bool available = true;
  bool recording = false;
  bool pending = false;
  bool accepted = false;
  bool autoConfirm = true;
  bool fail = false;
  Completer<void>? completion;
  final requests = <bool>[];
  final controller = StreamController<QriibMeetingState>.broadcast();

  @override
  QriibMeetingState get state => QriibMeetingState(
        connection: QriibMeetingConnection.connected,
        isCameraEnabled: false,
        isMicrophoneEnabled: true,
        participants: const [QriibMeetingParticipant(id: 'user', name: 'Test')],
        canControlRecording: available,
        isRecording: recording,
        isRecordingPending: pending,
        isRecordingRequestAccepted: accepted,
        recordingUnavailableReason: available
            ? null
            : 'Recording unavailable: configure recorderBaseUrl',
      );
  void publish({required bool recording}) {
    this.recording = recording;
    controller.add(state);
  }

  Future<void> command(bool enabled) async {
    requests.add(enabled);
    if (fail) throw const QriibSessionException('Recording request rejected.');
    pending = true;
    controller.add(state);
    await completion?.future;
    accepted = true;
    if (autoConfirm) {
      confirm(enabled);
    } else {
      controller.add(state);
    }
  }

  void confirm(bool value) {
    pending = false;
    accepted = false;
    publish(recording: value);
  }

  @override
  Future<void> startRecording() => command(true);
  @override
  Future<void> stopRecording() => command(false);
  @override
  Stream<QriibMeetingState> get states => controller.stream;
  @override
  String get roomId => 'media-room';
  @override
  String get localParticipantId => 'user';
  @override
  String get localParticipantName => 'Test';
  @override
  Future<void> leave() async {}
  @override
  Future<void> endForAll({required String roomId}) async {}
  @override
  Future<void> setCameraEnabled(bool enabled) async {}
  @override
  Future<void> setMicrophoneEnabled(bool enabled) async {}
}
