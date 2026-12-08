# Qriib Wiisaal troubleshooting

This guide describes **Qriib Wiisaal `^1.0.0`** on Android/iOS, not the different
`qriib_meet` 0.2.1 API. Start with the [integration guide](../README.md) and use only
`package:qriib_wiisaal/qriib_wiisaal.dart`, not private engine imports.

## Android surface callback compilation error

Errors in `flutter_webrtc-1.2.1/.../SurfaceTextureRenderer.java` mentioning
`does not override abstract method onSurfaceDestroyed()` or an invalid
`@Override` for `onSurfaceCleanup()` indicate an older Flutter Android embedding.
`onSurfaceCleanup` requires Flutter **3.29 or newer**, which is the package's
declared minimum.

Check the SDK actually used by your application:

```sh
flutter --version
flutter doctor -v
```

If you have multiple SDKs, check the IDE, FVM/CI configuration and the
`flutter.sdk` path in `android/local.properties`. On Windows, `where flutter`
helps locate multiple installations. After selecting a compatible SDK:

```sh
flutter clean
flutter pub get
flutter build apk
```

Cleaning does not repair a missing API. Do not edit Java files in Pub Cache or
force a different `flutter_webrtc` version; the Dart wrapper and native WebRTC
binary must remain compatible. The existing 1.2.x constraint is intentional.
See Flutter's [surface migration guide](https://docs.flutter.dev/release/breaking-changes/android-surface-plugins).

If you use an older package release, update to a version that declares the
correct Flutter requirement and ensure your build uses a compatible SDK.

## Migration and permissions

Version 1.0.0 provides V5 recording start/stop, pre-join, chat and meeting events.
The old V4 recording retrieval API and a built-in whiteboard UI are not exported.
See the [meeting UI guide](meeting-ui.md) and
[events, chat and renewal](events-chat-renewal.md).

`videoAvailable: false` requests microphone permission only and starts without
camera publishing. Hidden camera controls alone do not create an audio-only
meeting. Pre-join forwards selected audio input/output devices to the meeting.

Use a fresh backend-provided `final_link`. Do not log links, credentials or raw
server responses. Display an application-owned error message rather than
assuming exception text is safe for users or logs.

## Package and host setup

**Recording start/stop or pre-join symbols are missing with
`qriib_meet: ^0.2.1`.** Published 0.2.1 has V4 recording retrieval
(`getRecord`, `getRecordingLink`, `getRecords`), but not this checkout's V5
start/stop or pre-join APIs. Its join API also differs. Use `qriib_wiisaal: ^1.0.0` to follow these guides, or consult your
installed version's API.

**A desktop/web build fails or a device picker behaves differently.** Supported
host plugins are Android and iOS only. Internal platform branches and exported
audio capability types are not a desktop/web support promise.

**Android dependency/minSdk or iOS deployment errors.** The plugin itself
specifies Android 21 and iOS 13.0; your selected dependencies/toolchain can require
more. Use the error's actual required minimum. The native WebRTC layer is pinned
to `137.7151.04` and `flutter_webrtc` to `>=1.2.1 <1.3.0` in source; do not force
an incompatible override to silence a resolver/build error.

## Permissions and camera behavior

**Joining an audio room still asks for camera permission.** Pass
`QriibMeetingConfiguration(videoAvailable: false)` to `join`; the room name or
a hidden camera button does not select the audio-only policy. This skips camera
permission and initial camera publishing. Microphone permission remains required.
For video meetings, configure both host declarations and the iOS permission
macros in the README. Your app handles permanently denied permissions through
system settings; the SDK does not bypass denial.

**The camera is active with a hidden button.** Hiding a control changes the UI
only. Use `videoAvailable: false` for an audio-only join, or
`session.setCameraEnabled(false)` to stop capture in an active session. Keep
pre-join disabled for camera-free audio joining: the built-in preview starts
camera and microphone capture independently of `videoAvailable`.

**Preview device choices differ after Join.** Camera/microphone states and
selected audio input/output devices are forwarded to the new meeting session.
The preview is disposed before connecting. A device can disappear or be
unavailable in the new session; a selection failure aborts joining and cleans
up the newly created session.
Camera position is not part of `QriibPreJoinResult`. On mobile, audio routing
also depends on OS policy and attached devices.

## Fresh links and identity

**“The meeting link is invalid.”** Supply the fresh `final_link` returned for
the participant, not an invitation URL or a bare token. The parser requires a
URL query `token`, an outer payload containing string `livkit_token`, and a
nested numeric `exp`. It decodes these fields; local parsing is not server
signature verification. Server authentication still decides admission.

**“The meeting link has expired.”** Request a new link from the room/join API
through your backend. Do not cache links for reuse or edit a token's expiry.
The parser checks the nested media-token expiry before opening permissions or
preview; a long wait in preview can also leave the token expired at connection.

