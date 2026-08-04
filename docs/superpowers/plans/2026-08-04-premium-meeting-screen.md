# Premium Meeting Screen Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Deliver a polished default Qriib meeting screen with a provider-neutral public configuration, theme, builders, callbacks, and session API.

**Architecture:** `QriibMeetings.join` continues to own validation, permissions, connection, and route navigation. It wraps the internal `MeetingEngineSession` in Qriib-named public models before constructing `QriibMeetingView`; the view owns the premium default presentation but delegates every media action to that neutral session wrapper.

**Tech Stack:** Flutter Material, Dart 3.6+, `livekit_client` only in `lib/src/engine/`, `flutter_test`, `flutter_lints`.

## Global Constraints

- Keep `QriibMeetings.join` source-compatible; add only an optional `QriibMeetingConfiguration? configuration` parameter.
- Do not expose a media-provider package, type, endpoint, token, or room object in `lib/qriib_meet.dart` or any new public type.
- The default screen must be usable with one, two, or many participants and without a custom configuration.
- Consumer builders receive Qriib models and a video child widget, never an internal engine object.
- Preserve the current camera, microphone, leave, permission, route, and `onDisconnected` behaviour.

---

### Task 1: Public neutral meeting customization contract

**Files:**
- Create: `qriib_meet/lib/src/meetings/qriib_meeting_configuration.dart`
- Modify: `qriib_meet/lib/qriib_meet.dart`
- Test: `qriib_meet/test/meetings/qriib_meeting_configuration_test.dart`

**Interfaces:**
- Produces `QriibMeetingConfiguration`, `QriibMeetingTheme`, `QriibMeetingState`, `QriibMeetingParticipant`, abstract `QriibMeetingSession`, `QriibParticipantBuilder`, `QriibMeetingTopBarBuilder`, and `QriibMeetingControlsBuilder`.
- `QriibMeetingSession` exposes `state`, `setCameraEnabled`, `setMicrophoneEnabled`, `leave`, and `videoViewFor(QriibMeetingParticipant)`. Its public contract contains Flutter and Qriib types only.
- Consumed by the internal adapter, `QriibMeetingView`, and `QriibMeetings.join` in later tasks.

- [ ] **Step 1: Write the failing public-contract test**

```dart
test('default meeting configuration provides a premium theme', () {
  const configuration = QriibMeetingConfiguration();

  expect(configuration.showTopBar, isTrue);
  expect(configuration.theme.primaryColor, const Color(0xFF8B6CFF));
  expect(configuration.theme.leaveIcon, Icons.call_end_rounded);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `cd qriib_meet && flutter test test/meetings/qriib_meeting_configuration_test.dart`

Expected: FAIL because `QriibMeetingConfiguration` is undefined.

- [ ] **Step 3: Implement the neutral contract and export it**

```dart
class QriibMeetingConfiguration {
  const QriibMeetingConfiguration({
    this.theme = const QriibMeetingTheme(),
    this.showParticipantNames = true,
    this.showTopBar = true,
    this.participantBuilder,
    this.topBarBuilder,
    this.controlsBuilder,
    this.onCameraChanged,
    this.onMicrophoneChanged,
    this.onLeaveRequested,
  });
}
```

Define every documented field and builder typedef in the same file. Export the
file from `lib/qriib_meet.dart`; do not export engine files.

- [ ] **Step 4: Run the test and analyzer to verify it passes**

Run: `cd qriib_meet && flutter test test/meetings/qriib_meeting_configuration_test.dart && flutter analyze`

Expected: PASS and `No issues found`.

- [ ] **Step 5: Commit only task files**

```bash
git add qriib_meet/lib/qriib_meet.dart \
  qriib_meet/lib/src/meetings/qriib_meeting_configuration.dart \
  qriib_meet/test/meetings/qriib_meeting_configuration_test.dart
