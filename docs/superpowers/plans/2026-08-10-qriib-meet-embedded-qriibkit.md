# Qriib Meet Embedded QriibKit Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the local `meet_tool` dependency with a pub.dev-ready, single-package Qriib meeting experience built on an embedded QriibKit media engine.

**Architecture:** `qriib_meet` owns the Flutter plugin and vendors the QriibKit Dart and native source as private implementation. A public Qriib facade parses the final link, starts a private media session, and pushes a Qriib-branded meeting view. The facade exposes only Qriib types and maps all engine failures to Qriib meeting exceptions.

**Tech Stack:** Flutter, Dart 3.6+, Dio, HMAC-SHA256 request signing, embedded QriibKit source, `flutter_webrtc`, Android Kotlin plugin, iOS CocoaPods plugin.

## Global Constraints

- `qriib_meet` is the only package a consumer imports: `package:qriib_meet/qriib_meet.dart`.
- `qriib_meet/pubspec.yaml` must have no `path:` or Git dependency when published.
- `meet_tool` and its imports must be absent from all production `qriib_meet` code.
- QriibKit/upstream media types must never appear in `lib/qriib_meet.dart` exports or public Qriib API signatures.
- Initial meeting functionality is limited to join, camera, microphone, participant display, leave, and authorized end-for-all.
- Preserve Apache-2.0 notices for vendored QriibKit source.
- This package is Flutter-only; it does not support pure Dart or backend consumers.

---

## File structure

- `qriib_meet/lib/src/qriibkit/`: vendored Dart media implementation; private to the package.
- `qriib_meet/android/`: Android Kotlin plugin implementation registered by `qriib_meet`.
- `qriib_meet/ios/`: iOS plugin implementation registered by `qriib_meet`.
- `qriib_meet/lib/src/meetings/`: public-Qriib meeting facade, state models, session adapter, and widgets.
- `qriib_meet/test/meetings/`: parser, facade, session-adapter, and widget tests.
- `qriib_meet/example/`: minimal customer application that depends on `qriib_meet` only.

### Task 1: Make `qriib_meet` publishable and establish the embedded engine boundary

**Files:**
- Modify: `qriib_meet/pubspec.yaml`
- Modify: `qriib_meet/lib/qriib_meet.dart`
- Modify: `qriib_meet/test/public_api_boundary_test.dart`
- Create: `qriib_meet/LICENSE`
- Create: `qriib_meet/NOTICE`
- Create: `qriib_meet/CHANGELOG.md`
- Create: `qriib_meet/example/pubspec.yaml`
- Create: `qriib_meet/example/lib/main.dart`

**Consumes:** Existing Qriib REST resources and public facade exports.

**Produces:** A package manifest that contains only hosted dependencies and a test enforcing that production Dart code has no tool import or public engine export.

- [ ] **Step 1: Write a failing public-boundary test**

```dart
test('public library exposes Qriib APIs only', () {
  final api = File('lib/qriib_meet.dart').readAsStringSync().toLowerCase();
  expect(api, isNot(contains('meet_tool')));
  expect(api, isNot(contains('qriibkit')));
  expect(api, isNot(contains('livekit')));
});

test('production Dart has no meeting-tool import', () {
  final files = Directory('lib').listSync(recursive: true).whereType<File>();
  for (final file in files.where((file) => file.path.endsWith('.dart'))) {
    expect(file.readAsStringSync(), isNot(contains('package:meet_tool')));
  }
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd qriib_meet && flutter test test/public_api_boundary_test.dart`  
Expected: FAIL because `QriibMeetings` imports `package:meet_tool`.

- [ ] **Step 3: Update publication metadata and dependencies**

Set real description, homepage/repository/issue-tracker URLs, a non-`none`
publication target, and an initial release version in `pubspec.yaml`. Remove:

```yaml
meet_tool:
  path: ../vconnct-meeting-tool
```

Keep Flutter/Dio/crypto/logger dependencies. Add only hosted dependencies
required by the embedded engine, including exact compatible
`flutter_webrtc: 1.2.1`; do not add `qriibkit` as a dependency. Declare
the Android/iOS plugin owned by `qriib_meet`:

```yaml
flutter:
  plugin:
    platforms:
      android:
        package: dev.qriib.meet.media
        pluginClass: QriibMeetMediaPlugin
      ios:
        pluginClass: QriibMeetMediaPlugin
```

Create `LICENSE` and `NOTICE` with Apache-2.0 attribution for vendored
source. Add a changelog entry. Create a minimal example whose only package
dependency is `qriib_meet` by hosted version; use a local path override only
during repository development.

