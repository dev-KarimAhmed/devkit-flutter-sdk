# Premium Room Tester Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a dark, premium room-endpoint playground in which every room API has a dedicated, understandable Dart page.

**Architecture:** `main.dart` constructs and closes one `QriibMeetClient`, applies the app theme, and presents a dashboard. The dashboard routes to focused endpoint pages under `lib/features/rooms/`; each page contains its controllers, field labels, validation, and one visible call to `client.rooms`. Reusable form and response presentation lives in `lib/ui/`.

**Tech Stack:** Flutter Material 3, `qriib_meet`, `flutter_test`.

## Global Constraints

- The test app must make requests only through `QriibMeetClient`; no Dio or raw HTTP code belongs in the app.
- Preserve quick-video creation followed by `client.meetings.join(context: context, finalLink: finalLink)`.
- Keep one Dart file for each listed room endpoint.
- Present structured API error messages before a generic fallback.
- Do not alter credentials, native project configuration, or the SDK public API.

---

## File Structure

- Modify: `v4_simple_testapp/lib/main.dart` — app theme, client lifecycle, and dashboard entry.
- Create: `v4_simple_testapp/lib/ui/tester_theme.dart` — dark Material 3 colour scheme and input/button styling.
- Create: `v4_simple_testapp/lib/ui/endpoint_page.dart` — standard premium page shell, field layout, run lifecycle, formatted result panel.
- Create: `v4_simple_testapp/lib/features/rooms/room_dashboard_page.dart` — grouped endpoint cards and routes.
- Create: `v4_simple_testapp/lib/features/rooms/create_invitation_link_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/create_quick_audio_room_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/create_quick_video_room_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/create_scheduled_audio_room_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/create_scheduled_video_room_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/end_room_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/fetch_past_rooms_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/get_active_room_info_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/get_active_rooms_info_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/join_room_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/get_room_status_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/start_scheduled_room_page.dart`
- Modify: `v4_simple_testapp/test/widget_test.dart` — dashboard and endpoint-page rendering tests.

### Task 1: Premium shared tester UI

**Files:**
- Create: `v4_simple_testapp/lib/ui/tester_theme.dart`
- Create: `v4_simple_testapp/lib/ui/endpoint_page.dart`
- Test: `v4_simple_testapp/test/widget_test.dart`

**Interfaces:**
- Produces `TesterTheme.materialTheme`.
- Produces `EndpointPage`, a stateful page taking `title`, `description`, `client`, `fields`, and `Future<Map<String, dynamic>> Function()`.
- Produces `EndpointTextField` and `EndpointDropdownField` to make labels and defaults consistent.
- Test helper in `test/widget_test.dart`: `_testClient()` returns `QriibMeetClient.withProjectCredentials(apiKey: 'test-key', secretKey: 'test-secret', enableNetworkLogging: false)`; widget tests do not tap the run button and therefore make no network request.

- [ ] **Step 1: Write the failing widget test**

```dart
testWidgets('endpoint page shows its action and formatted result area', (tester) async {
  await tester.pumpWidget(const MaterialApp(home: _TestEndpointPage()));

  expect(find.text('Create quick video room'), findsOneWidget);
  expect(find.text('Run endpoint'), findsOneWidget);
  expect(find.text('Response'), findsOneWidget);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/widget_test.dart`

Expected: FAIL because `_TestEndpointPage` and shared endpoint UI do not exist.

- [ ] **Step 3: Implement the minimal shared presentation**

Create `TesterTheme.materialTheme` with a dark `ColorScheme`, rounded input outlines, and filled primary buttons. Create `EndpointPage` with a dark `Scaffold`, top app bar, title/description, supplied fields, a `Run endpoint` button, loading state, and a response panel. Encode successful maps with `JsonEncoder.withIndent('  ')`; map `QriibMeetException` and `VCloudError` through `messageFromResponseBody` before using an unexpected-error fallback.

- [ ] **Step 4: Run the test to verify it passes**

Run: `flutter test test/widget_test.dart`

Expected: PASS.

- [ ] **Step 5: Commit the shared UI**

```bash
git add v4_simple_testapp/lib/ui v4_simple_testapp/test/widget_test.dart
git commit -m "feat: add premium tester UI shell"
```

### Task 2: Dashboard and configured client

