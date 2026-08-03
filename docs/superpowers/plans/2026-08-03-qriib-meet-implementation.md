# qriib_meet Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the publishable `qriib_meet` Flutter package with neutral rooms and meeting APIs and a minimal internal camera/microphone/participant engine.

**Architecture:** `QriibMeetClient` composes the existing `VCloudClient.rooms` resource with a Flutter-only `QriibMeetings` launcher. JWT parsing, media connection, and video rendering remain under `lib/src/engine/`; the public library exposes no media-provider types, raw tokens, or endpoint configuration.

**Tech Stack:** Flutter, Dart 3.6+, `vcloud`, `livekit_client` 2.5.4, `permission_handler`, `flutter_test`, and `flutter_lints`.

## Global Constraints

- Create `qriib_meet` as a Flutter package; it must be publishable and contain no `path:` or private Git dependency.
- Depend on hosted `vcloud`, not on `meet_tool`, and keep `vcloud` free of media dependencies.
- For sibling-repository development only, an uncommitted `dependency_overrides.yaml` may point `vcloud` to `../vcloud_flutter_sdk`; never commit that file or a `path:` entry to `pubspec.yaml`.
- Public exports, README, and examples must not mention media-provider names, raw tokens, or media-provider types.
- `rooms` delegates to `VCloudClient.rooms`; do not copy REST paths, signing, models, or credential handling.
- The initial meeting feature includes only camera, microphone, local video, and remote participant video.
- Never log or place a `finalLink`, JWT, decoded payload, API key, or API secret in an exception, test expectation, or documentation.
- The engine owns a private production signaling endpoint default and contains no API key or secret.
- Document required Android and iOS camera/microphone host permissions.

---

## File Structure

```text
qriib_meet/
  lib/
    qriib_meet.dart                         # Public exports only
    src/
      qriib_meet_client.dart                # Public composition root implementation
      rooms/qriib_rooms.dart                # Delegating rooms facade
      meetings/qriib_meetings.dart          # Public neutral join facade
      meetings/qriib_meet_exception.dart    # Neutral public error type
      engine/final_link_parser.dart          # Private opaque-link validation
      engine/meeting_engine.dart             # Internal engine/session contracts
      engine/media_meeting_engine.dart       # Media-provider adapter
      engine/meeting_screen.dart             # Minimal camera/audio/participant UI
      engine/meeting_participant_tile.dart   # Internal video tile rendering
  test/
    qriib_meet_client_test.dart
    rooms/qriib_rooms_test.dart
    engine/final_link_parser_test.dart
    meetings/qriib_meetings_test.dart
    engine/meeting_screen_test.dart
  README.md
  CHANGELOG.md
  pubspec.yaml
```

### Task 1: Scaffold the publishable package and neutral client surface

**Files:**
- Create: `qriib_meet/pubspec.yaml`
- Create: `qriib_meet/lib/qriib_meet.dart`
- Create: `qriib_meet/lib/src/qriib_meet_client.dart`
- Create: `qriib_meet/lib/src/rooms/qriib_rooms.dart`
- Create: `qriib_meet/test/qriib_meet_client_test.dart`

**Interfaces:**
- Consumes: `VCloudClient` and `RoomsResource` from hosted `vcloud`.
- Produces: `QriibMeetClient(VCloudClient vcloud)`, `QriibMeetClient.rooms`, and `QriibMeetClient.meetings`.

- [ ] **Step 1: Create the Flutter package and declare only publishable dependencies**

Run:

```bash
flutter create --template=package qriib_meet
```

Set the Dart constraint to `>=3.6.0 <4.0.0`. Add `flutter`, `vcloud: ^0.3.0`, `livekit_client: 2.5.4`, and `permission_handler: ^11.3.1`; add `flutter_test` and `flutter_lints` as development dependencies. Do not add `meet_tool`, `easy_localization`, chat, polling, whiteboard, or a `path:` dependency.

- [ ] **Step 2: Write the failing composition test**

```dart
test('client exposes the supplied V.cloud rooms resource', () {
  final vcloud = VCloudClient(
    project: const VCloudProjectCredentials(
      apiKey: 'test-api-key',
      secretKey: 'test-secret-key',
    ),
  );
  final client = QriibMeetClient(vcloud);

  expect(identical(client.rooms.delegate, vcloud.rooms), isTrue);
});
```

- [ ] **Step 3: Run the test and verify it fails because `QriibMeetClient` does not exist**

Run: `flutter test test/qriib_meet_client_test.dart`

Expected: compilation failure naming the missing `QriibMeetClient` type.