- [ ] **Step 4: Run dependency resolution and the boundary test**

Run: `cd qriib_meet && flutter pub get && flutter test test/public_api_boundary_test.dart`  
Expected: PASS; no solver reference to `meet_tool` or a path dependency.

- [ ] **Step 5: Commit**

```bash
git add qriib_meet/pubspec.yaml qriib_meet/lib/qriib_meet.dart \
  qriib_meet/test/public_api_boundary_test.dart qriib_meet/LICENSE \
  qriib_meet/NOTICE qriib_meet/CHANGELOG.md qriib_meet/example
git commit -m "chore: prepare qriib meet for embedded media engine"
```

### Task 2: Vendor QriibKit and make `qriib_meet` own Android/iOS media integration

**Files:**
- Create: `qriib_meet/lib/src/qriibkit/**` from `qriibkit/lib/src/**`
- Create: `qriib_meet/lib/src/qriibkit/qriibkit_client.dart`
- Create: `qriib_meet/android/build.gradle`
- Create: `qriib_meet/android/src/main/AndroidManifest.xml`
- Create: `qriib_meet/android/src/main/kotlin/dev/qriib/meet/media/**`
- Create: `qriib_meet/ios/Classes/**`
- Create: `qriib_meet/ios/qriib_meet.podspec`
- Create: `qriib_meet/test/engine/embedded_qriibkit_boundary_test.dart`

**Consumes:** The upstream-compatible workspace source in `qriibkit/` and the plugin declaration from Task 1.

**Produces:** A private engine library that compiles under package name
`qriib_meet` and native plugins registered under the Qriib package identity.

- [ ] **Step 1: Write failing identity and native-channel tests**

```dart
test('embedded engine is private to qriib_meet', () {
  expect(File('lib/src/qriibkit/qriibkit_client.dart').existsSync(), isTrue);
  expect(File('lib/qriib_meet.dart').readAsStringSync(),
      isNot(contains('src/qriibkit')));
});

test('Android and iOS media plugins use the Qriib channel identity', () {
  expect(File('android/src/main/kotlin/dev/qriib/meet/media/QriibMeetMediaPlugin.kt')
      .existsSync(), isTrue);
  expect(File('ios/qriib_meet.podspec').existsSync(), isTrue);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd qriib_meet && flutter test test/engine/embedded_qriibkit_boundary_test.dart`  
Expected: FAIL because the private source and native plugin files do not exist.

- [ ] **Step 3: Copy and adapt the Dart engine source**

Copy `qriibkit/lib/src/**` into `qriib_meet/lib/src/qriibkit/`. Replace
the upstream entry libraries with a private barrel named
`qriibkit_client.dart`, using relative exports:

```dart
library;

export 'core/room.dart';
export 'events.dart';
export 'options.dart';
export 'participant/local.dart';
export 'participant/participant.dart';
export 'participant/remote.dart' hide ParticipantCreationResult;
export 'track/local/video.dart';
export 'track/remote/video.dart';
export 'widgets/video_track_renderer.dart';
```

Move the initialization helper into this private barrel and rename it to
`QriibKitClient`. Update imports that refer to the old package entrypoint so
they resolve below `lib/src/qriibkit/`. Preserve all source copyright headers.

- [ ] **Step 4: Copy and rebrand platform registrations without changing media protocol behavior**

Copy Android Kotlin source into `dev.qriib.meet.media`. Rename
`LiveKitPlugin` to `QriibMeetMediaPlugin` and register
`qriib_meet/media`. Update the private Dart native bridge and event-channel
strings to the exact same Qriib prefix so Dart and Kotlin agree.

Copy iOS `Classes` and create `qriib_meet.podspec` with pod name
`qriib_meet`, iOS 13.0 minimum, and the exact WebRTC SDK and
`flutter_webrtc` versions compatible with `flutter_webrtc: 1.2.1`. Rename
only Flutter plugin-registration symbols; retain WebRTC protocol behavior.

- [ ] **Step 5: Run engine compilation checks**

Run: `cd qriib_meet && dart format lib/src/qriibkit && flutter analyze`  
Expected: PASS with no unresolved `package:qriibkit` import.

- [ ] **Step 6: Run the boundary test and commit**

Run: `cd qriib_meet && flutter test test/engine/embedded_qriibkit_boundary_test.dart`  
Expected: PASS.

```bash
git add qriib_meet/lib/src/qriibkit qriib_meet/android qriib_meet/ios \
  qriib_meet/test/engine/embedded_qriibkit_boundary_test.dart
git commit -m "feat: embed qriibkit media engine in qriib meet"
```

