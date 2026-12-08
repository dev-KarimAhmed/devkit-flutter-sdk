# Vendored QriibKit Media Engine Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship `qriib_meet` as one publishable Android/iOS Flutter package whose meeting media engine is vendored as QriibKit, with no `path:` dependency and no `livekit_client` dependency or import.

**Architecture:** Copy the existing QriibKit fork and its Android/iOS plugin source into `qriib_meet`, retaining Apache-2.0 attribution. Add an internal adapter that maps QriibKit room state to the existing `MeetingEngineSession` contract, so all current public Qriib APIs and meeting UI continue to work unchanged.

**Tech Stack:** Flutter/Dart 3.6+, Kotlin, Swift, `flutter_webrtc`, WebRTC-SDK 137.7151.04, Dio, crypto, Flutter test.

## Global Constraints

- `pubspec.yaml` must contain no `path:` or Git dependency, `vcloud`, or `livekit_client`.
- Android and iOS must both be registered Flutter-plugin platforms and use the same WebRTC-SDK compatibility line.
- Do not export QriibKit or WebRTC types from `lib/qriib_meet.dart`.
- Runtime code, logs, declarations, file names, and Qriib documentation use Qriib/QriibKit terminology only.
- Preserve Apache-2.0 `LICENSE`, the readable upstream attribution in `NOTICE`, and copyright/attribution headers in copied derivative source files; add a Qriib modification notice to altered files.
- Do not expose tokens in exceptions or logs.

---

## File structure

| Path | Responsibility |
| --- | --- |
| `lib/src/qriibkit/` | Vendored, internal Dart media implementation and QriibKit renderers. |
| `lib/src/engine/media_meeting_engine.dart` | Adapter from QriibKit objects to `MeetingEngineSession`. |
| `android/` | Qriib media plugin and Android WebRTC native configuration. |
| `ios/` | Qriib media plugin and iOS WebRTC native configuration. |
| `pubspec.yaml` | Hosted implementation dependencies and Android/iOS plugin registration. |
| `NOTICE` | Required upstream derivative-work attribution. |
| `test/engine/` | Engine adapter, naming, and public-boundary regression tests. |
| `example/` | Android/iOS buildable smoke host for the public meeting flow. |

### Task 1: Establish the self-contained plugin and legal attribution

**Files:**
- Create: `android/build.gradle`, `android/src/main/AndroidManifest.xml`, `android/src/main/kotlin/dev/qriib/meet/media/*.kt`
- Create: `ios/qriib_meet.podspec`, `ios/Classes/*.swift`
- Modify: `pubspec.yaml`, `LICENSE`, `NOTICE`, `.pubignore`
- Test: `test/engine/qriibkit_packaging_test.dart`

**Consumes:** The approved design and source under `/Users/karimahmed/StudioProjects/devkit-flutter-sdk/qriib_meet/`.

**Produces:** A Flutter package plugin registered for Android and iOS, with Qriib-owned runtime names and preserved legal attribution.

- [ ] **Step 1: Write a failing package-boundary test**

```dart
test('published manifest contains no forbidden hosted dependency', () {
  final pubspec = File('pubspec.yaml').readAsStringSync();
  expect(pubspec, isNot(contains('livekit_client:')));
  expect(pubspec, isNot(contains('path:')));
  expect(pubspec, contains('flutter_webrtc:'));
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/engine/qriibkit_packaging_test.dart`

Expected: FAIL because `pubspec.yaml` still contains `livekit_client` and does not register the vendored plugin.

- [ ] **Step 3: Copy native plugin sources and rename runtime identifiers**

Copy the Android and iOS plugin directories from the approved QriibKit workspace. Rename `LKAudioTrack`, `LKLocalAudioTrack`, and `LKRemoteAudioTrack` files/classes to `QriibAudioTrack`, `QriibLocalAudioTrack`, and `QriibRemoteAudioTrack`. Replace runtime log prefixes with `[QriibKit]`. Retain original copyright headers and append `Modified by Qriib.` on files changed during the migration.

Configure Android namespace `dev.qriib.meet.media`, min SDK 21, Java/Kotlin target 1.8, and WebRTC-SDK `137.7151.04`. Configure iOS minimum version 13.0, static framework, `WebRTC-SDK` `137.7151.04`, and `flutter_webrtc`.

