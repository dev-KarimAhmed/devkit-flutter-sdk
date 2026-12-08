import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';
import 'meeting_tool_ui_test.dart' show PreviewSession, loadFonts;

const _config = QriibMeetingConfiguration(
  title: 'Design review',
  initialViewMode: QriibMeetingViewMode.gallery,
  showMeetingTimer: false,
  controlsAutoHideDelay: null,
  ui: QriibMeetingUi(primaryControls: [
    QriibMeetingControl.microphone,
    QriibMeetingControl.leave,
  ], secondaryControls: []),
);

class _Fixture extends PreviewSession {
  _Fixture() {
    notifier.value = _snapshot(true);
  }
  ValueNotifier<QriibMeetingState> get notifier =>
      state as ValueNotifier<QriibMeetingState>;
  final microphoneChanges = <bool>[];

  static QriibMeetingState _snapshot(bool mic) => QriibMeetingState(
        participants: [
          QriibMeetingParticipant(
              id: 'host',
              label: 'QA Host',
              isLocal: true,
              isCameraEnabled: false,
              isMicrophoneEnabled: mic),
          const QriibMeetingParticipant(
              id: 'guest',
              label: 'QA Guest',
              isLocal: false,
              isCameraEnabled: false),
        ],
        microphoneEnabled: mic,
        cameraEnabled: false,
        recordingStatus: QriibRecordingStatus.active,
      );
  @override
  Future<void> setMicrophoneEnabled(bool enabled) async {
    microphoneChanges.add(enabled);
    notifier.value = _snapshot(enabled);
  }
}

// Built by the consumer from the public session and regions.
class _CustomPage extends StatelessWidget {
  const _CustomPage(this.session);
  final QriibMeetingSession session;
  @override
  Widget build(BuildContext context) => Theme(
      data: _config.theme.materialTheme,
      child: Scaffold(
          backgroundColor: _config.theme.backgroundColor,
          body: ValueListenableBuilder<QriibMeetingState>(
            valueListenable: session.state,
            builder: (context, state, _) {
              final ui = _config.ui,
                  theme = _config.theme,
                  texts = _config.texts;
              return Stack(fit: StackFit.expand, children: [
                Grid(
                    participants: state.participants,
                    ui: ui,
                    padding: EdgeInsets.fromLTRB(ui.stagePadding,
                        ui.topBarHeight, ui.stagePadding, ui.dockHeight + 8),
                    tileBuilder: (_, p, compact) => VideoTile(
                        participant: p,
                        video: session.videoViewFor(p),
                        compact: compact,
                        theme: theme,
                        texts: texts,
                        ui: ui)),
                Align(
                    alignment: Alignment.topCenter,
                    child: MeetingHeader(
                        state: state,
                        configuration: _config,
                        onParticipantsPressed: () => ParticipantList.show(
                            context, session, theme, texts),
                        onAudioPressed: () {})),
                Align(
                    alignment: Alignment.bottomCenter,
                    child: Toolbar(
                        configuration: _config,
                        primary: [
                          QriibMeetingControlData(
                              id: QriibMeetingControl.microphone,
                              active: state.microphoneEnabled,
                              label: state.microphoneEnabled
                                  ? texts.mute
                                  : texts.unmute,
                              icon: state.microphoneEnabled
                                  ? theme.microphoneOnIcon
                                  : theme.microphoneOffIcon,
                              onPressed: () => session.setMicrophoneEnabled(
                                  !state.microphoneEnabled)),
                          QriibMeetingControlData(
                              id: QriibMeetingControl.leave,
                              label: texts.leave,
                              icon: theme.leaveIcon,
                              onPressed: session.leave,
                              destructive: true),
                        ],
                        secondary: const [],
                        expanded: false,
                        onExpand: () {})),
              ]);
            },
          )));
}

