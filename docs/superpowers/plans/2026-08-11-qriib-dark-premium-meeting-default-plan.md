# Qriib Dark Premium Meeting Default Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give `QriibMeetingView` a polished Qriib dark-premium default while preserving all existing public customization hooks and meeting behaviour.

**Architecture:** Keep the default presentation inside `QriibMeetingView`; it continues to consume only `QriibMeetingState`, `QriibMeetingActions`, and Qriib-owned video widgets. Introduce private presentation helpers for the header, control dock, and no-video tile states, while treating `QriibMeetingStyle` and every `QriibMeetingUiConfig` builder as higher-priority overrides.

**Tech Stack:** Flutter Material 3, Dart, `flutter_test`, existing embedded QriibKit media boundary.

## Global Constraints

- Do not change meeting joining, token parsing, permissions, session cleanup, route handling, or QriibKit media-engine code.
- Do not expose media-engine rooms, tracks, credentials, or network clients through public UI APIs.
- Preserve every existing `QriibMeetingUiConfig` builder and `QriibMeetingStyle` override precedence.
- Omit the camera control in `audioOnly` meetings.
- Preserve tooltip-based accessibility for all default controls.
- Do not add dependencies.

---

### Task 1: Lock down default-view compatibility with widget tests

**Files:**
- Modify: `qriib_meet/test/meetings/qriib_meeting_view_test.dart`

**Interfaces:**
- Consumes: `QriibMeetingView(session:, roomId:, ui:, audioOnly:)`, `QriibMeetingUiConfig`, and `_FakeMeetingSession` already defined in this test file.
- Produces: regression coverage for the premium default’s header, control dock, no-video state, audio-only behaviour, and existing builder override contracts.

- [ ] **Step 1: Write failing tests for the premium default markers**

Add a test that pumps the default view and asserts the private default presentation’s stable user-facing markers and controls:

```dart
testWidgets('default meeting view shows premium header and control dock',
    (tester) async {
  await tester.pumpWidget(_app(_FakeMeetingSession()));

  expect(find.text('1 participant'), findsOneWidget);
  expect(find.byTooltip('Mute microphone'), findsOneWidget);
  expect(find.byTooltip('Turn camera off'), findsOneWidget);
  expect(find.byTooltip('Participants'), findsOneWidget);
  expect(find.byTooltip('Leave meeting'), findsOneWidget);
  expect(find.text('Camera off'), findsOneWidget);
});
```

- [ ] **Step 2: Write a failing audio-only regression test**

Add a test that supplies `audioOnly: true` and asserts the camera affordance is omitted while microphone, participants, and leave remain accessible:

```dart
testWidgets('audio-only default omits the camera control', (tester) async {
  await tester.pumpWidget(
    MaterialApp(home: QriibMeetingView(session: _FakeMeetingSession(), audioOnly: true)),
  );

  expect(find.byTooltip('Turn camera off'), findsNothing);
  expect(find.byTooltip('Mute microphone'), findsOneWidget);
  expect(find.byTooltip('Participants'), findsOneWidget);
  expect(find.byTooltip('Leave meeting'), findsOneWidget);
});
```

- [ ] **Step 3: Run the focused test file and confirm the new default test fails**

Run:

```bash
cd qriib_meet && flutter test test/meetings/qriib_meeting_view_test.dart
```

Expected: the new `Camera off` assertion fails because the existing default no-video state has no visible camera-off label.

- [ ] **Step 4: Commit the regression tests**

```bash
git add qriib_meet/test/meetings/qriib_meeting_view_test.dart
git commit -m "test: define premium meeting default behaviour"
```

### Task 2: Build the dark-premium default header, video canvas, and controls dock

**Files:**
- Modify: `qriib_meet/lib/src/meetings/qriib_meeting_view.dart`
- Test: `qriib_meet/test/meetings/qriib_meeting_view_test.dart`

**Interfaces:**
- Consumes: `QriibMeetingState` for participant count, connection, camera, and microphone state; `QriibMeetingActions` for safe actions; existing `QriibMeetingStyle` values.
- Produces: a redesigned default view without modifying the public constructor or config types.

- [ ] **Step 1: Add private premium presentation constants and helpers**

At file scope or inside `_QriibMeetingViewState`, define private constants for the Qriib purple, dark background, dock surface, and control dimensions. Add a private `Widget _buildConnectionBadge(QriibMeetingConnection connection)` that renders `Connected`, `Connecting`, or `Disconnected` with a colored dot. Do not add public types.