### Task 3: Build the Qriib-only meeting session adapter

**Files:**
- Create: `qriib_meet/lib/src/meetings/qriib_meeting_models.dart`
- Create: `qriib_meet/lib/src/meetings/qriib_meeting_session.dart`
- Modify: `qriib_meet/lib/src/meetings/qriib_meet_exception.dart`
- Modify: `qriib_meet/lib/src/engine/final_link_parser.dart`
- Create: `qriib_meet/test/meetings/qriib_meeting_session_test.dart`
- Modify: `qriib_meet/test/engine/final_link_parser_test.dart`

**Consumes:** Final-link credentials and the private engine barrel from Task 2.

**Produces:** Public Qriib state models and a testable session that owns the
native room but exposes no engine type.

- [ ] **Step 1: Write failing session tests against a fake engine port**

```dart
test('connect forwards decoded media token and publishes initial media', () async {
  final engine = FakeMeetingEngine();
  final session = QriibMeetingSession(engine: engine);
  await session.connect(mediaToken: 'media-token', displayName: 'Ada');

  expect(engine.connectedToken, 'media-token');
  expect(engine.cameraEnabled, isTrue);
  expect(engine.microphoneEnabled, isTrue);
});

test('engine failure becomes a neutral Qriib session exception', () async {
  final session = QriibMeetingSession(engine: ThrowingMeetingEngine());
  expect(() => session.connect(mediaToken: 'token'),
      throwsA(isA<QriibSessionException>()));
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd qriib_meet && flutter test test/meetings/qriib_meeting_session_test.dart`  
Expected: FAIL because `QriibMeetingSession` and its engine port do not exist.

- [ ] **Step 3: Define Qriib-only state and private engine port**

Create immutable public models:

```dart
class QriibMeetingParticipant {
  const QriibMeetingParticipant({
    required this.id,
    required this.name,
    this.videoTrack,
  });
  final String id;
  final String name;
  final QriibVideoTrackHandle? videoTrack;
}

class QriibMeetingState {
  const QriibMeetingState({
    required this.connection,
    required this.isMicrophoneEnabled,
    required this.isCameraEnabled,
    required this.participants,
  });
  final QriibMeetingConnection connection;
  final bool isMicrophoneEnabled;
  final bool isCameraEnabled;
  final List<QriibMeetingParticipant> participants;
}
```

`QriibVideoTrackHandle` is an opaque Qriib wrapper rendered only by an
internal Qriib widget. Define private `QriibMeetingEnginePort` with
`connect`, media setters, `disconnect`, and
`Stream<QriibMeetingState> states`. Its concrete adapter creates embedded
`Room`, calls `Room.connect(url, token, roomOptions: RoomOptions(...))`,
maps events to Qriib participants, and maps engine failures to
`QriibSessionException` or `QriibNetworkException`.

Update `FinalLinkParser` to use the internal property name `mediaToken`
while continuing to read the existing server key `livkit_token`. Missing
final-link token throws `invalidMeetingLink`; undecodable payload returns an
empty media token; the session rejects an empty media token with an actionable
exception.

- [ ] **Step 4: Implement leave and end-for-all ownership**

Give `QriibMeetingSession`:

```dart
Future<void> leave();
Future<void> endForAll({required String roomId});
```

`leave` disconnects and closes streams. `endForAll` calls
`POST /rooms/end_room` using the existing client transport, then disconnects
only after a successful result. `QriibMeetings.join` accepts optional
`roomId`; when absent, no end-for-all control is shown. This avoids guessing
an undocumented room id from the JWT.

- [ ] **Step 5: Run tests and commit**

Run: `cd qriib_meet && flutter test test/engine/final_link_parser_test.dart test/meetings/qriib_meeting_session_test.dart`  
Expected: PASS.

```bash
git add qriib_meet/lib/src/engine/final_link_parser.dart \
  qriib_meet/lib/src/meetings qriib_meet/test/engine/final_link_parser_test.dart \
  qriib_meet/test/meetings/qriib_meeting_session_test.dart
git commit -m "feat: add neutral qriib meeting session"
```

### Task 4: Implement the embedded Qriib meeting screen

**Files:**
- Create: `qriib_meet/lib/src/meetings/qriib_meeting_view.dart`
- Create: `qriib_meet/lib/src/meetings/widgets/qriib_participant_tile.dart`
- Create: `qriib_meet/lib/src/meetings/widgets/qriib_meeting_controls.dart`
- Create: `qriib_meet/lib/src/meetings/widgets/qriib_leave_dialog.dart`
- Create: `qriib_meet/test/meetings/qriib_meeting_view_test.dart`

