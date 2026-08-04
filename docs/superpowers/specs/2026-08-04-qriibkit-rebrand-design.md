# QriibKit Dart SDK rebrand

## Goal

Replace the locally consumed `livekit_client` Flutter SDK with a workspace-owned
fork named `qriibkit`. The meeting tool must consume the fork through
`package:qriibkit/...` imports, so the public package identity used by this
workspace is QriibKit.

## Scope

- Copy the current local Flutter SDK checkout into `qriibkit/` at the workspace
  root.
- Rename its Dart package (`pubspec.yaml` `name`) to `qriibkit` and update its
  package-internal imports, tests, examples, generated metadata where needed,
  and descriptions/docs that identify the package to consumers.
- Update `vconnct-meeting-tool` to depend on the workspace fork via
  `qriibkit: path: ../qriibkit` and change its imports from
  `package:livekit_client/...` to `package:qriibkit/...`.
- Regenerate package resolution and verify that the meeting tool and its
  consumer test application build against the renamed package.

## Explicit non-goals

- Do not rename the underlying third-party protocol, WebRTC binaries, or
  platform-channel implementation identifiers in this pass. Native plugin
  classes and Android/iOS package identifiers remain unchanged where changing
  them could break platform registration. The iOS and macOS podspec filenames
  and spec names are renamed to `qriibkit` only because Flutter locates a
  federated plugin podspec by the Dart package name.
- Do not claim the fork removes every internal reference to the original
  upstream project. Its source license and required attribution remain intact.
- Do not change meeting behaviour or the public Qriib meeting facade.

## Dependency flow

`v4_simple_testapp` -> `qriib_meet` -> `meet_tool` -> `qriibkit`

Only `qriibkit` contains the real-time media client implementation. The
meeting tool sees the QriibKit Dart package name; Qriib app-facing packages do
not gain a direct dependency on it.

## Validation

1. `flutter pub get` succeeds in `qriibkit`, `vconnct-meeting-tool`, and the
   consuming test application.
2. A text scan confirms no `package:livekit_client` import remains in the
   meeting tool.
3. Run `flutter analyze` and focused tests in the renamed SDK and tool, then
   build the Android test application. iOS dependency resolution is also
   checked; a full device build is performed when the local CocoaPods/Xcode
   environment permits it.