- [ ] **Step 4: Register hosted dependencies and plugin platforms**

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

Remove `livekit_client`; add only the hosted Dart dependencies that are imported by the copied QriibKit code. Keep `NOTICE` readable and preserve the Apache-2.0 license in the package archive.

- [ ] **Step 5: Run focused verification**

Run: `flutter pub get && flutter test test/engine/qriibkit_packaging_test.dart`

Expected: PASS; package resolves with no path or forbidden media client dependency.

- [ ] **Step 6: Commit**

```bash
git add pubspec.yaml LICENSE NOTICE .pubignore android ios test/engine/qriibkit_packaging_test.dart
git commit -m "feat: add embedded qriibkit native media plugin"
```

### Task 2: Vendor and rebrand the QriibKit Dart engine

**Files:**
- Create: `lib/src/qriibkit/**` copied from the approved QriibKit source tree
- Modify: copied QriibKit Dart source, generated-import references, `NOTICE`
- Test: `test/engine/qriibkit_naming_test.dart`

**Consumes:** The `flutter_webrtc` and supporting hosted dependencies from Task 1.

**Produces:** An internal QriibKit engine that compiles without `livekit_client`, and has no upstream branding outside permitted attribution locations.

- [ ] **Step 1: Write the failing source-policy test**

```dart
test('runtime Dart source contains no forbidden client import or branding', () {
  final source = Directory('lib/src/qriibkit')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .map((file) => file.readAsStringSync())
      .join('\n');
  expect(source, isNot(contains('package:livekit_client')));
  expect(source, isNot(contains('[LiveKit]')));
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/engine/qriibkit_naming_test.dart`

Expected: FAIL because the vendored engine directory is not present.

- [ ] **Step 3: Copy and systematically rename the Dart engine**

Copy every required file in the QriibKit tree, including room, engine, participants, publications, tracks, protocol models, token sources, support utilities, and the video renderer. Rename its entry point to `qriibkit_client.dart`; rename internal file/classes/enum/log names that refer to the upstream product to QriibKit equivalents. Update relative imports, exports, generated-part references, and protocol references together.

Do not change wire-format message fields, proto serialized names, endpoint semantics, or binary dependency coordinates merely to rebrand them. These are transport compatibility details, not public API.

- [ ] **Step 4: Restrict visibility to internal code**

Do not add `lib/qriibkit.dart` or an export from `lib/qriib_meet.dart`. Only the engine adapter may import `src/qriibkit/qriibkit_client.dart`.

- [ ] **Step 5: Run Dart verification**

Run: `flutter analyze && flutter test test/engine/qriibkit_naming_test.dart`

Expected: analyzer clean and policy test PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/src/qriibkit NOTICE test/engine/qriibkit_naming_test.dart
git commit -m "feat: vendor qriibkit dart media engine"
```

### Task 3: Replace the current media adapter with QriibKit

**Files:**
- Modify: `lib/src/engine/media_meeting_engine.dart`, `lib/src/engine/meeting_engine.dart`, `lib/src/meetings/qriib_meet_exception.dart`
- Test: `test/engine/meeting_screen_test.dart`, `test/engine/qriibkit_media_meeting_engine_test.dart`

**Consumes:** The internal QriibKit room, participant, video track, and `VideoTrackRenderer` types from Task 2.

**Produces:** `MediaMeetingEngine.connect(EngineJoinCredentials)` with the existing `MeetingEngineSession` contract backed by QriibKit.

- [ ] **Step 1: Add failing adapter tests**

```dart
test('connect forwards the signal URL and connection token to QriibKit', () async {
  final fake = FakeQriibKitRoom();
  final engine = MediaMeetingEngine(roomFactory: () => fake);
  await engine.connect(const EngineJoinCredentials(connectionToken: 'redacted'));
  expect(fake.connectedUrl, 'https://meet.qriib.live/');
  expect(fake.cameraEnabled, isTrue);
  expect(fake.microphoneEnabled, isTrue);
});

