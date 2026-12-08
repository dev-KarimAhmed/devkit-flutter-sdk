# Package quality and release checklist

This is a maintainer checklist, not a promise of a particular pub.dev score.
Published scores assess a particular uploaded archive with pub.dev's toolchain.
They need not match the current checkout or a local assessment.

## Before assessment

- Keep credentials, meeting links, local dart-define files, caches and build
  reports out of the archive. Inspect the actual file list, not just `.pubignore`.
- Preserve `LICENSE`, `NOTICE`, native plugin sources and example workspace files.
- Keep public guides included and their links valid. Internal design records in
  `docs/superpowers/` are not user documentation.
- Verify the public repository URL resolves to this package and its matching
  pubspec. Private repository access cannot be fixed by changing a badge or
  substituting an unrelated URL; the owner must provide a suitable source URL.
- Keep unreleased changes separate from published version history. Choose a new
  package version only when preparing an authorized release.

## Local checks

From the repository root:

```sh
flutter pub get
flutter analyze
flutter test
flutter pub outdated
flutter pub publish --dry-run
```

The dry run does not publish. Review its file list and warnings. Run any example
checks separately when the example contains tests. Compile maintained examples
and generate API documentation to catch stale symbols and unresolved links.

### Meeting UI golden images

All four meeting-tool snapshots select Windows references from
`test/ui/goldens/windows/` on Windows and the existing non-Windows references
from `test/ui/goldens/` otherwise. The non-Windows default/expanded snapshots
were reviewed on macOS with Flutter 3.35.7 / Dart 3.9.2. Other rendering
environments still need their own verification; do not assume pixel-identical
font/icon rasterization across toolchains.

Run `flutter test test/ui/meeting_tool_ui_test.dart` without `--update-goldens`
for verification. On failure, inspect the generated actual/reference/difference
images and verify layout and control behavior before accepting a new snapshot.
Preserve the other platform's references when updating one platform. The tests
require a complete reference set for both platform paths and retain strict pixel
comparison; do not hide a rendering change by increasing a mismatch tolerance.

For scoring, install `pana` and run it **on a disposable sanitized copy** of the
candidate package, including its example workspace. Pana may change files and
resolve different dependency versions:

```sh
dart pub global activate pana
dart pub global run pana \
  --dart-sdk /absolute/path/to/flutter/bin/cache/dart-sdk \
  --flutter-sdk /absolute/path/to/flutter \
  --json /absolute/path/to/disposable-copy
```

Use Dart and Flutter from the same installation and prepare the Flutter SDK's
artifacts first. A fresh Git clone without `sky_engine` cannot resolve Flutter
packages; that is an incomplete assessment environment, not a package defect.

Record tool versions, score sections, documentation counts, and infrastructure
failures. Do not interpret a failed network lookup as proof of bad source, or
present skipped native builds as successful verification. Publish dry-runs and
pana resolve dependencies and may need network access, but do not upload the
package for publication.

## Compatibility gates

- Android and iOS are the currently declared plugin platforms. Do not claim
  desktop/web support merely because the vendored engine has conditional code.
- Flutter 3.29 / Dart 3.6 are the declared lower bounds. Validate the lower bound
  and the current stable release before publishing; testing a newer SDK alone
  does not establish minimum-version compatibility.
- `flutter_webrtc` is intentionally constrained to the 1.2.x family, matching
  native WebRTC `137.7151.04` in this SDK and the wrapper. Upgrading that dependency
  requires coordinated Android/iOS resolution and media build/runtime checks.
- Protobuf and other vendored-engine dependencies must remain source/wire
  compatible. Do not relax constraints or add overrides merely to earn points.
  Check the target versions' SDK and native build requirements before changing
  constraints. Updates to device_info_plus, permission_handler and
  connectivity_plus can raise those requirements. Regenerating protobuf code
  or updating sdp_transform requires protocol/media interoperability checks.
  These are compatibility migrations, not documentation fixes.
- The current iOS integration uses CocoaPods. The pinned `flutter_webrtc` 1.2.1
  dependency has no Swift Package Manager manifest. Genuine SPM support requires
  a compatible dependency chain, plugin registration and successful clean iOS
  builds, while retaining a working CocoaPods path. An empty `Package.swift`
  is not support.
- Preserve third-party licensing and attribution when updating native or vendored
  code.

## Release verification

1. Resolve the candidate package from its intended archive contents in a clean
   consumer, and confirm the bundled example resolves too.
2. Analyze, test, generate docs, validate examples, and inspect the archive.
3. Build Android/iOS examples for native or dependency changes and exercise the
   relevant feature on an authorized test meeting. Offline demos are UI-only.
4. Re-run pana and record remaining deductions honestly. Repository visibility,
   new upstream dependencies and newer toolchains can affect the final score.
5. Obtain explicit approval before publishing, pushing changes, changing
   repository visibility, or running externally visible recording commands.

Likes, download counts and verified-publisher status are separate from technical
pub points; they cannot be manufactured by local source changes.
