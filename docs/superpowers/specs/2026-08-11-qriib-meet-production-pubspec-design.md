# Qriib Meet Production Pubspec Design

**Date:** 2026-08-11  
**Status:** Approved for planning

## Goal

Prepare `qriib_meet` metadata for its first stable hosted release without
changing runtime behavior, dependencies, or publishing the package.

## Package Metadata

- Set the package version to `1.0.0`.
- Keep Dart support at `>=3.6.0 <4.0.0`.
- Set the Flutter SDK floor to `>=3.27.0`, which aligns with the Dart 3.6 floor.
- Add the GitHub repository and issue tracker URLs for
  `dev-KarimAhmed/devkit-flutter-sdk`.
- Add the pub.dev topics `video`, `meetings`, `webrtc`, and `flutter`.

## Documentation

- Update the package description to identify Qriib Meet as a Flutter SDK for
  Qriib room management and embedded meetings.
- Update the installation example and release notes from `0.1.0` to `1.0.0`.
- State that the hosted package supports Android and iOS; do not claim web or
  desktop platform support.

## Constraints

- Do not alter implementation code, public API, native plugin code, or
  dependency constraints in this production-metadata task.
- Do not publish to pub.dev; run only `dart pub publish --dry-run`.
- Preserve the existing license and notice files.

## Validation

- Run `dart pub publish --dry-run` from `qriib_meet` and require zero warnings.
- Run `flutter analyze` for `qriib_meet` after the metadata update.
