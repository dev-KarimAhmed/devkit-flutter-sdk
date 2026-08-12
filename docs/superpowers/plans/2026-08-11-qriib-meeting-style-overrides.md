# Qriib Meeting Style Overrides Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add typed, data-only styling for the built-in Qriib meeting screen while preserving current behavior and advanced builder overrides.

**Architecture:** `QriibMeetingUiConfig.style` owns simple presentation data. `QriibMeetingView` resolves that data while constructing its existing default components; a component builder, when supplied, remains the final replacement for that component. The engine, tokens, tracks, session lifecycle, and media permissions remain private.

**Tech Stack:** Flutter, `flutter_test`, public `qriib_meet` API.

## Global Constraints

- Do not export, accept, or expose a QriibKit/LiveKit implementation type through the public style API.
- `QriibMeetingUiConfig()` with no style must render exactly as the current default meeting UI.
- Existing top-level visual fields and builders remain source-compatible.
- Style values apply only to the SDK's default component; the matching builder has final rendering precedence.

---

### Task 1: Define the typed public style API

**Files:**
- Modify: `qriib_meet/lib/src/meetings/qriib_meeting_ui.dart`
- Modify: `qriib_meet/test/meetings/qriib_meeting_ui_test.dart`

**Interfaces:**
- Produces: `QriibMeetingStyle`, `QriibMeetingAppBarStyle`, `QriibMeetingControlsStyle`, `QriibMeetingControlStyle`, `QriibMeetingParticipantTileStyle`, `QriibMeetingSurfaceStyle`, and `QriibMeetingFeedbackStyle`.
- Produces: `QriibMeetingUiConfig({QriibMeetingStyle? style, ...})`.

- [ ] **Step 1: Write the failing style-value test**

```dart
const style = QriibMeetingStyle(
  appBar: QriibMeetingAppBarStyle(backIcon: Icons.close_rounded),
  controls: QriibMeetingControlsStyle(
    microphone: QriibMeetingControlStyle(
      enabledIcon: Icons.mic_none_rounded,
      buttonStyle: ButtonStyle(),
    ),
  ),
  participantTile: QriibMeetingParticipantTileStyle(
    borderRadius: BorderRadius.all(Radius.circular(28)),
  ),
);
const config = QriibMeetingUiConfig(style: style);

expect(config.style, same(style));
expect(style.appBar!.backIcon, Icons.close_rounded);
expect(style.controls!.microphone!.enabledIcon, Icons.mic_none_rounded);
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `cd qriib_meet && flutter test test/meetings/qriib_meeting_ui_test.dart`

Expected: FAIL because the style types and `style` field are undefined.

- [ ] **Step 3: Add immutable nullable style models**

```dart
class QriibMeetingStyle {
  const QriibMeetingStyle({
    this.backgroundColor,
    this.surfaceColor,
    this.accentColor,
    this.dangerColor,
    this.textStyle,
    this.appBar,
    this.controls,
    this.participantTile,
    this.participantsPanel,
    this.leaveDialog,
    this.feedback,
  });
}
```

`QriibMeetingControlStyle` supports enabled/disabled icons, background/foreground colors, icon size, tooltip, and `ButtonStyle`. `QriibMeetingAppBarStyle` supports colors, title/title resolver, title style, back icon, back icon color/tooltip, and `showBackButton`. `QriibMeetingSurfaceStyle` supports background, foreground, border, and radius. Add `style` to `QriibMeetingUiConfig` without removing existing fields.

- [ ] **Step 4: Run the configuration test to verify it passes**

Run: `cd qriib_meet && flutter test test/meetings/qriib_meeting_ui_test.dart`

Expected: PASS with no implementation types in the public API.

- [ ] **Step 5: Commit**

Run: `git add qriib_meet/lib/src/meetings/qriib_meeting_ui.dart qriib_meet/test/meetings/qriib_meeting_ui_test.dart && git commit -m "feat: add typed Qriib meeting style API"`

### Task 2: Render style overrides in the default meeting UI

**Files:**
- Modify: `qriib_meet/lib/src/meetings/qriib_meeting_view.dart`
- Modify: `qriib_meet/test/meetings/qriib_meeting_view_test.dart`

**Interfaces:**
- Consumes: the style types from Task 1.
- Produces: default app bar, controls, tiles, panels, dialog, loading, and error UI that honor style values.

- [ ] **Step 1: Add failing view tests**

```dart
expect(find.byTooltip('Close meeting'), findsOneWidget);
expect(find.byIcon(Icons.mic_none_rounded), findsOneWidget);
expect(find.byIcon(Icons.videocam_outlined), findsOneWidget);
expect(find.byIcon(Icons.people_alt_outlined), findsOneWidget);
expect(find.byIcon(Icons.phone_disabled_outlined), findsOneWidget);
expect(find.text('Ada has no video'), findsOneWidget);
```

Also assert the styled scaffold background, participant tile radius/border, participants sheet surface, and leave dialog surface. Add a regression where `controlsBuilder` returns `Text('Builder wins')` despite a controls style and assert the builder is rendered.

- [ ] **Step 2: Run the view test to verify it fails**

Run: `cd qriib_meet && flutter test test/meetings/qriib_meeting_view_test.dart`

Expected: FAIL because the default renderer does not resolve style values.

- [ ] **Step 3: Add style-resolution helpers**

```dart
Color get _backgroundColor =>
    _ui.style?.backgroundColor ?? _ui.backgroundColor ?? const Color(0xff101216);