- [ ] **Step 4: Implement the neutral composition root and rooms facade**

```dart
class QriibMeetClient {
  QriibMeetClient(VCloudClient vcloud)
      : rooms = QriibRooms(vcloud.rooms),
        meetings = QriibMeetings();

  final QriibRooms rooms;
  final QriibMeetings meetings;
}

class QriibRooms {
  const QriibRooms(this.delegate);

  final RoomsResource delegate;
}
```

Export only `QriibMeetClient`, `QriibRooms`, `QriibMeetings`, and the neutral exception type from `lib/qriib_meet.dart`. Re-export the V.cloud room request/response types needed by the facade: `V4RoomMetadata`, `V4UserInfo`, `V4InvitationRole`, `V4PastRoomsOrder`, `EndRoomResponse`, `JoinRoomResponse`, and `StartScheduledRoomResponse`.

- [ ] **Step 5: Run the composition test and static analysis**

Run: `flutter test test/qriib_meet_client_test.dart && flutter analyze`

Expected: both commands exit with code 0.

- [ ] **Step 6: Commit the package surface**

```bash
git add qriib_meet/pubspec.yaml qriib_meet/lib qriib_meet/test/qriib_meet_client_test.dart
git commit -m "feat: add qriib meet client surface"
```

### Task 2: Expose every room operation through a thin neutral facade

**Files:**
- Modify: `qriib_meet/lib/src/rooms/qriib_rooms.dart`
- Create: `qriib_meet/test/rooms/qriib_rooms_test.dart`

**Interfaces:**
- Consumes: `RoomsResource` supplied by Task 1.
- Produces: one-to-one room methods with the same request and response types as `RoomsResource`.

- [ ] **Step 1: Write failing delegation tests for representative mutating and query operations**

```dart
test('createQuickVideoRoom forwards its exact arguments', () async {
  await rooms.createQuickVideoRoom(
    projectId: 'project-1',
    clientRoomId: 'client-room-1',
    metadata: const V4RoomMetadata(roomTitle: 'Daily'),
  );

  expect(capturedPath, '/rooms/create_quick_video_room');
  expect(capturedBody['metadata']['room_title'], 'Daily');
});

test('getRoomStatus forwards the room identifier', () async {
  await rooms.getRoomStatus('room-1');
  expect(capturedQuery['room_id'], 'room-1');
});
```

Use a `Dio` adapter or V.cloud transport fixture that records the request; do not call the network.

- [ ] **Step 2: Run the room tests and verify they fail because facade methods do not exist**

Run: `flutter test test/rooms/qriib_rooms_test.dart`

Expected: compilation failure for `createQuickVideoRoom` and `getRoomStatus` on `QriibRooms`.

- [ ] **Step 3: Implement the complete forwarding surface**

Forward these exact `RoomsResource` methods to `delegate`: `createInvitationLink`, `createQuickAudioRoom`, `createQuickVideoRoom`, `createScheduledAudioRoom`, `createScheduledVideoRoom`, `endRoom`, `endRoomResponse`, `fetchPastRooms`, `getActiveRoomInfo`, `getActiveRoomsInfo`, `joinRoom`, `joinRoomResponse`, `getRoomStatus`, `startScheduledRoom`, and `startScheduledRoomResponse`. Preserve every parameter and return type exactly.

- [ ] **Step 4: Run all room tests**

Run: `flutter test test/rooms/qriib_rooms_test.dart`

Expected: all tests pass and requests match the existing V.cloud resource behavior.

- [ ] **Step 5: Commit the rooms facade**

```bash
git add qriib_meet/lib/src/rooms/qriib_rooms.dart qriib_meet/test/rooms/qriib_rooms_test.dart
git commit -m "feat: expose qriib room operations"
```

### Task 3: Parse and validate opaque meeting links without leaking credentials

**Files:**
- Create: `qriib_meet/lib/src/meetings/qriib_meet_exception.dart`
- Create: `qriib_meet/lib/src/engine/final_link_parser.dart`
- Create: `qriib_meet/test/engine/final_link_parser_test.dart`

**Interfaces:**
- Produces: internal `EngineJoinCredentials` and public `QriibMeetException`.
- `EngineJoinCredentials` contains only the internal connection token needed by the engine.

- [ ] **Step 1: Write failing parser tests**

```dart
test('returns connection credentials from a non-expired final link', () {
  final credentials = parser.parse(nonExpiredFinalLink);
  expect(credentials.isExpired, isFalse);
});

test('rejects an expired inner connection token without echoing it', () {
  expect(
    () => parser.parse(expiredFinalLink),
    throwsA(
      isA<QriibMeetException>().having(
        (error) => error.message,
        'message',
        isNot(contains('eyJ')),
      ),
    ),
  );
});
```

