# qriib_meet design

## Goal

Create a publishable Flutter package named `qriib_meet` that gives a consumer
two neutral capabilities:

- `rooms` for the existing V.cloud room REST operations.
- `meetings` for joining a room from a REST-provided `finalLink`.

The first release supports only a participant's camera, microphone, and the
participant view. Chat, polls, whiteboard, livestream, recordings, and other
meeting-tool features are out of scope.

## Package and dependency boundary

`qriib_meet` is one Flutter package. It depends on the lightweight hosted
`vcloud` SDK for room REST calls. It must not depend on `meet_tool` or any
other sibling package through `path:` or a private Git dependency.

The media implementation lives under `lib/src/engine/` inside `qriib_meet`.
It is implementation source, not a separately consumable Dart package. This
keeps media dependencies separate from `vcloud`, while allowing a published
`qriib_meet` package to resolve without a local checkout.

The outer link contains meeting credentials but not the signaling endpoint.
The engine owns a private production endpoint default and exposes neither that
endpoint nor any server credential through the public API. No API key or API
secret is included in the package.

This is API-surface concealment, not binary concealment: consumers do not see
media-vendor names, tokens, or vendor types in `qriib_meet` imports, public
types, API documentation, or autocomplete. The internal source remains Dart
source until a future native-binary distribution tier is introduced.

## Public API

The public entry point is `QriibMeetClient`:

```dart
final qriib = QriibMeetClient(vcloudClient);

final room = await qriib.rooms.createQuickVideoRoom(
  projectId: 'project-id',
  clientRoomId: 'client-room-id',
  metadata: const V4RoomMetadata(roomTitle: 'Daily meeting'),
);
await qriib.meetings.join(
  context: context,
  finalLink: room.finalLink!,
);
```

`QriibMeetClient.rooms` is a thin, project-scoped facade over the current
`VCloudClient.rooms` capability. It exposes the existing room operations and
uses the existing V.cloud request and response models. It does not duplicate
HTTP signing, credential handling, endpoint paths, or room models.

`QriibMeetClient.meetings` is a Flutter-only launch facade. Its `join` method
takes `BuildContext`, `finalLink`, optional display name and image, and
optional lifecycle callbacks. It returns when the pushed meeting route is
dismissed. No method accepts a tool token, media token, chat token, server URL,
or media-vendor type.

## Internal meeting flow

1. `meetings.join` hands `finalLink` to the internal engine.
2. The engine obtains the `token` query value and decodes the outer JWT.
3. It reads the required internal meeting credentials from the payload without
   exposing them to the caller.
4. It rejects missing, malformed, or expired meeting credentials before a
   session is opened.
5. It pushes a full-screen meeting route that requests camera and microphone
   access, joins the media session, renders the local camera and remote
   participants, and provides microphone/camera controls.
6. Leaving the route or a disconnect invokes the caller callback when supplied;
   otherwise the route is closed normally.

The first UI intentionally excludes all non-media collaboration features.

## Errors and lifecycle

Public errors are neutral `QriibMeetException` values. Their messages must not
include a raw `finalLink`, JWT, decoded payload, or media-provider name.

`join` reports invalid or expired meeting links through that exception. It
reports permission denial and session connection/disconnection through
documented neutral callbacks or exceptions as appropriate. A consumer remains
responsible for obtaining a fresh `finalLink` from `rooms`; the engine never
refreshes a room link itself.

## Testing and verification

Tests will cover:

- room facade delegation to `VCloudClient.rooms` without changing requests;
- extraction and expiry validation of an opaque `finalLink` without logging
  credential values;
- meeting-route launch and return behavior with a fake engine/session;
- local camera/microphone control state and participant rendering at the widget
  boundary.

The package must pass `flutter test` and `flutter analyze`. Its public exports,
README, and examples must not expose media-vendor-specific names or tokens.