Future<Uint8List> _pixels(WidgetTester tester, String name) async {
  final boundary = tester
      .renderObject<RenderRepaintBoundary>(find.byKey(const Key('capture')));
  return (await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final data =
          (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      final dir = Platform.environment['QRIIB_PARITY_OUTPUT'];
      if (dir != null) {
        await Directory(dir).create(recursive: true);
        final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        await File('$dir/flutter-$name.png').writeAsBytes(
            png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes));
      }
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } finally {
      image.dispose();
    }
  }))!;
}

int _different(Uint8List a, Uint8List b) {
  expect(a.length, b.length);
  var count = 0;
  for (var i = 0; i < a.length; i += 4) {
    if (a[i] != b[i] ||
        a[i + 1] != b[i + 1] ||
        a[i + 2] != b[i + 2] ||
        a[i + 3] != b[i + 3]) {
      count++;
    }
  }
  return count;
}

void main() {
  setUpAll(loadFonts);
  test('ready-made meeting imports public regions and state only', () {
    final view = File('lib/src/meetings/meeting_view.dart').readAsStringSync();
    final imports = RegExp(r'''^\s*(?:import|export|part)\s+['"]([^'"]+)''',
            multiLine: true)
        .allMatches(view)
        .map((m) => m[1])
        .toSet();
    expect(imports, {
      'dart:async',
      'package:flutter/material.dart',
      'package:qriib_wiisaal/meeting_components.dart'
    });
    expect(File('lib/qriib_wiisaal.dart').readAsStringSync(),
        contains("export 'meeting_components.dart'"));
  });
  testWidgets(
      'whole ready-made and custom pages agree before and after a shared microphone action',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final images = <String, Uint8List>{};
    for (final mode in ['prebuilt', 'custom']) {
      final session = _Fixture();
      final page = mode == 'prebuilt'
          ? QriibMeetingView(session: session, configuration: _config)
          : _CustomPage(session);
      await t.pumpWidget(RepaintBoundary(
          key: const Key('capture'),
          child: MaterialApp(debugShowCheckedModeBanner: false, home: page)));
      await t.pumpAndSettle();
      expect(find.text('Design review'), findsOneWidget);
      expect(find.text('QA Guest'), findsOneWidget);
      expect(find.byType(RecordingBadge), findsOneWidget);
      images['$mode-open'] = await _pixels(t, '$mode-open');
      await t.tap(find.byKey(const Key('qriib-toggle-microphone')));
      await t.pumpAndSettle();
      expect(session.microphoneChanges, [false]);
      expect(session.state.value.microphoneEnabled, false);
      images['$mode-muted'] = await _pixels(t, '$mode-muted');
      expect(_different(images['$mode-open']!, images['$mode-muted']!),
          greaterThan(0));
      await t.tap(find.byKey(const Key('qriib-participants-badge')));
      await t.pumpAndSettle();
      expect(
          find.byKey(const Key('qriib-participant-row-guest')), findsOneWidget);
      images['$mode-roster'] = await _pixels(t, '$mode-roster');
      expect(_different(images['$mode-muted']!, images['$mode-roster']!),
          greaterThan(390 * 844 * .01));
      await t.pumpWidget(const SizedBox());
      session.notifier.dispose();
    }
    final report = <String, Object>{};
    for (final phase in ['open', 'muted', 'roster']) {
      final pixels = images['prebuilt-$phase']!;
      final changed = _different(pixels, images['custom-$phase']!);
      final percent = changed * 400 / pixels.length;
      report[phase] = {
        'width': 390,
        'height': 844,
        'changed': changed,
        'percent': percent
      };
      debugPrint(
          'Flutter $phase: $changed of ${pixels.length ~/ 4} pixels differ ($percent%)');
      expect(percent, lessThanOrEqualTo(1));
    }
    final dir = Platform.environment['QRIIB_PARITY_OUTPUT'];
    if (dir != null) {
      await t.runAsync(() => File('$dir/flutter-parity.json')
          .writeAsString(const JsonEncoder.withIndent('  ').convert(report)));
    }
  });
}
