# Qriib Wiisaal example playground

This Android/iOS app demonstrates **the current repository checkout**, not the
different `qriib_meet` 0.2.1 API. The repository's Dart workspace resolves the example
to the local package. Keep the example in that workspace; copying its code into
an app depending only on published 0.2.1 will not provide these same APIs.
Published 0.2.1 has V4 recording retrieval, but not the V5 start/stop or pre-join
APIs used here. See [installation and version scope](../README.md#version-and-installation).

## Run

From the repository root, on an Android or iOS device:

```sh
flutter pub get
cd example
flutter run
```

Use `flutter devices` to find a target and `flutter run -d DEVICE_ID` to select
it. This is a mobile host, not a supported web/desktop example. For camera,
audio routes, Bluetooth, and screen capture, validate on a physical device.

The example already includes Android/iOS host declarations, iOS 13.0 deployment
settings, and camera/microphone permission-handler macros. Hosts copying the SDK
integration must apply the [host setup](../README.md#configure-the-host) to their
own project.

## Start offline

Choose **Open demo meeting** to explore the actual `QriibMeetingView` and
optional `QriibPreJoinView` with the fake sessions in
[`lib/demo_sessions.dart`](lib/demo_sessions.dart). No credentials, permissions,
or server are needed. Try speaker/gallery layouts, participant lists, themes,
builder replacements, and controls.

The demo does **not** validate media transport, platform permissions, capture,
audio routing, or recording APIs. Its fake state is not proof of production
behavior. `videoAvailable: false` initializes the demo with its camera off;
real joining also skips camera permission and initial camera publishing.

## Exercise real APIs

The playground includes:

- Client creation with project credentials or separate organization/project
  credential objects, plus close/recreate controls.
- `newClientRoomId()` and `finalLinkFromResponse()` helpers.
- All 12 Rooms API operations; response room IDs and fresh links can populate
  later fields. Call destructive operations only on disposable test rooms.
- Direct `QriibRecordings.start` / `stop`: start can request `speaker` or
  `gallery`; stop sends only the tool token.
- Meeting configuration, theme presets, optional pre-join, custom participant,
  top-bar, controls, and preview builders, plus leave interception.
- Real `client.meetings.join` and an event/response log.

Enter disposable development credentials in the **Client** section and create
the client. Room operations require project credentials; an organization-only
client does not authorize them. Create/join/start a room to obtain a fresh
`final_link`, then use **Join real meeting**. Microphone permission is required;
camera permission is required when `videoAvailable` is true. `userName` supplies
the local display label; `userImage` is reserved. Neither replaces server identity.

For direct recording, use the real server room ID and the outer `tool_token`
from a fresh link. Do not substitute `clientRoomId` or the nested media token.
The current example's real-join call does not pass the optional `roomId`
override; its built-in Record control therefore requires a room ID in the link.
The separate direct-recording form can use its explicitly entered room ID.
Direct calls do not update the session's legacy local command flag. Observed
`recordingStatus` follows room updates, including actions taken elsewhere.
See [recording](../doc/recording.md).

## Optional development inputs

You can type values in the app or prefill these compile-time keys:

| Key | Purpose |
| --- | --- |
| `QRIIB_API_KEY` | Development project API key |
| `QRIIB_SECRET_KEY` | Corresponding signing secret |
| `QRIIB_PROJECT_ID` | Room creation project ID |
| `QRIIB_FINAL_LINK` | Fresh, short-lived meeting link |
| `QRIIB_BASE_URL` | Defaults to `https://api.qriib.dev/api/v4` |

For example, this sets only the nonsecret URL:

```sh
flutter run --dart-define=QRIIB_BASE_URL=https://api.qriib.dev/api/v4
```

A local `dart_defines.local.json` can contain those keys and be supplied with:

```sh
flutter run --dart-define-from-file=dart_defines.local.json
```

The example's `.vscode/launch.json` points to that local file. Keep it out of
version control and do not distribute an app built with production signing
secrets. **Dart defines and ignored files are input conveniences, not secret
protection:** values are compiled into the app and can be extracted. Prefer
backend-owned signing for distributed apps. Do not put real credentials/links
in committed files, screenshots, issue reports, or shell history.

Use the V4 base URL above, not `/api/v5`: the recording client converts the V4
suffix, and an already-V5 URL currently produces a duplicated path.

## Logs and limitations

The log masks selected token/link keys in structured maps/lists, but does not
sanitize arbitrary strings or every error response. Treat all real-session
output as sensitive; do not export it without review. Keep network logging
disabled for sensitive integrations. API exception messages and payloads are
not guaranteed user-safe.

Pre-join forwards camera/microphone states and selected audio input/output devices.
`videoAvailable: false` skips camera permission and starts without video capture.
Keep pre-join disabled for this audio-only flow: the built-in preview starts
camera/microphone capture independently of `videoAvailable`.
`controlsAutoHideDelay: null` disables timed hiding, not tap-to-hide.
Configure chat/poll service URLs and their backend-issued tokens in Meeting
configuration to enable live chat and service events. A trusted tool WSS URL
enables tool events and token renewal. Tokens stay in memory and are not logged.

Further reference: [meeting UI](../doc/meeting-ui.md),
[screen sharing](../doc/screen-sharing.md), and
[troubleshooting](../doc/troubleshooting.md).

## Minimal backend-issued-link example

[`lib/join_link_example.dart`](lib/join_link_example.dart) is a compilable
alternative joining widget using only the public SDK. Supply your own
`Future<String> Function()` to fetch a fresh `final_link` from an authenticated
backend. It needs no project API key or secret in the client:

```dart
MaterialApp(
  home: JoinLinkExample(requestFreshLink: requestFreshLinkFromBackend),
);
```

Import the example widget into your own app and implement the callback with your
backend's contract. It is not an SDK-provided backend endpoint. The widget checks
`mounted` after fetching, enables optional pre-join, handles errors without
logging credentials, and disables duplicate join attempts while the meeting is
open. Both camera and microphone permissions are requested by the SDK.

The alternative widget is analyzed and tested separately; it does not change the
playground application's launch behavior. A live room and device permissions are
required to join a real meeting.

## More meeting tools

SDK-created sessions include participant moderation, waiting-room admission,
shared media/links, livestream, captions and saved preferences. Configure the
trusted deployment endpoints as shown in [Meeting tools](../doc/meeting-tools.md).
The default chat picker/gallery remains replaceable by application builders.
For native host setup, see [screen sharing](../doc/screen-sharing.md), including
the optional iOS Broadcast Upload Extension installer.