**Files:**
- Create: `v4_simple_testapp/lib/features/rooms/room_dashboard_page.dart`
- Modify: `v4_simple_testapp/lib/main.dart`
- Test: `v4_simple_testapp/test/widget_test.dart`

**Interfaces:**
- Consumes `TesterTheme.materialTheme` and a configured `QriibMeetClient`.
- Produces `RoomDashboardPage(client: QriibMeetClient)` with cards named Create invitation link, Create quick audio room, Create quick video room, Create scheduled audio room, Create scheduled video room, End room, Fetch past rooms, Get active room info, Get active rooms info, Join room, Get room status, and Start scheduled room.

- [ ] **Step 1: Write the failing dashboard test**

```dart
testWidgets('dashboard groups room endpoint cards', (tester) async {
  await tester.pumpWidget(const VCloudTestApp());

  expect(find.text('Create rooms'), findsOneWidget);
  expect(find.text('Manage a room'), findsOneWidget);
  expect(find.text('Inspect rooms'), findsOneWidget);
  expect(find.text('Create quick video room'), findsOneWidget);
  expect(find.text('Get room status'), findsOneWidget);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/widget_test.dart`

Expected: FAIL because the current dropdown form has no endpoint card groups.

- [ ] **Step 3: Implement the dashboard route and client ownership**

Replace the conditional operation form in `main.dart` with `VCloudTestApp` and a stateful host that creates `QriibMeetClient.withProjectCredentials` from `Config`, supplies it to `RoomDashboardPage`, and closes it in `dispose`. Implement the grouped dashboard cards and routes; import the endpoint page classes even before their bodies are added.

- [ ] **Step 4: Run the test to verify it passes**

Run: `flutter test test/widget_test.dart`

Expected: PASS.

- [ ] **Step 5: Commit the dashboard**

```bash
git add v4_simple_testapp/lib/main.dart v4_simple_testapp/lib/features/rooms/room_dashboard_page.dart v4_simple_testapp/test/widget_test.dart
git commit -m "feat: add room tester dashboard"
```

### Task 3: Create-room endpoint pages

**Files:**
- Create: `v4_simple_testapp/lib/features/rooms/create_invitation_link_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/create_quick_audio_room_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/create_quick_video_room_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/create_scheduled_audio_room_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/create_scheduled_video_room_page.dart`
- Test: `v4_simple_testapp/test/widget_test.dart`

**Interfaces:**
- Each page takes `QriibMeetClient client`.
- Quick pages call `client.rooms.createQuickAudioRoom` or `client.rooms.createQuickVideoRoom` with project ID, name, client room ID, moderator ID, maximum participants, empty timeout, and `V4RoomMetadata`.
- Scheduled pages call `client.rooms.createScheduledAudioRoom` or `client.rooms.createScheduledVideoRoom` with project ID, client room ID, start time, maximum participants, empty timeout, and metadata.
- The invitation page calls `client.rooms.createInvitationLink(roomId: ..., role: ...)`.

- [ ] **Step 1: Write the failing form test**

```dart
testWidgets('quick video page explains its required room fields', (tester) async {
  await tester.pumpWidget(_appWith(CreateQuickVideoRoomPage(client: _testClient())));

  expect(find.text('Project ID'), findsOneWidget);
  expect(find.text('Client room ID'), findsOneWidget);
  expect(find.text('Room title'), findsOneWidget);
  expect(find.text('Run endpoint'), findsOneWidget);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/widget_test.dart`

Expected: FAIL because `CreateQuickVideoRoomPage` does not exist.

- [ ] **Step 3: Implement one file per create endpoint**

Give each page its own controllers and `dispose`. Build the metadata object locally in every create-room page so the endpoint request is readable in that file. Validate required text fields before the call. In the quick-video page, after a successful map includes a non-empty `final_link`, call:

```dart
await client.meetings.join(context: context, finalLink: finalLink);
```

Use the endpoint page shell to render fields and responses.

- [ ] **Step 4: Run the test to verify it passes**

Run: `flutter test test/widget_test.dart`

Expected: PASS.

- [ ] **Step 5: Commit create endpoints**

```bash
git add v4_simple_testapp/lib/features/rooms/create_*.dart v4_simple_testapp/test/widget_test.dart
git commit -m "feat: split room creation endpoints into pages"
```

