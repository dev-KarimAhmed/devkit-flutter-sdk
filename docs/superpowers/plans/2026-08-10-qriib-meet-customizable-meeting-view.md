# Qriib Meet Customizable Meeting View Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let Flutter consumers fully customize the visible Qriib meeting screen while `qriib_meet` retains all media, session, navigation, and cleanup ownership.

**Architecture:** Add public Qriib-neutral UI configuration, contexts, and safe action façades in a focused meeting UI API file. `QriibMeetings.join` passes the optional configuration into `QriibMeetingView`; the view composes defaults or a supplied builder for every visual region. A private view-owned action adapter is the only route from custom widgets to camera, microphone, participants, leave, and end-for-all operations.

**Tech Stack:** Flutter Material, existing `QriibMeetingSession`/state stream, `flutter_test`.

## Global Constraints

- Do not expose QriibKit, upstream media, WebRTC, raw room, raw track, Dio, or credential types through public APIs.
- Keep connection lifecycle, permission checks, media operations, route cleanup, and end-for-all HTTP calls inside `qriib_meet`.
- All new `join` and `QriibMeetingView` parameters are optional; calls without `ui` preserve current default behavior.
- All custom builders receive only Qriib-owned contexts, value types, ready-to-place widgets, and safe actions.
- The default controls preserve semantic labels and 48x48 logical-pixel touch targets.
- A builder failure must show a neutral Qriib error state and must not disconnect the meeting.
- Do not change Whiteboard backend work as part of this feature.

---

## File structure

| File | Responsibility |
| --- | --- |
| `qriib_meet/lib/src/meetings/qriib_meeting_ui.dart` | Public Qriib-neutral configuration, visual tokens, builders, contexts, action façade, and exit intent. |
| `qriib_meet/lib/src/meetings/qriib_meeting_view.dart` | Default components and guarded selection of custom app bar, tiles, controls, sheet, dialog, loading/error/no-video views. |
| `qriib_meet/lib/src/meetings/qriib_meetings.dart` | Backward-compatible `ui` handoff from `join` to the meeting route. |
| `qriib_meet/lib/qriib_meet.dart` | Export the new Qriib UI API only. |
| `qriib_meet/test/meetings/qriib_meeting_ui_test.dart` | Value/default/action façade tests. |
| `qriib_meet/test/meetings/qriib_meeting_view_test.dart` | Widget tests for defaults, each custom region, action behavior, and guarded builder errors. |
| `qriib_meet/test/meetings/qriib_meetings_test.dart` | Compile-time assertion that `join` accepts optional `ui`. |
| `qriib_meet/test/public_api_boundary_test.dart` | Public signature/export privacy guard. |
| `qriib_meet/README.md` | Consumer API reference and full custom-view example. |

## Task 1: Define the public-neutral customization API

**Files:**
- Create: `qriib_meet/lib/src/meetings/qriib_meeting_ui.dart`
- Modify: `qriib_meet/lib/qriib_meet.dart`
- Test: `qriib_meet/test/meetings/qriib_meeting_ui_test.dart`

**Consumes:** existing `QriibMeetingState`, `QriibMeetingParticipant`, and `QriibMeetException`.

**Produces:** stable public interfaces:

```dart
enum QriibMeetingControl { microphone, camera, participants, leave }
enum QriibMeetingExitIntent { leave, endForAll }

class QriibMeetingUiConfig {
  const QriibMeetingUiConfig({
    this.backgroundColor,
    this.surfaceColor,
    this.accentColor,
    this.dangerColor,
    this.textStyle,
    this.controlIconBuilder,
    this.controlTooltipBuilder,
    this.appBarBuilder,
    this.participantTileBuilder,
    this.controlsBuilder,
    this.participantsSheetBuilder,
    this.leaveDialogBuilder,
    this.loadingBuilder,
    this.errorBuilder,
    this.emptyVideoBuilder,
  });
}

abstract class QriibMeetingActions {
  Future<void> setCameraEnabled(bool enabled);
  Future<void> setMicrophoneEnabled(bool enabled);
  Future<void> requestLeave();
  Future<void> requestEndForAll();
  void showParticipants();
}
```