Generate JWT-looking test strings from JSON fixtures with non-secret dummy values. Test a missing query token, malformed outer payload, missing `livkit_token`, and missing or expired inner `exp` claim.

- [ ] **Step 2: Run parser tests and verify they fail because the parser is absent**

Run: `flutter test test/engine/final_link_parser_test.dart`

Expected: compilation failure for `FinalLinkParser`.

- [ ] **Step 3: Implement private parsing and neutral errors**

Implement `FinalLinkParser.parse(String finalLink)`. Extract `Uri.queryParameters['token']`, Base64URL-decode its JWT payload, read `livkit_token`, decode its payload, and reject absent, malformed, or expired values. Throw only `QriibMeetException.invalidMeetingLink()` or `QriibMeetException.expiredMeetingLink()` with fixed neutral messages. Do not validate JWT signatures client-side and do not log any parsed value.

- [ ] **Step 4: Run parser tests and analyzer**

Run: `flutter test test/engine/final_link_parser_test.dart && flutter analyze`

Expected: all parser cases pass and analysis has no issues.

- [ ] **Step 5: Commit safe meeting-link parsing**

```bash
git add qriib_meet/lib/src/meetings/qriib_meet_exception.dart qriib_meet/lib/src/engine/final_link_parser.dart qriib_meet/test/engine/final_link_parser_test.dart
git commit -m "feat: validate opaque meeting links"
```

### Task 4: Implement the internal media session adapter

**Files:**
- Create: `qriib_meet/lib/src/engine/meeting_engine.dart`
- Create: `qriib_meet/lib/src/engine/media_meeting_engine.dart`
- Create: `qriib_meet/test/meetings/qriib_meetings_test.dart`

**Interfaces:**
- Consumes: `EngineJoinCredentials` from Task 3.
- Produces: internal `MeetingEngine`, `MeetingEngineSession`, `MeetingParticipant`, and `MeetingSessionState`.

- [ ] **Step 1: Write a failing facade test with a fake internal engine**

```dart
testWidgets('join asks the engine to connect with validated credentials', (tester) async {
  final engine = FakeMeetingEngine();
  final meetings = QriibMeetings.forTesting(engine: engine);

  await meetings.join(context: context, finalLink: nonExpiredFinalLink);

  expect(engine.connectCount, 1);
});
```

`FakeMeetingEngine` must implement the internal contract and never initialize camera hardware or a real network session.

- [ ] **Step 2: Run the test and verify it fails because the engine contract and test constructor are absent**

Run: `flutter test test/meetings/qriib_meetings_test.dart`

Expected: compilation failure for `MeetingEngine` and `QriibMeetings.forTesting`.

- [ ] **Step 3: Define the internal contract and production adapter**

Define an internal contract equivalent to:

```dart
abstract interface class MeetingEngine {
  Future<MeetingEngineSession> connect(EngineJoinCredentials credentials);
}

abstract interface class MeetingEngineSession {
  ValueListenable<MeetingSessionState> get state;
  Future<void> setCameraEnabled(bool enabled);
  Future<void> setMicrophoneEnabled(bool enabled);
  Future<void> leave();
  Widget videoViewFor(MeetingParticipant participant);
}
```

Implement the production adapter under `media_meeting_engine.dart`. It uses a private signal endpoint constant, connects with the parsed internal token, enables the requested local tracks, listens for participant/connection events, and disposes tracks, listener, and room on `leave`. Keep every media-provider import inside `lib/src/engine/`.

- [ ] **Step 4: Run the fake-engine test**

Run: `flutter test test/meetings/qriib_meetings_test.dart`

Expected: the launcher requests one fake connection and does not access native hardware.

- [ ] **Step 5: Commit the internal engine adapter**

```bash
git add qriib_meet/lib/src/engine qriib_meet/lib/src/meetings qriib_meet/test/meetings/qriib_meetings_test.dart
git commit -m "feat: add internal meeting engine"
```

### Task 5: Build the minimal meeting route and public join facade

**Files:**
- Create: `qriib_meet/lib/src/engine/meeting_screen.dart`
- Create: `qriib_meet/lib/src/engine/meeting_participant_tile.dart`
- Modify: `qriib_meet/lib/src/meetings/qriib_meetings.dart`
- Create: `qriib_meet/test/engine/meeting_screen_test.dart`

