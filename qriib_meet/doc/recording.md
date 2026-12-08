# Qriib Wiisaal server-side recording start/stop

**Every example here targets the Qriib Wiisaal `^1.0.0` V5 start/stop API**, which
is not in the `qriib_meet` 0.2.1 archive. That older package has a different V4
recording retrieval API (`getRecord`, `getRecordingLink`, `getRecords`); do not
mix its constructor/methods with this guide. See installation guidance in the [README](../README.md#version-and-installation).

Recording runs on the server, not as a file recorder on the phone. The current
source API starts/stops recording and returns response maps. Meeting session
state also exposes observed room recording activity. It does not expose recording
listing, playback, download, progress polling or a recording-file-ready signal.

## Built-in meeting control

The built-in view shows “Recording stopped.” after observing an active-to-inactive
recording transition. It does not show this on initial inactive state, duplicate
updates, an unknown state, or HTTP command acceptance alone. The message confirms
that capture stopped; it does not claim the recording file is ready.

Customize it with `texts: QriibMeetingTexts(recordingStopped: 'تم إيقاف التسجيل.')`.
Set `showRecordingStoppedMessage: false` and use `onRecordingStatusChanged`
for your own notification UI.

`QriibMeetClient` creates a recording service when given project credentials.
The default meeting view shows Record in the primary dock when
`showRecordingControl` is true (the default). It is disabled unless
`state.canControlRecording` is true and never starts automatically on join.
Enablement requires all three:

1. A `QriibRecordings` service backed by **project** API key/signing secret.
2. A `tool_token` in the **outer** token payload of the fresh `final_link`.
3. A room ID, either supplied as `join(roomId: ...)`, or found in the link's
   outer `room_id`, then the nested media token's `room_id`.

The optional `roomId` argument wins over the ID in the link. Use the server room
ID returned by the room API, not `clientRoomId`. It supplies recording's target;
it does not change which media room the link connects to. Do not point it at a
different room. The nested `livkit_token` is only a media credential and is not
a replacement for `tool_token`.

```dart
import 'package:flutter/material.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

Future<void> openRecordingEnabledMeeting({
  required BuildContext context,
  required QriibMeetClient client,
  required String freshFinalLink,
  required String serverRoomId,
}) async {
  // The caller owns a client created with project credentials.
  if (!context.mounted) return;
  await client.meetings.join(
    context: context,
    finalLink: freshFinalLink,
    roomId: serverRoomId,
    configuration: const QriibMeetingConfiguration(
      showRecordingControl: true,
    ),
  );
}
```

An organization-only client cannot enable this service. `QriibMeetings()`
without a recording service can join a backend-issued link without storing
project secrets, but has no built-in recording access. For a distributed app,
prefer backend-owned signing/recording authorization with app-owned controls;
there is currently no public callback that proxies the built-in Record button
to your backend. See the [credential guidance](../README.md#recording).

`canControlRecording` indicates locally available inputs, **not** a server
permission check. The server may still reject a token, role, room, or command.
Hide the control with `showRecordingControl: false`; hiding it is not an access
restriction. Configure recording lifecycle callbacks on
`QriibMeetingConfiguration` to react to commands and observed room changes.

## Tool-token lifetime and renewal

Renewal is disabled by default. To opt in, pass a trusted endpoint in the normal
join configuration:

```dart
configuration: QriibMeetingConfiguration(
  trustedToolTokenRenewalEndpoint: Uri.parse('wss://trusted.example/socket'),
),
```

The URL must be WSS without user info, query, or fragment. The normal join also
requires the link's full token and tool token plus connected room and participant
identifiers. Recording credentials are not required for renewal. If identifiers
are unavailable, an `unavailable` event is emitted and the meeting continues. The service
requests renewal every minute and reconnects with bounded backoff. New recording
commands snapshot the latest valid token; in-flight commands are not retried.
`canControlRecording` does not check expiry.

Actual backend protocol compatibility has not yet been verified. Network loss,
OS suspension, or server rejection can prevent timely renewal, including across
ten minutes. An uncertain recording command must not be blindly retried.

Only configure an endpoint you trust to receive the token. Tokens sent in a
WebSocket query may be recorded by proxies or server logs; avoid logging tokens,
full links, query URLs, or raw socket errors in the app. Direct `QriibRecordings`
callers supply their own `toolToken` and remain responsible for its lifetime.

## Room status and command lifecycle

Custom UI can observe `session.state` and call
`await session.setRecordingEnabled(true)` or `false`.

- `recordingStatus` is `unknown`, `active`, or `inactive`, as observed from
  the media room. `unknown` means no reliable room state is currently available.
  It can reflect changes initiated elsewhere and does not indicate file readiness.
  The bundled engine stores a room boolean that defaults to false and has no
  separate freshness marker. After reconnect it can briefly expose a cached value
  until a fresh room update arrives; do not treat every connected snapshot as a
  guarantee of current server state.
- Legacy `isRecording` starts false and changes after this session's successful
  start/stop request. It is local command state, not an authoritative room status.
- `recordingActionInProgress` is true while the HTTP request is in flight.
  `recordingAwaitingConfirmation` indicates an accepted request whose matching
  room status has not yet been observed. Additional requests are ignored while
  either state is pending.
- If confirmation times out, or a command fails with an uncertain outcome,
  `recordingOutcomeUnconfirmed` signals that the server result is not known.
  Check the room status before retrying: a retry can duplicate an accepted command.
  The built-in recording button stays disabled while the outcome is unconfirmed
  and re-enables when a matching room status transition is observed. If no status
  becomes available, the app must provide its own recovery flow or reconnect;
  `session.setRecordingEnabled` remains available to custom controls, and retrying
  should only happen after an application-specific check.
- `onRecordingCommandRequested`, `onRecordingCommandAccepted`, and
  `onRecordingCommandFailed` describe SDK-adapter commands. The accepted callback
  is only an HTTP acknowledgement. `onRecordingStatusChanged` reports distinct
  observed status updates, including the initial known state;
  `onRecordingConfirmationTimeout` reports a confirmation timeout. Callback
  exceptions are isolated from session lifecycle. These callbacks apply to the
  SDK-created session; custom session implementations manage their own events.
- `recordingConfirmationTimeout` configures the confirmation wait. The default
  recording control displays an app-customizable generic error via
  `QriibMeetingTexts.recordingError`; `showRecordingError: false` suppresses it.
  Raw server errors and tokens are not displayed by the built-in error message.
- The session control starts recording with the default `speaker` layout.
  Changing the meeting's speaker/gallery view does not change recording layout;
  stopping does not send a layout.
- Leaving a meeting or closing the HTTP client does **not** send a recording
  stop. Stop explicitly if required and establish server-side lifecycle policy.

Tell participants about recording and obtain any consent required by your app
and jurisdiction. The local indicator alone is not a reliable room-wide
recording disclosure mechanism.

## Direct recording API

`QriibRecordings` is exported separately; there is no public
`client.recordings` property. Its constructor requires `baseUrl`, `apiKey`, and
`secretKey`, with optional `Dio dio`. `close()` closes the underlying HTTP
client, including one supplied by the caller.

Both `start` and `stop` require `roomId` and `toolToken`. Only `start` uses
`layout` (default `QriibRecordingLayout.speaker`). The deprecated `layout`
argument on `stop` is ignored for compatibility; stop sends only `tool_token`.
The SDK enum serializes
**`speaker` or `gallery`**; it has no `grid` value. Server acceptance is governed
by your backend's contract. Do not assume that `gallery` aliases a server's
`grid` layout.

This function performs one explicitly requested command and closes its owned
client. Do not call it with hard-coded production credentials.

```dart
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

Future<Map<String, dynamic>> sendRecordingCommand({
  required String projectApiKey,
  required String projectSecretKey,
  required String roomId,
  required String outerToolToken,
  required bool start,
  required QriibRecordingLayout layout,
}) async {
  final recordings = QriibRecordings(
    baseUrl: 'https://api.qriib.dev/api/v4',
    apiKey: projectApiKey,
    secretKey: projectSecretKey,
  );
  try {
    if (start) {
      return await recordings.start(
        roomId: roomId, toolToken: outerToolToken, layout: layout);
    }
    return await recordings.stop(roomId: roomId, toolToken: outerToolToken);
  } finally {
    recordings.close();
  }
}
```

The SDK does not export its final-link parser. Built-in joining extracts the
tool token internally; direct callers must obtain the correct token through
their trusted integration. Do not substitute a media token or manufacture one.
Direct recording calls do not update an already-open meeting session's local
recording state.

## Endpoints and base URL limitation

Use the normal base URL **`https://api.qriib.dev/api/v4`**. The recording client
replaces its trailing `/api/v4` with `/api/v5`, preserving any host prefix:

- `POST /api/v5/rooms/{roomId}/recordings/start`
- `POST /api/v5/rooms/{roomId}/recordings/stop`

The room ID is URL-encoded as a path component. Start sends
`{"tool_token":"<outer-tool-token>","layout":"speaker"}` (or `gallery`).
Stop sends only `{"tool_token":"<outer-tool-token>"}`.

**Known source limitation:** a base URL already ending in `/api/v5` is not
recognized and becomes `/api/v5/api/v5`. Use `/api/v4` for both
`QriibMeetClient` and `QriibRecordings`; do not switch the client's shared base
URL to V5. A bare host is also normalized, but `/api/v4` is the clearest choice.

## HMAC wire contract

The existing signing protocol is `DK-HMAC-V5-1`. Each request includes `key`
and `api-key` (both the project API key), `timestamp` (Unix seconds),
`Idempotency-Key` (a new UUID per command), and `hash-signature`.

The signature is base64 HMAC-SHA256, keyed by the project secret, over these
six UTF-8 values joined with newlines (no added trailing newline):

```text
DK-HMAC-V5-1
POST
/api/v5/rooms/{encodedRoomId}/recordings/start
{timestamp}
{idempotencyKey}
{exactRawJsonBody}
```

For stop, use the stop path. The target includes the query if present. The body
is sent as the exact string that was signed. The public signing helper is:

```dart
String signRecordingBody({
  required String secretKey,
  required String target,
  required String timestamp,
  required String idempotencyKey,
  required String rawBody,
}) => QriibRecordings.sign(
      secretKey: secretKey,
      method: 'POST',
      target: target,
      timestamp: timestamp,
      idempotencyKey: idempotencyKey,
      body: rawBody,
    );
```

`QriibRecordings.signatureVersion` exposes the version string. Calling `start`
or `stop` again generates a **new** idempotency key; there is no public parameter
for reusing one and no automatic retry policy here. Do not assume separate
invocations are deduplicated after an uncertain response. This V5 contract is
different from V4 room signatures (raw body for writes, path/query for reads).

HTTP/transport failures become `QriibApiException` with a nullable status and
raw response. Nested server errors can include the server code in `message`.
Use app-owned display text and sanitized diagnostics rather than exposing those
values verbatim. See [troubleshooting](troubleshooting.md).