Define these contexts in the same file: `QriibMeetingChromeContext`,
`QriibParticipantTileContext`, `QriibMeetingControlsContext`,
`QriibMeetingParticipantsContext`, `QriibMeetingExitContext`, and
`QriibMeetingErrorContext`. The participant tile context contains a
participant, `isLocal`, `video`, and `placeholder` widgets, never an engine
track handle.

- [ ] **Step 1: Write failing public API tests.**

  ```dart
  test('UI config defaults leave all optional visual slots unset', () {
    const config = QriibMeetingUiConfig();
    expect(config.participantTileBuilder, isNull);
    expect(config.controlsBuilder, isNull);
    expect(config.accentColor, isNull);
  });

  test('custom control builders receive only a Qriib control enum', () {
    const builder = _iconBuilder;
    expect(builder, isA<QriibMeetingControlIconBuilder>());
  });

  Widget _iconBuilder(
    BuildContext context,
    QriibMeetingControl control,
    QriibMeetingState state,
  ) => const Icon(Icons.star);
  ```

- [ ] **Step 2: Run the test and confirm it fails because the API does not exist.**

  Run: `flutter test test/meetings/qriib_meeting_ui_test.dart`

  Expected: compilation errors for `QriibMeetingUiConfig` and the builder
  types.

- [ ] **Step 3: Implement the immutable configuration, contexts, typedefs, and action façade.**

  Use concrete typedefs rather than dynamic callbacks:

  ```dart
  typedef QriibMeetingParticipantTileBuilder = Widget Function(
    BuildContext context,
    QriibParticipantTileContext tile,
  );

  typedef QriibMeetingLeaveDialogBuilder = Future<QriibMeetingExitIntent?>
      Function(BuildContext context, QriibMeetingExitContext exit);
  ```

  Ensure all context fields are `final`, each context constructor is `const`
  when its fields permit it, and the public file imports only Flutter Material
  plus Qriib meeting models/exceptions.

- [ ] **Step 4: Export the API and run focused tests.**

  Run:

  ```bash
  dart format lib/src/meetings/qriib_meeting_ui.dart test/meetings/qriib_meeting_ui_test.dart
  flutter test test/meetings/qriib_meeting_ui_test.dart test/public_api_boundary_test.dart
  ```

  Expected: PASS.

- [ ] **Step 5: Commit the public UI API.**

  ```bash
  git add qriib_meet/lib/src/meetings/qriib_meeting_ui.dart qriib_meet/lib/qriib_meet.dart qriib_meet/test/meetings/qriib_meeting_ui_test.dart
  git commit -m "feat: add customizable meeting UI API"
  ```

## Task 2: Pass the UI configuration through the join flow

**Files:**
- Modify: `qriib_meet/lib/src/meetings/qriib_meetings.dart`
- Modify: `qriib_meet/lib/src/meetings/qriib_meeting_view.dart`
- Modify: `qriib_meet/test/meetings/qriib_meetings_test.dart`

**Consumes:** `QriibMeetingUiConfig` from Task 1.

**Produces:**

```dart
Future<void> join({
  required BuildContext context,
  required String finalLink,
  String? roomId,
  String? userName,
  String? userImage,
  String? mediaServerUrl,
  QriibMeetingUiConfig? ui,
  VoidCallback? onDisconnected,
});
```

and `QriibMeetingView(..., QriibMeetingUiConfig? ui)`.

- [ ] **Step 1: Add a failing signature test.**

  ```dart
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
    }) join,
  ) {}

  test('join accepts an optional meeting UI configuration', () {
    _acceptCustomizableJoin(QriibMeetings().join);
  });
  ```

- [ ] **Step 2: Run the signature test and confirm it fails.**

  Run: `flutter test test/meetings/qriib_meetings_test.dart`

  Expected: function type mismatch because `ui` is absent.