### Task 4: Manage-room endpoint pages

**Files:**
- Create: `v4_simple_testapp/lib/features/rooms/end_room_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/join_room_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/start_scheduled_room_page.dart`
- Test: `v4_simple_testapp/test/widget_test.dart`

**Interfaces:**
- `EndRoomPage` calls `client.rooms.endRoom(roomId)`.
- `JoinRoomPage` calls `client.rooms.joinRoom(roomId: roomId, userInfo: V4UserInfo(name: userName))`.
- `StartScheduledRoomPage` calls `client.rooms.startScheduledRoom(roomId, name: nameOrNull)`.

- [ ] **Step 1: Write the failing manage-page test**

```dart
testWidgets('join room page exposes room and user fields', (tester) async {
  await tester.pumpWidget(_appWith(JoinRoomPage(client: _testClient())));

  expect(find.text('Room ID'), findsOneWidget);
  expect(find.text('User name'), findsOneWidget);
  expect(find.text('Run endpoint'), findsOneWidget);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/widget_test.dart`

Expected: FAIL because `JoinRoomPage` does not exist.

- [ ] **Step 3: Implement the three manage pages**

Create independent pages using `EndpointPage`. Each page owns the minimal set of controllers, validates the required room ID (and user name for join), makes exactly one direct `client.rooms` call, and disposes its controllers.

- [ ] **Step 4: Run the test to verify it passes**

Run: `flutter test test/widget_test.dart`

Expected: PASS.

- [ ] **Step 5: Commit manage endpoints**

```bash
git add v4_simple_testapp/lib/features/rooms/end_room_page.dart v4_simple_testapp/lib/features/rooms/join_room_page.dart v4_simple_testapp/lib/features/rooms/start_scheduled_room_page.dart v4_simple_testapp/test/widget_test.dart
git commit -m "feat: add room management endpoint pages"
```

### Task 5: Inspect-room endpoint pages and final verification

**Files:**
- Create: `v4_simple_testapp/lib/features/rooms/fetch_past_rooms_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/get_active_room_info_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/get_active_rooms_info_page.dart`
- Create: `v4_simple_testapp/lib/features/rooms/get_room_status_page.dart`
- Modify: `v4_simple_testapp/test/widget_test.dart`

**Interfaces:**
- `FetchPastRoomsPage` calls `client.rooms.fetchPastRooms(roomIds: ..., from: ..., limit: ..., orderBy: ...)`.
- `GetActiveRoomInfoPage` calls `client.rooms.getActiveRoomInfo(roomId)`.
- `GetActiveRoomsInfoPage` calls `client.rooms.getActiveRoomsInfo()`.
- `GetRoomStatusPage` calls `client.rooms.getRoomStatus(roomId)`.

- [ ] **Step 1: Write the failing inspect-page test**

```dart
testWidgets('past rooms page exposes pagination and order fields', (tester) async {
  await tester.pumpWidget(_appWith(FetchPastRoomsPage(client: _testClient())));

  expect(find.text('Room IDs (comma-separated)'), findsOneWidget);
  expect(find.text('From'), findsOneWidget);
  expect(find.text('Limit'), findsOneWidget);
  expect(find.text('Order by'), findsOneWidget);
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/widget_test.dart`

Expected: FAIL because `FetchPastRoomsPage` does not exist.

- [ ] **Step 3: Implement the four inspect pages**

Create standalone endpoint pages. Parse optional comma-separated room IDs and optional integer `from`/`limit` only in `FetchPastRoomsPage`; use a local `V4PastRoomsOrder` dropdown. The other pages each contain a single, visible API call and only the fields their endpoint requires.

- [ ] **Step 4: Run full verification**

Run:

```bash
flutter test
flutter analyze
flutter build apk --debug
```

Expected: all tests and analyzer pass; debug APK builds successfully.

- [ ] **Step 5: Commit inspect endpoints**

```bash
git add v4_simple_testapp/lib/features/rooms/fetch_past_rooms_page.dart v4_simple_testapp/lib/features/rooms/get_active_room_info_page.dart v4_simple_testapp/lib/features/rooms/get_active_rooms_info_page.dart v4_simple_testapp/lib/features/rooms/get_room_status_page.dart v4_simple_testapp/test/widget_test.dart
git commit -m "feat: add room inspection endpoint pages"
```
