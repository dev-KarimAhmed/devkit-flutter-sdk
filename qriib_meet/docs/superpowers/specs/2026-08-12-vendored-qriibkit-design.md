# Vendored QriibKit Media Engine Design

## Goal

Make `qriib_meet` a publishable, self-contained Flutter meeting SDK for Android and iOS. It must contain the media implementation it needs, have no `path:` dependencies, and must not declare or import `livekit_client`.

## Scope

The package continues to provide room APIs plus embedded meeting join, local camera and microphone control, participant state, and rendering in the existing Qriib meeting view. Android and iOS are supported by the package plugin. Web and desktop are outside this migration.

## Architecture

### Public Qriib facade

`lib/qriib_meet.dart`, `QriibMeetClient`, `QriibMeetings`, `QriibMeetingSession`, and `QriibMeetingView` remain the only supported API surface. The facade exposes Qriib names only; it does not export engine, WebRTC, or vendor-derived types.

### Vendored engine

The existing QriibKit source under `devkit-flutter-sdk/qriib_meet/lib/src/qriibkit/` is copied into this package under `lib/src/qriibkit/`. The current `MediaMeetingEngine` changes to use a small adapter around that implementation so it maps QriibKit room, participant, track, and renderer objects into the existing `MeetingEngineSession` interface.

`livekit_client` is deleted from `pubspec.yaml` and no Dart source imports it. The vendored implementation may directly use `flutter_webrtc` and its required supporting Dart packages. Those are implementation dependencies and are not re-exported by `qriib_meet.dart`.

### Native media plugin

The existing Android and iOS plugin sources from the QriibKit workspace are included in this package at `android/` and `ios/`. The Flutter plugin section of `pubspec.yaml` registers `QriibMeetMediaPlugin` for both platforms.

Android uses the matching WebRTC binary dependency in its Gradle build. iOS uses the matching `WebRTC-SDK` pod in `qriib_meet.podspec`. The Kotlin, Swift, package, plugin, method-channel, and log names are QriibKit/Qriib.

## Naming and concealment rule

All runtime code, files, declarations, logs, documentation, and public API names use Qriib/QriibKit terminology. This includes removing legacy names such as `LKAudioTrack` and `LKRemoteAudioTrack` from file and class names.

The only permitted occurrences of the upstream name are:

1. `LICENSE`, `NOTICE`, and mandatory copyright/attribution headers in modified derivative source files.
2. Protocol- or dependency-coordinates that cannot be changed without breaking binary resolution, if any remain after inspection. They are kept out of the public Dart API, product documentation, and runtime logs.

The Apache-2.0 `LICENSE` and readable `NOTICE` attribution remain in the published package archive. Modified copied files carry a notice that Qriib modified them.

## Dependency policy

`pubspec.yaml` contains only hosted SDK dependencies—never `path:` or Git dependencies. It will not contain `livekit_client` or `vcloud`. The expected media implementation dependencies are direct hosted packages used by the vendored source, including `flutter_webrtc`, `dart_webrtc`, protobuf, connectivity, JSON/JWT helpers, and small utility packages where actually imported. Dependency versions must resolve with the Android/iOS WebRTC binary version configured by the plugin.

## Error handling

The public layer continues mapping media failures to `QriibMeetException`. Engine errors must not include upstream product branding or raw connection tokens. Platform-channel failures are translated to Qriib-named errors with an actionable message.

## Verification

1. `flutter pub get`, `flutter analyze`, and `flutter test` pass.
2. `dart pub publish --dry-run` passes with no warnings and no `path:` dependencies.
3. A repository scan confirms no `livekit_client` dependency/import and no upstream name outside the explicitly allowed legal attribution locations and unavoidable package coordinates.
4. The package example/test host builds for Android and iOS. A physical or emulator smoke test verifies join, local camera, local microphone, participant updates, rendering, and leave.

## Non-goals

This work does not add new meeting features, change the room REST API, introduce a separate engine package, add web/desktop support, or build and ship separate AAR/XCFramework distribution artifacts.