- [ ] **Step 3: Add optional `ui` forwarding only.**

  Add `QriibMeetingUiConfig? ui` after `mediaServerUrl` in `join`, then pass
  `ui: ui` to `QriibMeetingView`. Add `this.ui` to the view constructor. Do
  not change final-link parsing, session connection, or dismiss behavior.

- [ ] **Step 4: Run focused regression tests.**

  Run:

  ```bash
  dart format lib/src/meetings/qriib_meetings.dart lib/src/meetings/qriib_meeting_view.dart test/meetings/qriib_meetings_test.dart
  flutter test test/meetings/qriib_meetings_test.dart test/meetings/qriib_meeting_models_test.dart
  ```

  Expected: PASS.

- [ ] **Step 5: Commit the join-flow handoff.**

  ```bash
  git add qriib_meet/lib/src/meetings/qriib_meetings.dart qriib_meet/lib/src/meetings/qriib_meeting_view.dart qriib_meet/test/meetings/qriib_meetings_test.dart
  git commit -m "feat: forward meeting UI configuration"
  ```

## Task 3: Add safe meeting actions and participant tile customization

**Files:**
- Modify: `qriib_meet/lib/src/meetings/qriib_meeting_view.dart`
- Test: `qriib_meet/test/meetings/qriib_meeting_view_test.dart`

**Consumes:** contexts/action façade from Task 1 and the existing session
methods `setCameraEnabled`, `setMicrophoneEnabled`, `leave`, and `endForAll`.

**Produces:** a private `_QriibMeetingViewActions` that implements
`QriibMeetingActions`, plus a guarded custom participant-tile path.

- [ ] **Step 1: Write failing tile/action widget tests using a fake session.**

  ```dart
  testWidgets('custom tile receives an internal video widget, not an engine type',
      (tester) async {
    late QriibParticipantTileContext received;
    await tester.pumpWidget(_meetingApp(
      ui: QriibMeetingUiConfig(
        participantTileBuilder: (_, tile) {
          received = tile;
          return Column(children: [tile.video, Text(tile.participant.name)]);
        },
      ),
    ));

    expect(received.video, isA<Widget>());
    expect(received.participant.name, 'Ada');
  });

  testWidgets('custom microphone button delegates through safe actions',
      (tester) async {
    late QriibMeetingActions actions;
    await tester.pumpWidget(_meetingApp(
      ui: QriibMeetingUiConfig(
        controlsBuilder: (_, controls) {
          actions = controls.actions;
          return ElevatedButton(
            onPressed: () => actions.setMicrophoneEnabled(false),
            child: const Text('Custom mute'),
          );
        },
      ),
    ));
    await tester.tap(find.text('Custom mute'));
    expect(fakeSession.microphoneRequests, [false]);
  });
  ```

- [ ] **Step 2: Run the test and confirm it fails.**

  Run: `flutter test test/meetings/qriib_meeting_view_test.dart`

  Expected: compilation failure for `QriibParticipantTileContext` or missing
  custom tile/control output.

- [ ] **Step 3: Implement the action adapter and tile builder.**

  Construct the action adapter once in view state. It delegates camera and
  microphone methods to `widget.session`, delegates `requestLeave` to the
  existing confirmation flow, delegates `requestEndForAll` to the existing
  end-for-all flow, and delegates `showParticipants` to one private method.
  Do not allow a custom action to call `Navigator.pop` directly.

  Refactor `_ParticipantTile` into default-video/default-placeholder helpers.
  Build these private widgets first, then create a
  `QriibParticipantTileContext` and call `participantTileBuilder` inside a
  `try/catch`. On an exception, show the neutral default error component and
  keep the meeting session alive.

- [ ] **Step 4: Run focused widget tests.**

  Run:

  ```bash
  dart format lib/src/meetings/qriib_meeting_view.dart test/meetings/qriib_meeting_view_test.dart
  flutter test test/meetings/qriib_meeting_view_test.dart
  ```

  Expected: PASS, including direct action delegation and tile rendering.