**Consumes:** `QriibMeetingSession`, `QriibMeetingState`, and
`QriibVideoTrackHandle` from Task 3.

**Produces:** `QriibMeetingView`, a public Qriib widget for the initial
meeting scope.

- [ ] **Step 1: Write failing widget tests**

```dart
testWidgets('renders participants and media controls', (tester) async {
  final session = FakeMeetingSession.withParticipants(['Ada', 'Grace']);
  await tester.pumpWidget(MaterialApp(home: QriibMeetingView(session: session)));

  expect(find.text('Ada'), findsOneWidget);
  expect(find.text('Grace'), findsOneWidget);
  expect(find.byTooltip('Turn camera off'), findsOneWidget);
  expect(find.byTooltip('Mute microphone'), findsOneWidget);
});

testWidgets('shows end-for-all only when a room id is supplied', (tester) async {
  await tester.pumpWidget(MaterialApp(
    home: QriibMeetingView(session: FakeMeetingSession(), roomId: null),
  ));
  expect(find.text('End for everyone'), findsNothing);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd qriib_meet && flutter test test/meetings/qriib_meeting_view_test.dart`  
Expected: FAIL because `QriibMeetingView` does not exist.

- [ ] **Step 3: Build the meeting view and controls**

Implement a stateful `QriibMeetingView` that receives a Qriib session,
optional `roomId`, and `VoidCallback? onClosed`. Render an adaptive grid
of `QriibParticipantTile`; render opaque Qriib video handles internally and
fall back to initials where video is unavailable.

Use a bottom safe-area control bar with semantic labels exactly matching the
tests: `Turn camera off`/`Turn camera on`,
`Mute microphone`/`Unmute microphone`, `Participants`, and
`Leave meeting`. The participant button opens a bottom sheet. Leave opens a
confirmation dialog. With `roomId`, the dialog also offers
`End for everyone`.

Use `PopScope(canPop: false)` and route system back through the leave
confirmation. Dispose subscriptions and call `session.leave()` if the route
has not already closed. Do not create a nested `MaterialApp`.

- [ ] **Step 4: Run widget tests**

Run: `cd qriib_meet && flutter test test/meetings/qriib_meeting_view_test.dart`  
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add qriib_meet/lib/src/meetings/qriib_meeting_view.dart \
  qriib_meet/lib/src/meetings/widgets \
  qriib_meet/test/meetings/qriib_meeting_view_test.dart
git commit -m "feat: add embedded qriib meeting view"
```

### Task 5: Replace the tool-backed facade and update consumers

**Files:**
- Modify: `qriib_meet/lib/src/meetings/qriib_meetings.dart`
- Modify: `qriib_meet/lib/src/qriib_meet_client.dart`
- Modify: `qriib_meet/lib/qriib_meet.dart`
- Modify: `qriib_meet/test/meetings/qriib_meetings_test.dart`
- Modify: `qriib_meet/test/qriib_meet_client_test.dart`
- Modify: `v4_simple_testapp/lib/features/rooms/create_quick_audio_room_page.dart`
- Modify: `v4_simple_testapp/lib/features/rooms/create_quick_video_room_page.dart`
- Modify: `v4_simple_testapp/lib/features/rooms/join_room_page.dart`
- Modify: `v4_simple_testapp/lib/features/rooms/start_scheduled_room_page.dart`

**Consumes:** The session/view from Tasks 3–4 and Qriib API transport.

**Produces:** The supported `client.meetings.join` entry point with no tool
import and end-for-all enabled where an API response provides a room id.

- [ ] **Step 1: Rewrite facade signature test**

```dart
test('join exposes only Qriib parameters', () {
  _acceptQriibJoin(QriibMeetings().join);
});

