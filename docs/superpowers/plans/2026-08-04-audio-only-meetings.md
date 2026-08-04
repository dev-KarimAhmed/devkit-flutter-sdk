# Audio-Only Meetings Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Join quick audio rooms through the meeting tool without camera capture, permission, preview, or controls.

**Architecture:** The test app passes `audioOnly: true` only after a successful quick-audio room creation. `QriibMeetings` forwards that explicit value to `MeetingIntegrationDataModel`; `PreJoinPage` and `RoomPage` use it to suppress all camera-specific work while retaining the normal audio meeting route.

**Tech Stack:** Flutter, `qriib_meet`, `meet_tool`, `flutter_test`.

## Global Constraints

- Quick video remains unchanged and defaults `audioOnly` to false.
- Audio-only must not request camera permission or publish a camera track.
- Hide camera controls in both pre-join and the in-meeting dock.
- Preserve microphone, participant, speaker/audio, chat, and leave behaviour.

---

### Task 1: Propagate the explicit audio-only signal

**Files:**
- Modify: `vconnct-meeting-tool/lib/features/common/data_models/meeting_integration_data_model.dart`
- Modify: `qriib_meet/lib/src/meetings/qriib_meetings.dart`
- Modify: `qriib_meet/test/meetings/qriib_meetings_test.dart`

- [ ] **Step 1: Write the failing Qriib API-contract test**

```dart
void _acceptAudioOnlyJoin(
  Future<void> Function({
    required BuildContext context,
    required String finalLink,
    String? userName,
    String? userImage,
    bool audioOnly,
    VoidCallback? onDisconnected,
  }) join,
) {}

test('join exposes an audio-only meeting option', () {
  _acceptAudioOnlyJoin(QriibMeetings().join);
});
```

- [ ] **Step 2: Run the test and confirm it fails**

Run: `flutter test test/meetings/qriib_meetings_test.dart`

Expected: FAIL because `join` has no `audioOnly` argument.

- [ ] **Step 3: Implement the model and adapter flag**

Add `required this.audioOnly` to `MeetingIntegrationDataModel`. Add
`this.audioOnly = false` to `QriibMeetings.join`, then pass it as
`audioOnly: audioOnly` while creating the model.

- [ ] **Step 4: Run the test and confirm it passes**

Run: `flutter test test/meetings/qriib_meetings_test.dart`

Expected: PASS.

### Task 2: Suppress camera behaviour in the meeting tool

**Files:**
- Modify: `vconnct-meeting-tool/lib/features/prejoin/ui/prejoin.dart`
- Modify: `vconnct-meeting-tool/lib/features/room/ui/room_screen.dart`
- Modify: `vconnct-meeting-tool/lib/features/room/ui/widgets/meeting_dock_sheet.dart`
- Test: tool prejoin/room widget tests beside their source feature tests.

- [ ] **Step 1: Write failing unit/widget tests**

Test that an audio-only `MeetingIntegrationDataModel` initializes pre-join with
`cameraEnabled: false`, and test that the dock does not render its video action
when its new `audioOnly` input is true.

- [ ] **Step 2: Run those tests and confirm they fail**

Run: `flutter test test/features/prejoin test/features/room`

Expected: FAIL because the model, pre-join, room page, and dock do not accept
or respect `audioOnly`.

- [ ] **Step 3: Implement minimal audio-only guards**

In `PreJoinPage.initState`, set `_enableVideo` to false whenever
`integration.audioOnly` is true. Guard every camera permission/capture call
with `!audioOnly`, use `TrackOption(enabled: false)` for the camera fast-connect
option, and omit pre-join camera preview/toggle/switch widgets. Pass
`audioOnly` into `RoomPage` and then `MeetingDockSheet`; omit the dock’s video
button when true and ensure room media permission checks skip camera.

- [ ] **Step 4: Run tool tests and analysis**

Run:

```bash
flutter test
flutter analyze
```

Expected: PASS with no analyzer issues.

### Task 3: Make quick audio join after room creation

**Files:**
- Modify: `v4_simple_testapp/lib/features/rooms/create_quick_audio_room_page.dart`
- Modify: `v4_simple_testapp/test/widget_test.dart`

- [ ] **Step 1: Write the failing page interaction test**

Add a widget test asserting the quick-audio endpoint’s successful result path
has an `onSuccess` handler; use a fake response containing `final_link` and
assert the handler calls the common Qriib join entry with `audioOnly: true`.

- [ ] **Step 2: Run the widget test and confirm it fails**

Run: `flutter test test/widget_test.dart`

Expected: FAIL because quick audio has no join-success handler.

- [ ] **Step 3: Implement the quick-audio success handler**

Add `onSuccess` to `EndpointPage` in `CreateQuickAudioRoomPage`, validate a
non-empty string `response['final_link']`, then call:

```dart
await widget.client.meetings.join(
  context: context,
  finalLink: finalLink,
  audioOnly: true,
);
```

- [ ] **Step 4: Run full consumer verification**

Run:

```bash
flutter pub get
flutter test
flutter analyze
flutter build apk --debug
```

Expected: every command succeeds and quick video retains its unchanged join
call without `audioOnly`.