- [ ] **Step 5: Commit participant customization and safe actions.**

  ```bash
  git add qriib_meet/lib/src/meetings/qriib_meeting_view.dart qriib_meet/test/meetings/qriib_meeting_view_test.dart
  git commit -m "feat: customize participant tiles with safe actions"
  ```

## Task 4: Make chrome, controls, sheet, and exit UI replaceable

**Files:**
- Modify: `qriib_meet/lib/src/meetings/qriib_meeting_view.dart`
- Test: `qriib_meet/test/meetings/qriib_meeting_view_test.dart`

**Consumes:** Task 1 configuration/context types and Task 3 action adapter.

**Produces:** default-or-custom implementation for the app bar, controls row,
participants panel, and leave confirmation.

- [ ] **Step 1: Add failing widget tests for all replacement regions.**

  ```dart
  testWidgets('custom app bar and controls replace their default regions',
      (tester) async {
    await tester.pumpWidget(_meetingApp(
      ui: QriibMeetingUiConfig(
        appBarBuilder: (_, chrome) => AppBar(title: const Text('Brand room')),
        controlsBuilder: (_, __) => const Text('Brand controls'),
      ),
    ));
    expect(find.text('Brand room'), findsOneWidget);
    expect(find.text('Brand controls'), findsOneWidget);
    expect(find.byTooltip('Leave meeting'), findsNothing);
  });

  testWidgets('custom exit builder returns leave intent handled once',
      (tester) async {
    await tester.pumpWidget(_meetingApp(
      ui: QriibMeetingUiConfig(
        leaveDialogBuilder: (_, __) async => QriibMeetingExitIntent.leave,
      ),
    ));
    await tester.tap(find.byTooltip('Leave meeting'));
    await tester.pumpAndSettle();
    expect(fakeSession.leaveCalls, 1);
  });
  ```

  Add a participants-sheet test that uses `participantsSheetBuilder` and
  asserts the provided list contains the active participant names.

- [ ] **Step 2: Run the widget test and confirm it fails.**

  Run: `flutter test test/meetings/qriib_meeting_view_test.dart`

  Expected: missing builder behavior or unchanged default widgets.

- [ ] **Step 3: Implement guarded region selection.**

  Add private methods `_buildAppBar`, `_buildControls`, `_showParticipants`,
  and `_requestExitIntent`. Each method creates the appropriate Qriib context,
  invokes the custom builder only when supplied, and otherwise returns the
  current default implementation.

  `leaveDialogBuilder` returns `QriibMeetingExitIntent?`; pass the selected
  intent to the existing `_leave` method. If it returns `null`, leave the
  meeting active. Keep the current default dialog when no custom builder is
  supplied. Both custom and default paths must respect `_closed` so terminal
  actions occur once.

- [ ] **Step 4: Run all meeting-view tests.**

  Run:

  ```bash
  dart format lib/src/meetings/qriib_meeting_view.dart test/meetings/qriib_meeting_view_test.dart
  flutter test test/meetings/qriib_meeting_view_test.dart test/meetings/qriib_meetings_test.dart
  ```

  Expected: PASS; custom leave/end actions each close once and default UI tests
  remain unchanged.

- [ ] **Step 5: Commit the chrome and dialog customization.**

  ```bash
  git add qriib_meet/lib/src/meetings/qriib_meeting_view.dart qriib_meet/test/meetings/qriib_meeting_view_test.dart
  git commit -m "feat: customize meeting chrome and controls"
  ```

## Task 5: Add visual tokens, loading/error/no-video slots, documentation, and release checks

**Files:**
- Modify: `qriib_meet/lib/src/meetings/qriib_meeting_view.dart`
- Modify: `qriib_meet/README.md`
- Modify: `qriib_meet/test/public_api_boundary_test.dart`
- Test: `qriib_meet/test/meetings/qriib_meeting_view_test.dart`

**Consumes:** complete configuration and guarded region-selection methods.

**Produces:** polished default token support, all remaining custom visual
slots, developer documentation, and verified public boundaries.

