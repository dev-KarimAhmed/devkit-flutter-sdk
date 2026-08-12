# Qriib Meet Flutter SDK vs Zoom Video SDK: Gap Analysis

**Date:** 2026-08-10  
**Basis:** checked-out `qriib_meet` source, platform files, documentation, and test suite. Zoom comparisons are conceptual and reference the official [Flutter sessions](https://developers.zoom.us/docs/video-sdk/flutter/sessions/), [chat](https://developers.zoom.us/docs/video-sdk/flutter/chat/), [command channel](https://developers.zoom.us/docs/video-sdk/flutter/command-channel/), [webhooks](https://developers.zoom.us/docs/api/video-sdk/events/), and [raw-data](https://developers.zoom.us/docs/video-sdk/ios/raw-data/) documentation.

## Executive summary

Qriib Meet is currently a high-level Flutter meeting and REST-management SDK: it joins from a server-provided `finalLink`, owns camera/microphone and participant rendering, and exposes room, analytics, project, and recording-read APIs. The package vendors a substantially richer media engine, but its public API intentionally exposes only the initial meeting scope. Consequently, the largest gaps versus Zoom Video SDK are public collaboration/media-extensibility APIs, recording control/events, and verified non-mobile support. The current test suite validates request construction, signing, parser behavior, permissions, and API boundaries, but not a real media session or device-level flows.

## Comparison

| Capability | Qriib SDK status | Evidence (file/class) | Notes |
|---|---|---|---|
| Core video/audio session handling | **Implemented** | `QriibMeetings.join`; `_QriibKitMeetingSession.connect/leave/endForAll`; `QriibMeetingView`; `QriibRooms` | Qriib creates/starts room REST resources, joins using a `finalLink`, requests capture permission, connects media, renders participants, and can leave/end-for-all. This is conceptually comparable to Zoom’s join/leave/end-session lifecycle, although Qriib deliberately provides a higher-level, route-owning API. |
| Screen sharing | **Partially implemented (internal only)** | `lib/src/qriibkit/participant/local.dart` `setScreenShareEnabled`; public `lib/qriib_meet.dart` | The vendored engine can publish screen share, including iOS broadcast handling, but no public Qriib method, state, control, or renderer exposes it. Zoom exposes share controls to its SDK users; this is a real public-feature gap and an explicit initial-scope exclusion in `docs/superpowers/specs/2026-08-10-qriib-meet-embedded-qriibkit-design.md`. |
| In-call chat / messaging | **Partially implemented (internal only)** | `DataStreamParticipantMethods.sendText`; `types/data_stream.dart` `ChatMessage`; `QriibMeetingView` | Internal text-stream primitives exist, but the public facade exports neither them nor a chat UI/API. Zoom provides an in-session chat helper and message events; Qriib’s absence is deliberate initial scope, not an implemented user-facing feature. |
| Custom real-time data channel | **Partially implemented (internal only)** | `LocalParticipant.publishData`; `DataStreamRoomMethods`; `lib/qriib_meet.dart` | The embedded engine supports reliable/lossy packets and text/byte streams, but a host app cannot use them through the documented Qriib public API. Zoom’s command channel is the conceptual equivalent; this is a public API gap. |
| Recording lifecycle, URLs, metadata | **Partially implemented** | `QriibRecordings.getRecord/getRecordingLink/getRecords` | Qriib signs and sends three read requests and returns server maps; it has no start/stop/pause/resume recording operation, typed recording models, or download handling. Zoom supports recording controls plus recording/session retrieval, so lifecycle control is a real gap. |
| Server-side management APIs | **Implemented (current scope)** | `QriibMeetClient`; `QriibRooms`; `QriibAnalytics`; `QriibProjects`; `QriibRecordings` | Room, analytics, project, and recording-read resource facades share a client-owned transport. Zoom has a broader Video SDK REST surface; the difference is primarily breadth, not absence of a management layer. |
| Webhooks or event callbacks | **Partially implemented** | `QriibMeetings.join` `onDisconnected`; `QriibMeetingSession.states`; `QriibProjects.updateProject(webhookUrl: ...)` | Qriib exposes one terminal callback and a meeting-state stream, but no public server-webhook resource, event schemas, or recording-ready callback. Zoom offers richer client events and server webhooks; the server-observability portion is a gap. |
| Raw media access | **Not implemented (public SDK)** | Public `lib/qriib_meet.dart`; `QriibVideoTrackHandle`; private native `AudioRenderer` / `QriibMeetMediaPlugin` | Qriib intentionally exposes only an opaque video handle for its own renderer; no supported public raw audio/video-buffer API exists. Zoom Video SDK’s Flutter wrapper advertises raw audio/video access, making this a significant extensibility gap if advanced processing is a requirement. |
| Authentication / authorization | **Implemented** | `QriibRequestSigner.sign`; `QriibApiTransport.request`; `FinalLinkParser.parseForTool` | REST calls use API key plus HMAC-SHA256 over request target/body; meeting media uses a token parsed from a server-issued `finalLink`. Zoom joins with an SDK JWT; Qriib’s split is a deliberate architecture, though the parser decodes the outer JWT payload locally and does not show local signature verification. |
| Error handling and retry | **Partially implemented** | `QriibApiException` subclasses; `QriibMeetException`; `QriibApiTransport._apiError`; `_QriibKitMeetingSession.connect` | HTTP status groups map to neutral exceptions with status/response, and local media errors become actionable messages. The transport has no retry policy; engine reconnection exists internally but is not surfaced as a rich public retry/event contract, unlike Zoom’s event-driven model. |
| Platform coverage | **Partially implemented** | `pubspec.yaml` plugin declaration; `android/`; `ios/`; `qriibkit/support/platform*.dart` | Android and iOS are the only explicitly registered plugin platforms. Internal conditional code recognizes web and desktop, but no public support declaration, platform CI evidence, or tests establish them as supported; Zoom Flutter is likewise an Android/iOS wrapper. |
| Test coverage | **Partially implemented** | `test/http/*`, `test/{rooms,projects,analytics,recordings}/*`, `test/meetings/*`, `test/public_api_boundary_test.dart` | The checked-out suite passes and asserts signing, endpoint paths/payloads, exceptions, parser fallback, permission requests, and private-engine boundaries. It does not exercise a real join, remote media, screen sharing, chat/data streams, recording lifecycle, webhooks, raw media, or web/desktop integration. |

## Key Gaps

1. **No public collaboration API** — screen sharing, chat, and custom data are present only in private engine code, preventing host-app use.
2. **Recording lifecycle and eventing** — recording lookup exists, but there are no recording controls, typed models, or ready/completed notifications.
3. **No raw-media extension point** — applications cannot build media processors, custom capture, transcription, or AR-style effects through Qriib’s supported API.
4. **Limited lifecycle observability** — public consumers receive a state stream and terminal callback, not structured participant, connection, or server event callbacks.
5. **Verification breadth** — request-level tests are solid, but device/media integration and non-mobile support are unverified.

## Deliberate Scope Differences

- Qriib is designed as an embedded, Qriib-owned meeting experience: `finalLink` enters the facade, while tokens and media-engine types remain private. Zoom exposes a lower-level session SDK intended for host-controlled experiences.
- The current public meeting scope is intentionally camera, microphone, participant display, leave, and end-for-all; the embedded-QriibKit design explicitly excludes chat, polls, whiteboard, and livestreaming.
- Android and iOS are the declared product targets. Internal cross-platform engine branches are not equivalent to a published platform-support commitment.
- Qriib’s REST credentials use API-key/HMAC signing and meeting access comes from a server-issued link; this is a different trust boundary from Zoom’s SDK-JWT join model.

## Recommended Next Steps

1. Define and test Qriib-neutral public APIs for screen sharing and reliable/lossy participant data; add chat only if it is a product requirement.
2. Add recording lifecycle controls, typed recording results, and documented server-webhook/event contracts before positioning the SDK for managed-session workflows.
3. Expand `QriibMeetingSession` lifecycle events and expose reconnection/participant changes without leaking engine types; add widget and device integration tests.
4. Publish an explicit platform support matrix and CI builds for every supported target; either validate web/desktop or state that they are unsupported.
5. Treat raw-media access as a separate, security/performance-reviewed extension tier rather than exposing private native channels directly.
