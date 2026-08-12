# QriibKit Rebrand Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the local `livekit_client` checkout consumed by the meeting tool with a workspace-owned Dart package named `qriibkit`.

**Architecture:** Copy the upstream Flutter client SDK into `qriibkit/` and rename its Dart package boundary. Keep platform plugin identifiers unchanged to preserve Android/iOS/WebRTC registrations. The tool resolves the fork from the workspace and imports only `qriibkit`.

**Tech Stack:** Flutter, Dart, CocoaPods, Android Gradle, `flutter pub`, `flutter analyze`, Flutter tests.

## Global Constraints

- Preserve upstream LICENSE and attribution; this is a fork, not proprietary protocol code.
- Rename the Dart dependency and all Dart `package:livekit_client` imports to `qriibkit`.
- Do not rename native plugin classes, Android/iOS namespaces, MethodChannel names, WebRTC binaries, or protocol-specific classes.
- Keep meeting behaviour unchanged and do not make `qriib_meet` depend directly on `qriibkit`.

---

### Task 1: Create the workspace-owned QriibKit fork

**Files:**
- Create: `qriibkit/` copied from `/Users/karimahmed/Downloads/client-sdk-flutter-2.5.4`
- Modify: `qriibkit/pubspec.yaml`, Dart files under `qriibkit/lib/`, `qriibkit/test/`, and `qriibkit/example/lib/` with package imports
- Test: `qriibkit/test/qriibkit_package_identity_test.dart`

**Interfaces:**
- Consumes: the verified upstream checkout.
- Produces: package `qriibkit` version `2.5.4`, with public entrypoint `package:qriibkit/livekit_client.dart`.

- [ ] **Step 1: Copy the source, excluding generated output**

Run: `rsync -a --exclude '.dart_tool' --exclude 'build' /Users/karimahmed/Downloads/client-sdk-flutter-2.5.4/ qriibkit/`

- [ ] **Step 2: Write the failing package-identity test**

Create `qriibkit/test/qriibkit_package_identity_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:qriibkit/livekit_client.dart';

void main() {
  test('QriibKit public library is importable', () {
    expect(Room, isNotNull);
  });
}
```

- [ ] **Step 3: Verify failure before the rename**

Run: `flutter test test/qriibkit_package_identity_test.dart`  
Expected: failure because `qriibkit` is not declared.

- [ ] **Step 4: Implement the package rename**

Set `name: qriibkit` in `qriibkit/pubspec.yaml`. Replace every Dart import beginning with `package:livekit_client/` by `package:qriibkit/`. Add `lib/qriibkit.dart` as the consumer-facing export. Rename the iOS/macOS podspec filenames and `s.name` values to `qriibkit`, because Flutter resolves plugin podspecs by Dart package name. Keep Flutter plugin classes, native channels, and other platform identifiers unchanged.

- [ ] **Step 5: Resolve and pass the identity test**

Run: `flutter pub get && flutter test test/qriibkit_package_identity_test.dart`  
Expected: PASS.

- [ ] **Step 6: Commit the fork**

Run: `git add qriibkit && git commit -m "feat: add QriibKit Flutter client fork"`

### Task 2: Point the meeting tool at QriibKit

**Files:**
- Modify: `vconnct-meeting-tool/pubspec.yaml`, its Dart source/tests containing `package:livekit_client`, and `pubspec.lock`
- Test: `vconnct-meeting-tool/test/qriibkit_dependency_test.dart`

**Interfaces:**
- Consumes: `qriibkit` via relative path `../qriibkit`.
- Produces: `meet_tool` compiling against `package:qriibkit/livekit_client.dart`.

- [ ] **Step 1: Write the failing source-boundary test**

Create `vconnct-meeting-tool/test/qriibkit_dependency_test.dart`:

```dart
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('meeting tool has no LiveKit Dart package import', () {
    final dartFiles = Directory.current
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    expect(
      dartFiles.any((file) =>
          file.readAsStringSync().contains('package:livekit_client')),
      isFalse,
    );
  });
}
```

- [ ] **Step 2: Verify the boundary test fails**

Run: `flutter test test/qriibkit_dependency_test.dart`  
Expected: failure because the tool still imports `package:livekit_client`.

- [ ] **Step 3: Implement the tool migration**

Replace the tool dependency with `qriibkit: path: ../qriibkit`. Replace all tool source/test `package:livekit_client/...` imports with `package:qriibkit/...`.

- [ ] **Step 4: Resolve and verify the tool**

Run: `flutter pub get && flutter test test/qriibkit_dependency_test.dart && flutter analyze`  
Expected: dependency test passes and no new analyzer errors appear; record pre-existing warnings separately.

- [ ] **Step 5: Commit the migration**

Run: `git add vconnct-meeting-tool && git commit -m "refactor: use QriibKit in meeting tool"`

### Task 3: Verify the consumer chain

**Files:**
- Modify if regenerated: `v4_simple_testapp/pubspec.lock`
- Test: existing `v4_simple_testapp/test/`

**Interfaces:**
- Consumes: `v4_simple_testapp -> qriib_meet -> meet_tool -> qriibkit`.
- Produces: consumer app resolved without a direct `livekit_client` declaration.

- [ ] **Step 1: Resolve and inspect dependency boundaries**

From the workspace root, run: `cd v4_simple_testapp && flutter pub get`; then run `! rg -n 'livekit_client:' qriib_meet/pubspec.yaml v4_simple_testapp/pubspec.yaml` and `! rg -n 'package:livekit_client' qriib_meet/lib vconnct-meeting-tool/lib`.  
Expected: dependency resolution includes `qriibkit` transitively; both scans return no matches.

- [ ] **Step 2: Run app checks and Android build**

From `v4_simple_testapp`, run: `flutter test && flutter analyze && flutter build apk --debug`  
Expected: all pass.

- [ ] **Step 3: Check iOS CocoaPods resolution**

From `v4_simple_testapp`, run: `cd ios && pod install && cd ..`  
Expected: the pinned `flutter_webrtc`/`WebRTC-SDK` graph resolves. If the Pods snapshot conflicts, record it without changing version pins.

- [ ] **Step 4: Commit consumer lockfile updates only**

Run: `git add v4_simple_testapp/pubspec.lock && git commit -m "chore: resolve QriibKit consumer dependencies"`