**Interfaces:**
- Consumes: `MeetingEngineSession` and `MeetingSessionState` from Task 4.
- Produces: `Future<void> QriibMeetings.join({required BuildContext context, required String finalLink, String? userName, String? userImage, VoidCallback? onDisconnected})`.

- [ ] **Step 1: Write failing widget tests for the user-visible meeting flow**

```dart
testWidgets('meeting route renders local and remote participants', (tester) async {
  final session = FakeMeetingEngineSession.withParticipants(local: 1, remote: 2);
  await tester.pumpWidget(hostWithMeetingScreen(session));

  expect(find.byKey(const Key('qriib-local-participant')), findsOneWidget);
  expect(find.byKey(const Key('qriib-remote-participant')), findsNWidgets(2));
});

testWidgets('camera and microphone controls delegate to the session', (tester) async {
  final session = FakeMeetingEngineSession();
  await tester.pumpWidget(hostWithMeetingScreen(session));

  await tester.tap(find.byKey(const Key('qriib-toggle-camera')));
  await tester.tap(find.byKey(const Key('qriib-toggle-microphone')));

  expect(session.cameraCalls, <bool>[false]);
  expect(session.microphoneCalls, <bool>[false]);
});
```

- [ ] **Step 2: Run the widget tests and verify they fail because the screen is absent**

Run: `flutter test test/engine/meeting_screen_test.dart`

Expected: compilation failure for `MeetingScreen`.

- [ ] **Step 3: Implement the route, participant grid, controls, and cleanup**

Push a full-screen `MaterialPageRoute` only after the engine connection succeeds. Render local and remote `MeetingParticipant` values in a responsive grid. Provide only camera toggle, microphone toggle, and leave controls with the keys used by the tests. `dispose` and explicit leave must call `MeetingEngineSession.leave` once. On unplanned disconnect, close the route and call `onDisconnected` once.

- [ ] **Step 4: Run route and engine widget tests**

Run: `flutter test test/engine/meeting_screen_test.dart test/meetings/qriib_meetings_test.dart`

Expected: all tests pass; no test needs a real media endpoint or device permission.

- [ ] **Step 5: Commit the minimal meeting UI**

```bash
git add qriib_meet/lib/src/engine/meeting_screen.dart qriib_meet/lib/src/engine/meeting_participant_tile.dart qriib_meet/lib/src/meetings/qriib_meetings.dart qriib_meet/test/engine/meeting_screen_test.dart
git commit -m "feat: add minimal meeting screen"
```

### Task 6: Document host setup and verify the publishable public surface

**Files:**
- Modify: `qriib_meet/README.md`
- Modify: `qriib_meet/CHANGELOG.md`
- Modify: `qriib_meet/pubspec.yaml`
- Test: `qriib_meet/test/qriib_meet_client_test.dart`

**Interfaces:**
- Consumes: completed `QriibMeetClient` API.
- Produces: a consumer-facing installation and usage guide without provider-specific names.

- [ ] **Step 1: Add a failing public-import test**

```dart
import 'package:qriib_meet/qriib_meet.dart';

test('public library supports rooms then meeting launch', () {
  expect(QriibMeetClient, isNotNull);
  expect(QriibMeetException, isNotNull);
});
```

- [ ] **Step 2: Run the public-import test**

Run: `flutter test test/qriib_meet_client_test.dart`

Expected: it compiles using only `package:qriib_meet/qriib_meet.dart`.

- [ ] **Step 3: Write the README and changelog**

Document package installation from a hosted version, V.cloud client construction, a `rooms.createQuickVideoRoom` then `meetings.join` example, fresh-link requirement, and host permission snippets:

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
```

and iOS `NSCameraUsageDescription` and `NSMicrophoneUsageDescription` entries. Do not include actual links, credentials, JWTs, endpoint addresses, or media-provider names.

- [ ] **Step 4: Scan the public surface and run full verification**

Run:

```bash
flutter pub get
flutter test
flutter analyze
rg -n -i 'livekit|tool_token|livkit_token|chat_token|wss?://' lib/qriib_meet.dart README.md
```

Expected: package resolution, all tests, and analysis succeed. The final scan has no matches in the public library or README. Internal `lib/src/engine/` imports are intentionally excluded from this scan.

- [ ] **Step 5: Commit documentation and verification-ready package metadata**

```bash
git add qriib_meet/README.md qriib_meet/CHANGELOG.md qriib_meet/pubspec.yaml qriib_meet/test/qriib_meet_client_test.dart
git commit -m "docs: document qriib meet usage"
```
