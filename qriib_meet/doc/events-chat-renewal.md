# Events, chat and token renewal (1.0.0)

Import `package:qriib_wiisaal/qriib_wiisaal.dart`. Configure service URLs from your
deployment. Chat and polls use separate backend-issued tokens; a media token
or tool token must not be substituted for either. Obtain service tokens through
your authenticated application backend. The SDK does not embed service signing
secrets or call privileged `/auth/token` APIs from the device.

If your service-issued `final_link` already contains `chat_token` in its outer
JWT payload, configure its trusted chat endpoint to use that credential directly:

```dart
configuration: QriibMeetingConfiguration(
  trustedChatServiceEndpoint: Uri.parse('https://your-chat-service.example'),
  trustedToolTokenRenewalEndpoint: Uri.parse('wss://your-tool-service.example/ws'),
)
```

The SDK decodes `chat_token` from `final_link?token=...`; it never sends the
media token or tool token to chat. The service authenticates the supplied token.
Endpoints come from application configuration, never JWT claims. If the link has
no chat token, media still joins and the SDK emits `chat/unavailable`. Explicit
`chat: QriibServiceConfiguration(...)` takes precedence when you need your own
token provider. Socket.IO chat token renewal remains automatic.

```dart
await QriibMeetings().join(
  context: context,
  finalLink: finalLink,
  configuration: QriibMeetingConfiguration(
    trustedToolTokenRenewalEndpoint: Uri.parse('wss://tool.example/socket'),
    chat: QriibServiceConfiguration(
      serviceUrl: Uri.parse('https://chat.example'),
      tokenProvider: () => backend.fetchChatToken(),
    ),
    polls: QriibServiceConfiguration(
      serviceUrl: Uri.parse('https://polls.example'),
      tokenProvider: () => backend.fetchPollToken(),
    ),
    onEvent: (event) {
      // Names/status only: message and participant data can be private.
      debugPrint('${event.channel.name}: ${event.name}');
      if (event is QriibToolMessageEvent &&
          event.type == QriibToolMessageType.reclaimHost) {
        // Refresh your application role UI from server-authorized state.
      }
    },
    onSessionReady: (session) {
      final services = session as QriibMeetingServices;
      // services.events is a broadcast stream of subsequent events.
      // services.chat and services.polls exist when configured, but may still
      // be connecting. Wait for their connect events before sending.
    },
  ),
);
```

`backend` above is your own authenticated API client. URLs are placeholders.
All services are optional. Failure to connect chat or polls is reported as an
event and does not end the media meeting. `onEvent` is installed before media
connection, so it includes initial connection and track-publication events.
`onSessionReady` runs after the media session is ready. Application callback
exceptions do not break transport cleanup. Custom engine implementations are
responsible for their own media event integration.

## Event coverage

The reference is the current `vconnct-meeting-tool` implementation: its
`meet_datamessage.proto`, chat v2/poll Socket.IO sources and media listeners.
Old commented-out service implementations are not a second active protocol.

| Channel | Events |
| --- | --- |
| `media` | RoomConnectedEvent, RoomReconnectingEvent, RoomAttemptReconnectEvent, RoomReconnectedEvent, RoomDisconnectedEvent, RoomMetadataChangedEvent, RoomRecordingStatusChanged |
| `media` | ParticipantConnectedEvent, ParticipantDisconnectedEvent, ParticipantMetadataUpdatedEvent, ParticipantNameUpdatedEvent, ParticipantAttributesChanged, ParticipantStateUpdatedEvent, ParticipantConnectionQualityUpdatedEvent, ParticipantPermissionsUpdatedEvent, ActiveSpeakersChangedEvent, SpeakingChangedEvent |
| `media` | TrackPublishedEvent, TrackUnpublishedEvent, LocalTrackPublishedEvent, LocalTrackUnpublishedEvent, LocalTrackSubscribedEvent, TrackSubscribedEvent, TrackUnsubscribedEvent, TrackSubscriptionExceptionEvent, TrackMutedEvent, TrackUnmutedEvent, TrackStreamStateUpdatedEvent, TrackSubscriptionPermissionChangedEvent |
| `media` | DataReceivedEvent, TranscriptionEvent, AudioPlaybackStatusChanged, AudioSenderStatsEvent, VideoSenderStatsEvent, AudioReceiverStatsEvent, VideoReceiverStatsEvent, AudioVisualizerEvent, TrackProcessorUpdateEvent, PreConnectAudioBufferStartedEvent, PreConnectAudioBufferStoppedEvent |
| `chat` | initial-messages, participants-list, user-joined, user-left, new-message, token-renewed, error |
| `polls` | polls, new-poll, new-answer, poll, poll-ended, poll-published, poll-deleted, token-renewed, error |
| `chat` / `polls` | connect, disconnect, close, connect_error, reconnect, reconnect_attempt, reconnect_error, reconnect_failed, ping, pong; SDK invalid-payload / renewal-failed |
| `renewal` | connecting, connected, reconnecting, requested, renewed, failed, invalid-payload, unavailable |

Media events use the reference names with immutable `data` maps. Participant
snapshots include `id`, `sid`, `name`, `isLocal`, `metadata`; publication snapshots
include `sid`, `name`, `source`, `muted`. Extra event fields retain their source
names, e.g. `reason`, `attempt`, `metadata`, `activeRecording`, `segments`,
`connectionQuality`. DataReceivedEvent contains copied `data` bytes and `topic`.
Track statistics contain `currentBitrate` and a `stats` snapshot; video senders
also contain `bitrateForLayers`. Platform-dependent events are emitted only
when the underlying media engine produces them. `connectionFailed` is the
SDK's sanitized media connection failure event.

