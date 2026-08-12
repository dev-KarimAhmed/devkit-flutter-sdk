# Complete Qriib Test App Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn `v4_simple_testapp` into a complete, navigable reference for every public Qriib REST operation and both default and customized meeting UI entry points.

**Architecture:** `main.dart` creates one configured `QriibMeetClient` and restores `DashboardPage` as the home. The dashboard is the index of the already separated endpoint pages; one new meeting page demonstrates the public `QriibMeetingUiConfig` facade, using only safe Qriib context and actions.

**Tech Stack:** Flutter, `flutter_test`, `qriib_meet`, Material 3.

## Global Constraints

- Keep credentials exclusively in ignored `v4_simple_testapp/lib/config.dart`; do not add real values to tracked files.
- Each SDK endpoint example remains in its own feature file under `lib/features/<domain>/`.
- The test app must call only public `qriib_meet` APIs and must not use Dio or internal QriibKit types.
- Preserve selectable response and error content supplied by `EndpointPage`.

---

### Task 1: Restore the complete endpoint dashboard

**Files:**
- Modify: `v4_simple_testapp/lib/main.dart`
- Verify: `v4_simple_testapp/test/widget_test.dart`

**Interfaces:**
- Consumes: `DashboardPage({required QriibMeetClient client})` from `lib/features/rooms/room_dashboard_page.dart`.
- Produces: `QriibTestApp` whose home is the full endpoint dashboard and which closes its single client in `dispose`.

- [ ] **Step 1: Update the failing dashboard expectation**

Replace the old single-meeting assertion with an assertion that the root page presents the resource groups and both meeting cards:

```dart
expect(find.text('Qriib API playground'), findsOneWidget);
expect(find.text('Video meeting'), findsOneWidget);
expect(find.text('Customized video meeting'), findsOneWidget);
expect(find.text('Create rooms'), findsOneWidget);
expect(find.text('Manage a room'), findsOneWidget);
expect(find.text('Inspect rooms'), findsOneWidget);
expect(find.text('Analytics'), findsOneWidget);
expect(find.text('Projects'), findsOneWidget);
expect(find.text('Recordings'), findsOneWidget);
```

- [ ] **Step 2: Run the widget test to verify it fails**

Run: `cd v4_simple_testapp && flutter test test/widget_test.dart`

Expected: FAIL because the current home is the isolated `VideoCallButton`, not `DashboardPage`.

- [ ] **Step 3: Restore the dashboard as the app home**

Import `features/rooms/room_dashboard_page.dart`, remove `VideoCallButton` and its second hard-coded client, and render:

```dart
@override
Widget build(BuildContext context) => DashboardPage(client: _client);
```

Keep client creation in `initState` using `Config` and keep `_client.close()` in `dispose`.

- [ ] **Step 4: Run the widget test to verify it passes**

Run: `cd v4_simple_testapp && flutter test test/widget_test.dart`

Expected: PASS after the customized card is added in Task 2.

- [ ] **Step 5: Commit the dashboard restoration**

```bash
git add v4_simple_testapp/lib/main.dart v4_simple_testapp/test/widget_test.dart
git commit -m "feat: restore Qriib test app dashboard"
```

### Task 2: Add a dedicated customized-meeting feature page

**Files:**
- Create: `v4_simple_testapp/lib/features/meetings/customized_video_meeting_page.dart`
- Modify: `v4_simple_testapp/lib/features/rooms/room_dashboard_page.dart`
- Test: `v4_simple_testapp/test/customized_video_meeting_page_test.dart`

**Interfaces:**
- Consumes: `QriibMeetClient.meetings.join({required BuildContext context, required String finalLink, String? roomId, String? userName, QriibMeetingUiConfig? ui})`.
- Produces: `CustomizedVideoMeetingPage({required QriibMeetClient client})`, navigable from the `Video meeting` dashboard section.

- [ ] **Step 1: Write the failing widget test**