git commit -m "feat: add meeting customization contract"
```

### Task 2: Internal implementation of the neutral session

**Files:**
- Create: `qriib_meet/lib/src/meetings/qriib_meeting_session.dart`
- Test: `qriib_meet/test/meetings/qriib_meeting_session_test.dart`

**Interfaces:**
- Consumes the abstract `QriibMeetingSession` from task 1 plus `MeetingEngineSession`, `MeetingSessionState`, and `MeetingParticipant` from `lib/src/engine/meeting_engine.dart`.
- Produces a private `_QriibMeetingSession implements QriibMeetingSession`, whose `state` is a `ValueListenable<QriibMeetingState>`.
- The adapter keeps its `MeetingEngineSession` private while its neutral `videoViewFor` implementation supplies the real video widget to the public view.

- [ ] **Step 1: Write the failing delegation test**

```dart
test('session delegates camera, microphone, and leave actions', () async {
  final engine = _FakeEngineSession();
  final session = createQriibMeetingSession(engine);

  await session.setCameraEnabled(false);
  await session.setMicrophoneEnabled(false);
  await session.leave();

  expect(engine.cameraCalls, [false]);
  expect(engine.microphoneCalls, [false]);
  expect(engine.leaveCalls, 1);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `cd qriib_meet && flutter test test/meetings/qriib_meeting_session_test.dart`

Expected: FAIL because `createQriibMeetingSession` is undefined.

- [ ] **Step 3: Implement state mapping and safe disposal**

Add a library-private `_QriibMeetingSession` and a non-exported
`createQriibMeetingSession(MeetingEngineSession)` helper used only by
`QriibMeetings`. Wrap the engine `ValueListenable`, map every participant to
`QriibMeetingParticipant`, forward each action exactly once, and remove the
engine listener when `leave` completes.

- [ ] **Step 4: Run the session test and analyzer**

Run: `cd qriib_meet && flutter test test/meetings/qriib_meeting_session_test.dart && flutter analyze`

Expected: PASS and `No issues found`.

- [ ] **Step 5: Commit only task files**

```bash
git add qriib_meet/lib/src/meetings/qriib_meeting_session.dart \
  qriib_meet/test/meetings/qriib_meeting_session_test.dart
git commit -m "feat: expose neutral meeting session"
```

### Task 3: Premium default meeting view and builder slots

**Files:**
- Modify: `qriib_meet/lib/src/engine/meeting_screen.dart`
- Test: `qriib_meet/test/engine/meeting_screen_test.dart`

**Interfaces:**
- Consumes `QriibMeetingConfiguration`, `QriibMeetingState`,
  `QriibMeetingParticipant`, and `QriibMeetingSession`.
- Produces public `QriibMeetingView(session: ..., configuration: ...)`.
- Calls `participantBuilder(context, participant, video, session)`,
  `topBarBuilder(context, state, session)`, and
  `controlsBuilder(context, state, session)` when supplied.

- [ ] **Step 1: Write failing widget tests for the premium default and slots**

```dart
testWidgets('uses the supplied participant and controls builders', (tester) async {
  await tester.pumpWidget(MaterialApp(
    home: QriibMeetingView(
      session: session,
      configuration: QriibMeetingConfiguration(
        participantBuilder: (_, participant, __, ___) => Text('tile:${participant.label}'),
        controlsBuilder: (_, __, ___) => const Text('custom controls'),
      ),
    ),
  ));

  expect(find.text('tile:You'), findsOneWidget);
  expect(find.text('custom controls'), findsOneWidget);
});
```

Add a separate test that a `false` result from `onLeaveRequested` does not call
the fake session's `leave` method.

- [ ] **Step 2: Run the widget tests to verify they fail**

Run: `cd qriib_meet && flutter test test/engine/meeting_screen_test.dart`

Expected: FAIL because `QriibMeetingView` and builder support do not exist.

- [ ] **Step 3: Implement the view**

Replace the minimal grid with the dark premium default: adaptive grid,
rounded clipped tiles, gradient name labels, video-off placeholder, optional
top bar, and floating controls surface. Build the default camera, microphone,
and leave buttons from `QriibMeetingTheme`; call configuration callbacks after
camera/microphone changes. Before the leave action, await
`onLeaveRequested`; only leave and pop when its result is not `false`.

- [ ] **Step 4: Run all screen tests and analyzer**

Run: `cd qriib_meet && flutter test test/engine/meeting_screen_test.dart && flutter analyze`

Expected: PASS and `No issues found`.

- [ ] **Step 5: Commit only task files**

```bash
git add qriib_meet/lib/src/engine/meeting_screen.dart \
  qriib_meet/test/engine/meeting_screen_test.dart
git commit -m "feat: add premium customizable meeting view"
```

### Task 4: Connect the public configuration to joining and document it

**Files:**
- Modify: `qriib_meet/lib/src/meetings/qriib_meetings.dart`
- Modify: `qriib_meet/README.md`
- Modify: `docs/qriib-meet-developer-guide.md`
- Test: `qriib_meet/test/meetings/qriib_meetings_test.dart`
- Test: `v4_simple_testapp/test/widget_test.dart`

**Interfaces:**
- Consumes the task-1 configuration, task-2 `createQriibMeetingSession` helper, and task-3 view.
- Produces `QriibMeetings.join(..., configuration: ...)` with source-compatible
  optional configuration.

- [ ] **Step 1: Write the failing navigation/configuration test**

```dart
testWidgets('forwards a custom configuration to the pushed meeting view', (tester) async {
  final configuration = QriibMeetingConfiguration(
    controlsBuilder: (_, __, ___) => const Text('branded controls'),
  );

  // Arrange a fake engine and valid synthetic final link, invoke join,
  // then assert the pushed route contains the custom controls text.
  expect(find.text('branded controls'), findsOneWidget);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `cd qriib_meet && flutter test test/meetings/qriib_meetings_test.dart`

Expected: FAIL because `join` has no `configuration` parameter.

- [ ] **Step 3: Wire the facade and document consumer usage**

Add `QriibMeetingConfiguration? configuration` after `userImage`, wrap the
connected engine session with `createQriibMeetingSession`, and push
`QriibMeetingView` with `configuration ?? const QriibMeetingConfiguration()`.
Add a README example that customizes the primary colour and uses a controls
builder without importing the engine or a provider package.

- [ ] **Step 4: Run complete verification**

Run:

```bash
cd qriib_meet && flutter test && flutter analyze
cd ../v4_simple_testapp && flutter test && flutter analyze && flutter build apk --debug
```

Expected: all tests pass, both analyzers report `No issues found`, and the APK
is produced at `build/app/outputs/flutter-apk/app-debug.apk`.

- [ ] **Step 5: Commit only task files**

```bash
git add qriib_meet/lib/src/meetings/qriib_meetings.dart \
  qriib_meet/README.md docs/qriib-meet-developer-guide.md \
  qriib_meet/test/meetings/qriib_meetings_test.dart \
  v4_simple_testapp/test/widget_test.dart
git commit -m "feat: configure premium meeting join experience"
```