- [ ] **Step 1: Write failing token/error/no-video tests.**

  ```dart
  testWidgets('uses custom background and empty-video builder', (tester) async {
    await tester.pumpWidget(_meetingApp(
      ui: QriibMeetingUiConfig(
        backgroundColor: Colors.purple,
        emptyVideoBuilder: (_, __) => const Text('No branded video'),
      ),
    ));
    expect(find.text('No branded video'), findsOneWidget);
    expect(tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        Colors.purple);
  });

  testWidgets('builder errors render a neutral error without leaving',
      (tester) async {
    await tester.pumpWidget(_meetingApp(
      ui: QriibMeetingUiConfig(
        controlsBuilder: (_, __) => throw StateError('bad host builder'),
      ),
    ));
    expect(find.textContaining('Unable to render meeting controls'), findsOneWidget);
    expect(fakeSession.leaveCalls, 0);
  });
  ```

- [ ] **Step 2: Run the tests and confirm they fail.**

  Run: `flutter test test/meetings/qriib_meeting_view_test.dart`

  Expected: default background/fallback remains or builder exception reaches the
  test framework.

- [ ] **Step 3: Apply tokens and complete guarded fallback behavior.**

  Use `backgroundColor ?? const Color(0xff101216)`,
  `surfaceColor ?? const Color(0xff21242a)`, and existing sensible defaults for
  accent/danger/text. Route custom icon and tooltip builders through default
  controls. Use `emptyVideoBuilder` only when a participant has no usable video
  widget. For `loadingBuilder` render during
  `QriibMeetingConnection.connecting`; for a caught builder exception use
  `errorBuilder` or the exact neutral fallback text `Unable to render meeting
  controls.` and do not call session leave/disconnect.

- [ ] **Step 4: Document a complete customization example.**

  Add a README example that customizes colours, app bar, one participant tile,
  and controls using only `QriibMeetingUiConfig`, Qriib contexts, and
  `QriibMeetingActions`. State that consumers must use `actions` for media and
  terminal operations; they must not access engine internals.

- [ ] **Step 5: Strengthen public-boundary checks.**

  Extend `test/public_api_boundary_test.dart` to verify `lib/qriib_meet.dart`
  exports the Qriib UI file and contains no `qriibkit`, `livekit`, `webrtc`, or
  vendor import. Run:

  ```bash
  dart format lib test
  flutter test test/meetings/qriib_meeting_view_test.dart test/public_api_boundary_test.dart
  ```

  Expected: PASS.

- [ ] **Step 6: Run release verification and commit.**

  Run:

  ```bash
  flutter analyze
  flutter test
  flutter pub publish --dry-run
  ```

  Build the consuming test app for Android and iOS, then manually verify a
  fully customized meeting on each platform: video, camera, microphone,
  custom participants panel, leave, and end-for-all.

  ```bash
  git add qriib_meet/lib/src/meetings/qriib_meeting_view.dart qriib_meet/README.md qriib_meet/test
  git commit -m "docs: document customizable meeting views"
  ```

## Self-review

- **Spec coverage:** Tasks 1–2 establish public configuration and backward
  compatibility; Tasks 3–4 provide all full-widget slots and safe actions;
  Task 5 completes tokens, loading/error/no-video customization, docs,
  accessibility-preserving defaults, and platform/release checks.
- **Privacy:** all builder contexts carry Qriib types or `Widget`s. No task
  exports a raw media engine type or credential.
- **Lifecycle safety:** all terminal paths go through the existing private
  `_leave` method guarded by `_closed`; custom UI returns intent/actions rather
  than controlling navigation/disposal.
- **Type consistency:** `QriibMeetingUiConfig`, `QriibMeetingActions`,
  `QriibParticipantTileContext`, and `QriibMeetingExitIntent` are defined in
  Task 1 and used consistently by Tasks 2–5.
- **Scope:** the plan changes the meeting view only and does not touch the
  Whiteboard feature or backend.