Color get _surfaceColor =>
    _ui.style?.surfaceColor ?? _ui.surfaceColor ?? const Color(0xff21242a);
```

Use the same order for accent, danger, and text style. Do not change paths that invoke component builders.

- [ ] **Step 4: Style app bar and controls**

Make `_buildAppBar` construct a styled title and optional leading button. The leading callback calls `_confirmLeave()` so the explicit back action and `PopScope` share the safe exit flow. Make `_controlButton` resolve the per-control icon, tooltip, icon size, foreground/background color, and `ButtonStyle`; map microphone and camera enabled/disabled icons using `QriibMeetingState`.

- [ ] **Step 5: Style tiles, sheets, dialogs, and feedback**

Pass the participant-tile style into `_DefaultParticipantTile`; apply its border/radius/name/no-video values. Render the default participants sheet inside styled `Material`/`SafeArea`, pass leave-dialog surface values into the default `AlertDialog`, and apply feedback surface/icon/text values to default loading and error states. Existing builders remain the first rendering choice.

- [ ] **Step 6: Run the view test to verify it passes**

Run: `cd qriib_meet && flutter test test/meetings/qriib_meeting_view_test.dart`

Expected: PASS, including all pre-existing builder and lifecycle tests.

- [ ] **Step 7: Commit**

Run: `git add qriib_meet/lib/src/meetings/qriib_meeting_view.dart qriib_meet/test/meetings/qriib_meeting_view_test.dart && git commit -m "feat: apply styles to default meeting UI"`

### Task 3: Demonstrate data-only styling in the test app and documentation

**Files:**
- Modify: `v4_simple_testapp/lib/features/meetings/customized_video_meeting_page.dart`
- Modify: `v4_simple_testapp/test/customized_video_meeting_page_test.dart`
- Modify: `docs/qriib-meet-developer-guide.md`
- Modify: `qriib_meet/README.md`

**Interfaces:**
- Consumes: `QriibMeetingUiConfig(style: QriibMeetingStyle(...))`.
- Produces: a copyable developer example that uses style overrides first and labels builders as advanced.

- [ ] **Step 1: Write the failing test for style-first controls**

```dart
expect(find.text('Back button icon'), findsOneWidget);
expect(find.text('Microphone icon'), findsOneWidget);
expect(find.text('Control button shape'), findsOneWidget);
expect(find.text('Participant tile radius'), findsOneWidget);
expect(find.text('Use advanced builders'), findsOneWidget);
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `cd v4_simple_testapp && flutter test test/customized_video_meeting_page_test.dart`

Expected: FAIL because the example currently exposes builder toggles.

- [ ] **Step 3: Replace normal builder toggles with style selectors**

```dart
QriibMeetingUiConfig(
  style: QriibMeetingStyle(
    accentColor: selectedAccent.color,
    appBar: QriibMeetingAppBarStyle(backIcon: selectedBackIcon),
    controls: QriibMeetingControlsStyle(
      microphone: QriibMeetingControlStyle(
        enabledIcon: selectedMicrophoneIcon,
        buttonStyle: selectedShape.style,
      ),
    ),
    participantTile: QriibMeetingParticipantTileStyle(
      borderRadius: BorderRadius.circular(selectedRadius),
    ),
  ),
  controlsBuilder: useAdvancedBuilders ? _buildControls : null,
)
```

Keep one `Use advanced builders` switch. Supply the existing example builders only while it is enabled.

- [ ] **Step 4: Update public docs**

Add a `Style overrides` subsection before the builder API with a complete `QriibMeetingUiConfig(style: ...)` snippet. State the resolution rule: style values change default UI; matching builders replace that part entirely.

- [ ] **Step 5: Run focused app tests**

Run: `cd v4_simple_testapp && flutter test test/customized_video_meeting_page_test.dart test/widget_test.dart`

Expected: PASS without connecting to a meeting.

- [ ] **Step 6: Commit**

Run: `git add v4_simple_testapp/lib/features/meetings/customized_video_meeting_page.dart v4_simple_testapp/test/customized_video_meeting_page_test.dart docs/qriib-meet-developer-guide.md qriib_meet/README.md && git commit -m "docs: demonstrate Qriib meeting style overrides"`

### Task 4: Verify package and example integration

**Files:**
- Verify: `qriib_meet/lib/`, `qriib_meet/test/`, `v4_simple_testapp/lib/`, `v4_simple_testapp/test/`

**Interfaces:**
- Consumes: all public style models, default renderer changes, documentation, and example controls.
- Produces: a clean Qriib meeting package and Android test application build.

- [ ] **Step 1: Format and analyze the package**

Run in `qriib_meet`: `dart format lib test && flutter analyze && flutter test && flutter pub publish --dry-run`

Expected: formatting completes, analysis and tests pass, and the publish dry run has no errors.

- [ ] **Step 2: Format, analyze, test, and build the example**

Run in `v4_simple_testapp`: `dart format lib test && flutter analyze && flutter test && flutter build apk --debug`

Expected: all commands pass and `build/app/outputs/flutter-apk/app-debug.apk` exists.

- [ ] **Step 3: Commit formatting-only changes if present**

Run: `git add qriib_meet v4_simple_testapp && git commit -m "test: verify meeting style overrides"`