All tool messages are `QriibToolMessageEvent`, with `typeCode`, nullable `type`,
`id`, `fromUserId`, `toUserId` and `message`. JSON and double-encoded JSON bodies
are preserved verbatim; applications parse the feature payload they support.
Unknown numeric types are preserved with `type == null` and name `unknown`.
The client drops reserved codes 9, 22, 23 and 25. When persisting a known
event type, use `wireValue`; it remains stable across changes to the enum.

| Wire value | QriibToolMessageType |
| --- | --- |
| 0–6 | raiseHand, lowerHand, otherUserLowerHand, fileUpload, info, alert, sendChatMessages |
| 7–13 | renewToken, updateLockSettings, reserved, userVisibilityChange, externalMediaPlayer, pollCreated, newPollResponse |
| 14–20 | pollClosed, joinBreakoutRoom, speechSubtitleText, speechToken, updateRoomMetadata, chat, sceneUpdate |
| 21–27 | pointerUpdate, reserved, reserved, pageChange, reserved, analyticsData, reclaimHost |

The tool connection also supports
`services.sendToolMessage(QriibToolMessageType.raiseHand, jsonEncode(payload))`
and optional `sendTo` recipient IDs. Server authorization still applies.
Polls, external media, subtitles and breakout notifications do not
automatically render those features. Build feature-specific UI from events;
the SDK's built-in additional UI is chat. No speech credential body is exposed.

## Chat

`services.chat` exposes `state`, `events`, `sendMessage`, `uploadAttachment`,
`renewToken`. It may also be created independently as `QriibChatClient` and
connected with `await client.connect()`. This starts the connection; readiness
is `client.state.value.connected`. Dispose independent clients when done.

```dart
chat.sendMessage(content: 'Hello everyone');
chat.sendMessage(content: 'Private reply', targetId: participantId);
final attachment = await chat.uploadAttachment(
  filename: 'notes.txt', mimeType: 'text/plain', bytes: fileBytes,
);
chat.sendMessage(attachments: [attachment]);
```

History merges public/private conversations with live events by message ID.
`sendMessage` submits a request; only a server `new-message` confirms delivery.
Offline sends fail instead of being silently queued. `state.messages` contains
all conversations supplied to this user by the server. The built-in chat view
filters the selected public/private conversation. The server enforces privacy.

The default meeting toolbar shows Chat when configured. `showChatControl: false`
hides it. `QriibChatView` is also public for custom layouts. Labels are localized
through `QriibMeetingTexts`. `chatAttachmentPicker` is an optional callback that
picks a file using your app's file picker, calls `client.uploadAttachment` and
returns the attachment (or null on cancellation). The default meeting supplies
a picker when advanced chat is enabled. Received images have previews and a
gallery; attachment actions open/share/copy links or save images after an
explicit tap and any required photo-library permission. A standalone
`QriibChatView` can use `QriibChatAttachmentView` in its attachment builder.

Uploads POST `{filename, mimeType, fileSize}` to `/upload/presigned-url` with
the latest chat bearer token, then PUT bytes to the returned HTTPS storage URL.
The storage request carries no chat authorization header. Service deployment
limits still apply. In-progress uploads are cancelled on disposal.

## Renewal and lifecycle

The tool endpoint must use WSS without user info, query or fragment. The final
link must contain its full JWT and `tool_token`; the connected media room
supplies room/user IDs and SIDs. Missing prerequisites emit `unavailable`.
Renewal runs every minute independently of recording. It sends the reference
binary DataMessageReq (frame 3, type 7), accepts renewed full JWTs containing
a nonempty `tool_token`, and uses the new credentials for subsequent renewal,
reconnections and recording requests. It does not retry recording commands.
`services.renewToken()` triggers a request while the tool socket is connected.
The media engine separately handles its own signaling-token refresh.

Tool connections time out after 15 seconds and retry with 1–64 second backoff.
Late connection completions close their sockets. A successful response emits
`renewed` even when the token value is unchanged. Tool renewal and speech token
bodies are omitted from generic events. Chat/poll `token-renewed` also omits
its token, while updating reconnect authentication and chat upload credentials.
Chat and poll clients send `renew-token` every minute by default; configure
`renewalInterval` when required by your backend. Socket errors omit raw payloads
because they can include credentials. Server service errors are observable as
`error`, and malformed data as `invalid-payload`.

Leaving the meeting or a server disconnect closes owned chat/poll/tool sockets,
cancels renewal and recording timers, and releases media. OS suspension and
network/server failure can delay renewal. Automated tests verify protocol
fixtures, transport/lifecycle behavior and UI; validate with your deployed
services and physical Android/iOS devices before production rollout.

## Default attachment and tool panels

The default meeting now supplies a file picker, image gallery and attachment
actions. `chatAttachmentPicker` still overrides selection, and the standalone
chat view retains its message/attachment/composer builders. See
[meeting tools](meeting-tools.md) for moderation, captions, livestream, shared
content, saved settings and native call integration. Commands use the existing
tool connection and follow server metadata rather than optimistic role or
admission changes.