```dart
static const _qriibPurple = Color(0xff8B5CF6);
static const _defaultBackground = Color(0xff0B0D12);
static const _dockSurface = Color(0xff1A1D25);
```

- [ ] **Step 2: Replace the plain default app bar with premium chrome**

Keep `appBarBuilder` first-class: `_buildAppBar` must still return the custom builder result when supplied. For the default result, use the existing leave `IconButton`, title, participant count, and a compact trailing `_buildConnectionBadge(state.connection)`; retain the current back tooltip and callback.

```dart
actions: [
  Padding(
    padding: const EdgeInsetsDirectional.only(end: 12),
    child: _buildConnectionBadge(state.connection),
  ),
],
```

- [ ] **Step 3: Upgrade the participant canvas and no-video presentation**

Increase tile responsiveness without exposing raw media values: keep `_buildVideo` unchanged and use a `SliverGridDelegateWithMaxCrossAxisExtent` with a wider tile aspect ratio. Update `_DefaultParticipantTile` to draw a subtle dark gradient/surface, bottom name pill, and a default placeholder containing an initial avatar plus the visible label `Camera off`.

```dart
Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    CircleAvatar(radius: 38, child: Text(initial)),
    const SizedBox(height: 12),
    const Text('Camera off'),
  ],
)
```

When `participantTileBuilder` or `emptyVideoBuilder` is supplied, retain existing builder behaviour exactly.

- [ ] **Step 4: Replace the bare bottom row with a safe-area floating dock**

Keep `controlsBuilder` as the complete override. For the default only, wrap `_buildDefaultControls(state)` in a padded rounded `DecoratedBox`; use 52–56 logical-pixel touch targets and preserve style overrides for controls. Continue conditionally omitting camera when `widget.audioOnly` is true.

```dart
DecoratedBox(
  decoration: BoxDecoration(
    color: _dockSurface,
    borderRadius: BorderRadius.circular(28),
  ),
  child: Padding(
    padding: _style?.controls?.padding ?? const EdgeInsets.all(8),
    child: _buildControls(state),
  ),
)
```

Do not add a new public control-surface style field in this task; existing
control-specific style fields and custom `controlsBuilder` remain available.

- [ ] **Step 5: Make default support surfaces visually consistent**

Update only the default branches of `_showDefaultLeaveDialog`, `_showParticipants`, `_buildError`, and `_buildInlineError` to use the same dark rounded surface, readable foreground colors, and Qriib-purple primary action. Existing custom `leaveDialogBuilder`, `participantsSheetBuilder`, and `errorBuilder` must still short-circuit first.

- [ ] **Step 6: Run the focused widget tests and make them pass**

Run:

```bash
cd qriib_meet && flutter test test/meetings/qriib_meeting_view_test.dart
```

Expected: PASS, including existing tests proving custom chrome, controls, tiles, panels, loading, error, and exit builders replace default regions.

- [ ] **Step 7: Commit the presentation implementation**

```bash
git add qriib_meet/lib/src/meetings/qriib_meeting_view.dart qriib_meet/test/meetings/qriib_meeting_view_test.dart
git commit -m "feat: redesign default Qriib meeting view"
```

### Task 3: Verify public API, package tests, and example compatibility

**Files:**
- Test: `qriib_meet/test/public_api_boundary_test.dart`
- Test: `qriib_meet/test/meetings/qriib_meeting_ui_test.dart`
- Test: `v4_simple_testapp/test/widget_test.dart`

**Interfaces:**
- Consumes: the completed premium default from Task 2 and unchanged public meeting configuration types.
- Produces: verified backward compatibility and a clean handoff.

- [ ] **Step 1: Run the package test suite**

Run:

```bash
cd qriib_meet && flutter test
```

Expected: PASS. In particular, the public boundary test must still find no engine implementation exposure, and the UI tests must still compile all documented style/builder customization entry points.

- [ ] **Step 2: Run static analysis**

Run:

```bash
cd qriib_meet && flutter analyze
```

Expected: no new analyzer errors or warnings from the presentation implementation.

- [ ] **Step 3: Run the example app widget test**

Run:

```bash
cd v4_simple_testapp && flutter test test/widget_test.dart
```

Expected: PASS. This confirms the developer example still compiles against the unchanged meeting API.

- [ ] **Step 4: Verify the working tree contains only intended implementation changes**

Run:

```bash
git status --short
```

Expected: no unintended files from this feature are modified. Preserve any
pre-existing user-owned changes outside the meeting-view implementation.