Build the page with non-network test credentials and assert that it exposes the custom feature controls and joining action:

```dart
await tester.pumpWidget(_TestApp(
  child: CustomizedVideoMeetingPage(client: client),
));

expect(find.text('Customized video meeting'), findsOneWidget);
expect(find.text('Accent color'), findsOneWidget);
expect(find.text('Use custom app bar'), findsOneWidget);
expect(find.text('Use custom controls'), findsOneWidget);
expect(find.text('Open customized meeting'), findsOneWidget);
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `cd v4_simple_testapp && flutter test test/customized_video_meeting_page_test.dart`

Expected: FAIL because the page does not exist.

- [ ] **Step 3: Implement the isolated customization example**

Create a stateful page with inputs for `final_link`, optional room ID, and user name. Add a color selector limited to a small named palette and toggles for a custom app bar, controls, participant tile, and leave dialog. Build the UI config only from enabled controls:

```dart
QriibMeetingUiConfig(
  accentColor: selectedColor,
  appBarBuilder: useAppBar ? _buildAppBar : null,
  controlsBuilder: useControls ? _buildControls : null,
  participantTileBuilder: useTiles ? _buildParticipantTile : null,
  leaveDialogBuilder: useLeaveDialog ? _buildLeaveDialog : null,
)
```

The custom builders must use `QriibMeetingChromeContext`, `QriibMeetingControlsContext`, `QriibParticipantTileContext`, and `QriibMeetingExitContext` only. Controls call safe `actions` methods; they must not expose or import implementation-level media objects.

- [ ] **Step 4: Register the page in the dashboard**

Add a second card to the existing `Video meeting` section:

```dart
_EndpointCardData(
  title: 'Customized video meeting',
  description: 'Open a meeting with Qriib colors and custom UI slots.',
  icon: Icons.tune_rounded,
  page: CustomizedVideoMeetingPage(client: client),
),
```

- [ ] **Step 5: Run focused tests**

Run: `cd v4_simple_testapp && flutter test test/customized_video_meeting_page_test.dart test/widget_test.dart`

Expected: PASS without making a network request.

- [ ] **Step 6: Commit the new feature example**

```bash
git add v4_simple_testapp/lib/features/meetings/customized_video_meeting_page.dart v4_simple_testapp/lib/features/rooms/room_dashboard_page.dart v4_simple_testapp/test/customized_video_meeting_page_test.dart v4_simple_testapp/test/widget_test.dart
git commit -m "feat: add customizable meeting test page"
```

### Task 3: Validate the complete reference application

**Files:**
- Verify: `v4_simple_testapp/lib/`
- Verify: `v4_simple_testapp/test/`

**Interfaces:**
- Consumes: all dashboard pages and `QriibMeetClient` resources.
- Produces: a statically clean, testable Android reference app.

- [ ] **Step 1: Confirm all public resource groups have a dashboard entry**

Run:

```bash
rg -n "Video meeting|Create rooms|Manage a room|Inspect rooms|Analytics|Projects|Recordings" v4_simple_testapp/lib/features/rooms/room_dashboard_page.dart
```

Expected: the command finds each group title exactly where the dashboard defines its sections.

- [ ] **Step 2: Run formatting and static analysis**

Run:

```bash
cd v4_simple_testapp
dart format lib test
flutter analyze
```

Expected: formatting completes and analysis reports no issues.

- [ ] **Step 3: Run the full test suite**

Run: `cd v4_simple_testapp && flutter test`

Expected: PASS, including existing response/error, meeting-link, project-update, dashboard, and customized-meeting tests.

- [ ] **Step 4: Build the Android debug APK**

Run: `cd v4_simple_testapp && flutter build apk --debug`

Expected: Flutter completes the Android debug build successfully.

- [ ] **Step 5: Commit any formatting-only changes**

```bash
git add v4_simple_testapp
git commit -m "test: verify complete Qriib test app"
```