**`finalLinkFromResponse` returns null despite a top-level link.** If `data` is
a map, only `data['final_link']` is inspected; there is no top-level fallback.
Otherwise the helper reads the top-level link. It accepts only nonempty strings
and trims them. Inspect the response *shape* without logging the link/token.

**Passing `userName` does not change server identity.** It supplies a local
display label; `userImage` is reserved. Set authenticated participant identity
via the server create/join flow, for example `QriibUserInfo(name: ...)` passed
to `rooms.joinRoom`.

**Changing `baseUrl` does not change the media server.** It configures HTTP
room/recording APIs; the current engine uses its own fixed media signaling URL.
There is no public media-host setting on the join configuration.

## UI and lifecycle

**Controls still hide when auto-hide is null.** `controlsAutoHideDelay: null`
disables the timer only. Tapping the stage still toggles bars. See
[meeting UI](meeting-ui.md).

**Swipes are disabled but the layout changes.** Set
`showViewModeToggle: false` too if the default toggle must not switch layouts.

**Media callbacks do not run after my direct session call.** Configuration
callbacks belong to the default controls. Use `session.state` for current state
and system/remote changes. A screen-share callback may report a requested true
even if Android consent was declined; actual share state stays false.

**`await join` does not return as soon as the media connects.** It awaits the
presented route. `onDisconnected` runs after the meeting route returns, not as
a universal disconnect event. Preview cancellation returns early without that
callback. The public API does not return a live session from `join`; builders
and callbacks receive it.

**Custom Leave stops media but leaves the page open.** `session.leave()` does
not pop your route. Await it, check `context.mounted`, then pop. Add your own
confirmation/error handling; direct calls bypass default leave callbacks.
`confirmLeave`/`onLeaveRequested` govern the built-in button, not all navigation
paths.

**Disposal/state update errors.** Check `mounted` after async work before using
a context or calling `setState`. Remove your state listeners and don't retain
sessions after leaving. The built-in meeting view leaves on disposal; a directly
embedded pre-join view requires its caller to dispose the preview session.
Client `close()` releases HTTP clients only and must not be used as a substitute
for leaving. Keep its services alive while a meeting still needs recording.

## Room/recording HTTP failures

**Missing project credentials with an organization client.** All exported room
methods require project credentials. An organization credential object does
not substitute for them and does not create recording access.

**401/403.** Verify scope/key pair and intended server authorization. For
recording, also verify the fresh outer tool token and room ID, and check device
clock accuracy for the timestamped signature. Do not share secrets to debug it.

**400/422.** Validate the server's expected IDs, metadata, dates, and limits.
Room methods forward these values; permissive Dart `Object?` limit parameters
do not guarantee server acceptance of arbitrary values.

**429 or transient/network errors.** The SDK does not provide a general
retry/backoff policy. Use bounded, app-owned retries only when the operation's
semantics permit them. A timeout does not prove that a write was not processed;
blindly retrying create/start/end actions can have side effects.

**Recording control is missing or disabled.** Check `showRecordingControl`, the
configured primary control order, project-backed
service availability, an outer `tool_token`, and a server room ID. Supply the
optional join `roomId` when the link lacks one. `canControlRecording` is only
local eligibility, not proof the server will authorize the command.

**Recording requests hit `/api/v5/api/v5`.** This is a current base-URL
normalization limitation. Pass the normal `/api/v4` base URL; the recording
client converts it to `/api/v5`. Do not supply `/api/v5` directly.

**Recording layout is rejected.** The SDK enum serializes `speaker` or
`gallery` and has no `grid` value. Check your backend's accepted layout values;
do not assume `gallery` aliases `grid`. The built-in session control always
uses `speaker`, independent of the local meeting view.

**Recording state differs after a command or reconnecting.** Observe
`recordingStatus` for room activity; legacy `isRecording` tracks this session's
accepted commands. HTTP acceptance does not confirm a room state change.
Reconnection can briefly expose cached room state. Pending or unconfirmed
commands disable the default control until confirmation; see
[recording](recording.md#room-status-and-command-lifecycle) for recovery details.
Leaving does not issue a recording stop. The default stopped message confirms
an observed transition, not that a downloadable file is ready.

## Safe diagnostics

Room HTTP status errors use `QriibApiException` subclasses for selected statuses;
recording uses the base `QriibApiException`. Their `message`/`response` may contain
raw server or transport details. Do not assume all errors are user-safe or
already redacted. The example masks selected keys in structured maps, not every
possible string or nested error format.

Disable `enableNetworkLogging` for sensitive client integrations. When reporting
an issue, include platform/OS/device, package source or resolved version, exact
operation, sanitized status/error category, and reproducible steps. Remove
project secrets, API keys, `final_link`, all tokens, personal information, and
raw payloads. Never rely on `--dart-define` to keep app-bundled credentials secret.

Screen-share-specific consent, background, and frozen-frame issues are covered
in [screen sharing](screen-sharing.md).