test('adapter maps local and remote QriibKit participants', () { /* assert id, label, isLocal */ });
test('adapter error is Qriib named and never contains the token', () { /* assert message */ });
```

- [ ] **Step 2: Run adapter tests to verify they fail**

Run: `flutter test test/engine/qriibkit_media_meeting_engine_test.dart`

Expected: FAIL because `MediaMeetingEngine` still imports `livekit_client`.

- [ ] **Step 3: Implement the QriibKit adapter**

Replace the external room creation with an internal `QriibKitRoom` factory. Connect to the existing signal URL, enable local camera and microphone, map QriibKit listeners into `MeetingSessionState`, and render a participant video with the internal QriibKit renderer. Keep `leave()` idempotent and dispose room/listeners/render resources exactly once.

Catch engine/platform exceptions at this boundary and throw `QriibMeetException` with a Qriib message that omits the connection token.

- [ ] **Step 4: Run engine and UI regression tests**

Run: `flutter test test/engine/qriibkit_media_meeting_engine_test.dart test/engine/meeting_screen_test.dart test/meetings/qriib_meeting_session_test.dart`

Expected: PASS; camera, microphone, participant mapping, renderer choice, leave, and configured UI builders remain covered.

- [ ] **Step 5: Commit**

```bash
git add lib/src/engine lib/src/meetings/qriib_meet_exception.dart test/engine test/meetings/qriib_meeting_session_test.dart
git commit -m "refactor: run meetings through qriibkit"
```

### Task 4: Publish-boundary, Android, and iOS verification

**Files:**
- Create: `example/lib/main.dart`, `example/android/`, `example/ios/` generated Flutter host files
- Modify: `README.md`, `CHANGELOG.md`, `.pubignore`
- Test: `test/qriib_meet_client_test.dart`, `test/engine/qriibkit_packaging_test.dart`

**Consumes:** The package/plugin and adapter from Tasks 1-3.

**Produces:** A publishable package archive and buildable Android/iOS smoke host that uses only `package:qriib_meet/qriib_meet.dart`.

- [ ] **Step 1: Add public-boundary regression test**

```dart
test('public barrel does not export engine or WebRTC implementation types', () {
  final barrel = File('lib/qriib_meet.dart').readAsStringSync();
  expect(barrel, isNot(contains('qriibkit')));
  expect(barrel, isNot(contains('flutter_webrtc')));
  expect(barrel, isNot(contains('livekit')));
});
```

- [ ] **Step 2: Run test to verify public boundary**

Run: `flutter test test/qriib_meet_client_test.dart test/engine/qriibkit_packaging_test.dart`

Expected: PASS after the internal engine is completely hidden.

- [ ] **Step 3: Add a minimal public-API smoke example**

```dart
final client = QriibMeetClient.withProjectCredentials(
  apiKey: const String.fromEnvironment('QRIIB_API_KEY'),
  secretKey: const String.fromEnvironment('QRIIB_SECRET_KEY'),
);

await client.meetings.join(context: context, finalLink: finalLink);
```

The example must not import a vendor engine, WebRTC, `vcloud`, or a path package. Document Android camera/microphone permissions and iOS `NSCameraUsageDescription`/`NSMicrophoneUsageDescription` in README.

- [ ] **Step 4: Run all package and platform gates**

Run: `flutter analyze && flutter test && dart pub publish --dry-run`

Expected: all analysis/tests pass and publishing reports zero warnings.

Run: `cd example && flutter build apk --debug`

Expected: Android build succeeds.

Run: `cd example && flutter build ios --no-codesign`

Expected: iOS build succeeds on macOS with CocoaPods available.

- [ ] **Step 5: Run physical smoke test and record results**

On both Android and iOS, join a room using a short-lived final link; verify local camera, local microphone, at least one participant tile, remote participant update, and leave return. Do not commit or log final links/tokens.

- [ ] **Step 6: Commit**

```bash
git add example README.md CHANGELOG.md .pubignore test
git commit -m "docs: verify embedded qriibkit package delivery"
```

## Final acceptance scan

Run the following from the repository root. The only acceptable output from the second command is legal notices/headers and unavoidable native dependency coordinates; there must be no output from the first command.

```bash
rg -n "^\s*(path|livekit_client|vcloud):|package:livekit_client" pubspec.yaml lib test example
rg -n -i "livekit" --glob '!LICENSE' --glob '!NOTICE' .
```

Then run `git status --short` and ensure the final commit sequence is clean.
