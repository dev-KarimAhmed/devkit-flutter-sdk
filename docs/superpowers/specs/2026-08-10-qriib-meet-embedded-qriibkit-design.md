# Qriib Meet: embedded QriibKit design

**Status:** Approved for implementation  
**Date:** 2026-08-10

## Goal

Make `qriib_meet` the only package a Flutter customer needs to add. Replace
the current local `meet_tool` integration with a small embedded meeting
experience built on QriibKit, and make the resulting package eligible for
pub.dev publication.

The initial meeting scope is deliberately limited to joining a room, local
camera and microphone controls, displaying participants, leaving a meeting,
and ending a meeting for all when the user has that permission.

## Non-goals

- Porting the full `meet_tool` product surface, including chat, polls,
  whiteboard, livestreaming, or pre-join customisation.
- Exposing QriibKit implementation types to package consumers.
- Supporting pure Dart consumers: this is a Flutter media package.

## Architecture

`qriib_meet` will vendor the workspace QriibKit source as private
implementation code under `lib/src/qriibkit/`. Its Android and iOS Flutter
plugin implementation will be copied into `qriib_meet/android/` and
`qriib_meet/ios/`, and the `qriib_meet` plugin declaration will own those
platform registrations. QriibKit must not remain a separate package
dependency.

The public API remains Qriib-only:

```dart
await client.meetings.join(
  context: context,
  finalLink: finalLink,
  userName: 'Ada',
);
```

`QriibMeetings.join` parses the V.cloud final link, creates a private session,
and pushes `QriibMeetingView`. The view and its session use the embedded
QriibKit room/media APIs, but neither QriibKit nor upstream media-client types
are exported from `lib/qriib_meet.dart`.

## Meeting flow

1. The consumer receives a `finalLink` from a room API response.
2. `QriibMeetings.join` extracts the `token` query parameter and decodes its
   payload.
3. The private session validates the media token and connects to the meeting
   server.
4. `QriibMeetingView` renders local and remote video, connection state,
   participant count/list, and controls.
5. The user may toggle microphone/camera, leave, or request end-for-all.
6. A terminal action disconnects the room, closes the meeting route, and
   invokes the consumer callback once.

## Error handling

Malformed links and missing media tokens surface as `QriibMeetException`.
Connection, device-permission, and media failures are translated to public
Qriib meeting exceptions with an actionable message. The original exception
may be retained as an internal cause but is not part of the public API.

## Package and publication requirements

- Remove the `meet_tool` path dependency and all imports of it.
- Do not add a `qriibkit` dependency; vendor its source and platform plugin
  code into `qriib_meet`.
- Retain only hosted dependencies needed at build time, including
  `flutter_webrtc`.
- Include required Apache-2.0 copyright and NOTICE attribution for the
  vendored QriibKit source.
- Provide a complete README, CHANGELOG, LICENSE, repository/homepage metadata,
  and supported-platform/permission documentation.
- `flutter pub publish --dry-run` must not report a path dependency or
  publication blocker.

## Verification

1. Run `flutter pub get`, `dart format`, `flutter analyze`, and tests in
   `qriib_meet`.
2. Build a consuming Android example and an iOS no-codesign build.
3. Verify that public exports and public signatures contain no QriibKit or
   upstream media-client types.
4. Run `flutter pub publish --dry-run` from `qriib_meet`.
5. Manually verify a final-link join on a device, including media toggles,
   participant display, leave, and end-for-all behavior.

## Acceptance criteria

- A consumer imports only `package:qriib_meet/qriib_meet.dart`.
- The final `qriib_meet/pubspec.yaml` has no `path:` or Git dependency.
- The tool is not required by the package, nor referenced by production
  imports.
- The five initial meeting actions work through the Qriib public API.
- The package passes pub.dev dry-run validation and the stated local build
  checks.
