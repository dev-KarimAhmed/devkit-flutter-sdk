## Unreleased

- Add independent protected invitation creation and redemption APIs, models, validation and signed HTTP contract tests.

## Unreleased

- Add SDK identification to management, recorder and Whiteboard HTTP requests.
- Export reusable meeting grid, tile/video, controls/toolbar, roster and recording badge.
- Add Arabic/English meeting localization and RTL, with existing builder precedence.


- Add opt-in, best-effort meeting tool-token renewal through an explicitly trusted WSS endpoint. Server compatibility remains unverified.

### Added

- Added `join(onEvent: ...)` and public Qriib event models for connection and
  reconnection, disconnect reasons, participant arrivals/departures, local and
  remote track changes, data packets, recording status, and every tool-token
  renewal. Existing status callbacks retain their behavior.
- Forward shared-media play/pause/seek and host-reclaim WebSocket messages as
  typed events, with a generic event for other non-credential messages.
- Added `QriibMeetings.withToolWebSocket` for backend-issued meeting links and
  the optional `QriibMeetingEventSession` stream capability.
- Added the built-in meeting recording button, start consent confirmation,
  pending feedback, server-confirmed recording state, optional recording session
  and custom-action capabilities, plus responsive toolbar wrapping.
- Meeting joins now reuse configured recorder access and their private tool
  token; disabled controls explain missing configuration or credentials.
- Added `client.recordings.startRecording` and `stopRecording` with explicit
  recorder API-root configuration and per-call meeting tool-token authorization.
- Isolated recorder bearer requests from signed management requests. Commands
  complete on HTTP 202 acceptance; live recording state and file readiness are
  not implied. Deployment compatibility still requires integration validation.

### Changed

- Meeting state now reports actual media disconnection and reads local
  camera/microphone status from the media participant on updates.
- Meeting recording commands now complete on HTTP 202 acceptance instead of
  failing when room status is not confirmed within the reconciliation window.
  The UI indicates an unconfirmed outcome and warns before a possible duplicate
  retry; recording state remains server-reported.

## 0.2.1

### Fixed

- Corrected the Android plugin namespace to `dev.qriib.meet.media` to match the
  plugin registration and Kotlin package.
- Aligned the iOS podspec version with the package version.

### Documentation

- Updated installation instructions and examples for `qriib_meet: ^0.2.1`.
  The public import remains `package:qriib_meet/qriib_meet.dart`; existing
  `QriibMeetClient`, `QriibMeetings`, and other public Dart names are unchanged.
- Added a fresh-link-only integration example using `QriibMeetings()` without
  management credentials, with room management recommended on a trusted backend.
- Corrected audio-room examples to pass `audioOnly: true` explicitly and
  documented the current `join` parameters.
- Updated response-handling examples to use `finalLinkFromResponse` for both
  top-level and `data`-wrapped responses, with consistent room-ID extraction.
- Documented meeting UI styles, builders, and whiteboard controls using the
  exact public actions: `setWhiteboardOpen(bool)` and `toggleWhiteboard()`.
- Documented standalone `QriibWhiteboardView` and `QriibWhiteboardConfig` usage,
  configuration limitations, and the precedence of the join-level
  `initialWhiteboardOpen` over the UI configuration.
- Clarified that the end-for-all UI checks for a non-null room ID, not a
  moderator role. Execution requires a project-signed management transport and
  server authorization.
- Clarified that whiteboard signing/API-key defaults shipped in the client are
  visible to application users and are not protected secrets.
- Documented platform requirements, distinguishing package-declared minimum
  versions from the requirements of resolved dependencies.
- Corrected lifecycle guidance: the standard join flow connects before opening
  the meeting route; it does not provide a pre-join preview screen.

### Tests

- Expanded regression coverage for response-envelope parsing, whiteboard
  initial-state precedence and toggling in audio/video modes, and leave/end
  action handling.
- Added checks for consistent package imports, native plugin registration,
  Android namespace, iOS pod identity, and Dart/native method channels.