void _acceptQriibJoin(
  Future<void> Function({
    required BuildContext context,
    required String finalLink,
    String? roomId,
    String? userName,
    String? userImage,
    VoidCallback? onDisconnected,
  }) join,
) {}
```

- [ ] **Step 2: Run facade test to verify it fails**

Run: `cd qriib_meet && flutter test test/meetings/qriib_meetings_test.dart`  
Expected: FAIL because the tool-backed facade does not match.

- [ ] **Step 3: Wire facade to session and Navigator**

Make `QriibMeetings` accept private `QriibApiTransport` and a test-only
session factory. Construct it in `QriibMeetClient._` with its client
transport. Implement:

```dart
Future<void> join({
  required BuildContext context,
  required String finalLink,
  String? roomId,
  String? userName,
  String? userImage,
  VoidCallback? onDisconnected,
});
```

Parse `finalLink`, create/connect a Qriib session before pushing, then push
`QriibMeetingView`. Its `onClosed` pops and calls `onDisconnected`
exactly once. On connection failure, do not push a route. Export only Qriib
facade/model/view files.

Update every room-flow page to read the API response safely:

```dart
final finalLink = response['final_link'] as String?;
final roomId = response['room_id'] as String?;
await widget.client.meetings.join(
  context: context,
  finalLink: finalLink,
  roomId: roomId,
);
```

Retain existing clear handling for missing `final_link`; do not navigate when
it is absent.

- [ ] **Step 4: Run facade, client, and test-app checks**

Run: `cd qriib_meet && flutter test test/meetings/qriib_meetings_test.dart test/qriib_meet_client_test.dart && flutter analyze`  
Expected: PASS.

Run: `cd v4_simple_testapp && flutter analyze`  
Expected: PASS with only `package:qriib_meet/qriib_meet.dart` imported.

- [ ] **Step 5: Commit**

```bash
git add qriib_meet/lib qriib_meet/test v4_simple_testapp/lib/features/rooms
git commit -m "feat: replace meeting tool with embedded qriib meetings"
```

### Task 6: Document and validate the publishable package

**Files:**
- Modify: `qriib_meet/README.md`
- Modify: `qriib_meet/CHANGELOG.md`
- Create: `qriib_meet/example/README.md`
- Modify: `qriib_meet/test/public_api_boundary_test.dart`

**Consumes:** The public facade and consumer example from Task 5.

**Produces:** Developer-ready documentation and evidence that the final package
is publishable and builds as a Flutter plugin.

- [ ] **Step 1: Write final public-API and publication tests**

```dart
test('public API has no tool or engine type names', () {
  final api = File('lib/qriib_meet.dart').readAsStringSync().toLowerCase();
  expect(api, isNot(contains('meet_tool')));
  expect(api, isNot(contains('qriibkit')));
  expect(api, isNot(contains('livekit')));
});

test('published manifest has no local source dependency', () {
  final pubspec = File('pubspec.yaml').readAsStringSync();
  expect(pubspec, isNot(contains('path: ../')));
  expect(pubspec, isNot(contains('git:')));
});
```

- [ ] **Step 2: Run the publication test**

Run: `cd qriib_meet && flutter test test/public_api_boundary_test.dart`  
Expected: PASS.

- [ ] **Step 3: Write consumer documentation**

Document Flutter-only support and platform prerequisites: Android
camera/microphone permissions, iOS `NSCameraUsageDescription` and
`NSMicrophoneUsageDescription`, and iOS 13.0 minimum. Include a complete
example importing only:

```dart
import 'package:qriib_meet/qriib_meet.dart';
```

Show client construction, join from `final_link` and `room_id`, and
catching `QriibMeetException`. State that `roomId` enables end-for-all.

- [ ] **Step 4: Run package and platform gates**

Run:

```bash
cd qriib_meet
dart format --set-exit-if-changed lib test example/lib
flutter analyze
flutter test
flutter pub publish --dry-run
cd example && flutter pub get && flutter build apk --debug
cd ../example && flutter build ios --debug --no-codesign
```

Expected: every command passes; dry-run reports no path dependency or
package-layout error.

- [ ] **Step 5: Perform device functional verification**

On an Android and iOS device, join a test room through the example and verify:
camera, microphone, remote participant display, leave, and end-for-all when
the response includes `room_id`. Record device/OS and result in the release
notes.

- [ ] **Step 6: Commit**

```bash
git add qriib_meet/README.md qriib_meet/CHANGELOG.md qriib_meet/example \
  qriib_meet/test/public_api_boundary_test.dart
git commit -m "docs: prepare qriib meet for pub dev release"
```

## Plan self-review

- **Spec coverage:** Tasks 1–2 remove local dependencies, embed the engine,
  own native plugins, and preserve attribution. Tasks 3–5 implement the Qriib
  facade and all agreed meeting actions. Task 6 covers docs, pub.dev dry-run,
  Android/iOS builds, and device validation.
- **No-placeholder scan:** No incomplete marker remains. The one API fact not
  guaranteed by a final link is explicit: `roomId` is optional rather than inferred from
  an undocumented JWT claim.
- **Type consistency:** `QriibMeetings.join`, `QriibMeetingSession`,
  `QriibMeetingView`, `QriibMeetingState`, and `roomId` use consistent
  names across all tasks.
