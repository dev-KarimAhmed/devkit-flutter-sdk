# Qriib Meet Flutter SDK — Developer Guide

### Version 0.2.1

This release keeps the published `qriib_meet` package name and public import.
Update the dependency to `qriib_meet: ^0.2.1` and run `flutter pub get`.
Public Dart names such as `QriibMeetClient` and `QriibMeetings` are unchanged.
The integration corrections below apply to this release.

**Package:** `qriib_meet`

**Public import:** `package:qriib_meet/qriib_meet.dart`

**Supported package targets:** Android and iOS Flutter applications

`qriib_meet` is the Flutter SDK for creating and managing Qriib rooms and for
opening Qriib's embedded audio/video meeting view. One package owns both the
Qriib V4 REST client and the meeting experience; an application should not
import a second Qriib room, meeting, or media package.

The public API is intentionally Qriib-named. The package keeps its media
engine, meeting tokens, and native media plumbing internal. Your app supplies
a fresh server-issued `final_link` to open a meeting; it does not decode or
construct meeting tokens itself.

## Contents

1. [What the package provides](#what-the-package-provides)
2. [Install and initialize](#install-and-initialize)
3. [Credentials and security](#credentials-and-security)
4. [Room APIs](#room-apis)
5. [Opening a meeting](#opening-a-meeting)
6. [Meeting UI and lifecycle](#meeting-ui-and-lifecycle)
7. [Customizing the meeting UI](#customizing-the-meeting-ui)
8. [Management APIs](#management-apis)
9. [Errors and logging](#errors-and-logging)
10. [Platform setup](#platform-setup)
11. [Test application and verification](#test-application-and-verification)
12. [Current scope and limitations](#current-scope-and-limitations)

## What the package provides

### Fresh-link-only integration (recommended for client apps)

Use `QriibMeetings()` directly when a trusted backend supplies a fresh,
user-specific `final_link`. No management API key or project secret is needed:

```dart
import 'package:qriib_meet/qriib_meet.dart';

final meetings = QriibMeetings();
await meetings.join(
  context: context,
  finalLink: freshFinalLinkFromBackend,
  audioOnly: false, // Set true for an audio-only room.
);
```

Keep room creation, management signing, and long-lived credentials on a trusted
backend wherever possible. This standalone facade can join and leave, but
cannot perform the built-in project-signed end-for-all request.

For management integrations, create a `QriibMeetClient` once, then use its
resource properties:

| Resource | Purpose | Credential scope |
| --- | --- | --- |
| `client.rooms` | Create, schedule, start, join, inspect, invite to, and end rooms | Project |
| `client.meetings` / `QriibMeetings()` | Connect and push the embedded meeting route from a fresh `finalLink` | Joining requires only `finalLink`; built-in end-for-all requires project credentials |
| `client.analytics` | Read analytics for one room | Project |
| `client.recordings` | Read recording payloads and recording-link payloads | Project |
| `client.projects` | Create, read, update, and activate/deactivate projects | Organization |

All current REST resource methods return `Future<Map<String, dynamic>>`.
This preserves the service response exactly because the response schemas are
not yet represented as typed Dart models. Read and validate only the fields
your feature needs, such as `room_id` and `final_link`.

```dart
import 'package:qriib_meet/qriib_meet.dart';
```

Do not import files below `package:qriib_meet/src/...`; they are implementation
details and can change without a public API guarantee.

## Install and initialize

Add the hosted package to the consuming Flutter app:

```yaml
dependencies:
  flutter:
    sdk: flutter
  qriib_meet: ^0.2.1
```

Then run:

```bash
flutter pub get
```

Create a project-scoped client for applications that create rooms, join rooms,
open meetings, read analytics, or read recordings:

```dart
late final QriibMeetClient qriib;

@override
void initState() {
  super.initState();
  qriib = QriibMeetClient.withProjectCredentials(
    apiKey: 'YOUR_PROJECT_API_KEY',
    secretKey: 'YOUR_PROJECT_SECRET_KEY',
    baseUrl: 'https://api.qriib.dev',
    enableNetworkLogging: false,
  );
}

@override
void dispose() {
  qriib.close();
  super.dispose();
}
```

`baseUrl` is optional. When omitted, the SDK uses
`https://api.qriib.dev/api/v4`; when a host-only URL such as
`https://api.qriib.dev` is supplied, the transport adds `/api/v4` itself.

For project-management operations, provide both credential scopes:

```dart
final qriib = QriibMeetClient.withCredentials(
  organization: const QriibOrganizationCredentials(
    apiKey: 'YOUR_ORGANIZATION_API_KEY',
    secretKey: 'YOUR_ORGANIZATION_SECRET_KEY',
  ),
  project: const QriibProjectCredentials(
    apiKey: 'YOUR_PROJECT_API_KEY',
    secretKey: 'YOUR_PROJECT_SECRET_KEY',
  ),
  enableNetworkLogging: false,
);
```

Call `close()` when the owning service, provider, or widget is disposed. It
releases the SDK-owned Dio client.

## Credentials and security

The client applies headers and signatures itself. Do not create a parallel Dio
client, manually add `key` or `hash-signature`, or sign requests again.

- Project and organization REST calls use the relevant `apiKey` and
  `secretKey`.
- The transport signs GET/DELETE requests using the request target, including
  its query string. It signs POST/PUT requests using the exact JSON body.
- The resulting HMAC-SHA256 value is sent in the `hash-signature` header when
  the endpoint is signed.
- A meeting uses the complete, fresh `final_link` returned by the room API.
  Do not pass just a room ID, invitation URL, decoded token, or one nested
  token to `meetings.join`.

Never commit organization/project secrets or a `final_link` to source control.
For a production consumer app, obtain fresh participant-specific room links
from a trusted backend and keep management signing there. Environment variables,
obfuscation, and build-time injection do not protect secrets shipped in a client.
The Flutter client cannot keep a secret from an untrusted application user.
The shipped whiteboard includes client-side signing and API-key defaults; these
values are visible to the client, not server-only secrets. Internal Dart source
and public facade boundaries do not change that security property.

## Room APIs

`client.rooms` is project-scoped. These are the public methods and their
request shapes.

### Shared models

```dart
const metadata = QriibRoomMetadata(
  roomTitle: 'Daily support call',
  welcomeMessage: 'Welcome to the room',
  roomDuration: 60,
);

const attendee = QriibUserInfo(
  name: 'Ada',
  role: 'attendee',
  isAdmin: false,
  isHidden: false,
);
```

`QriibRoomMetadata.toJson()` sends `room_title`, optional
`welcome_message`, and places optional `roomDuration` at
`room_features.room_duration`. `QriibUserInfo.toJson()` sends `name`, optional
`is_admin`/`is_hidden`, and places an optional role at
`user_metadata.role`.

### Create an immediate room

Use a unique `clientRoomId` within the project. A domain identifier such as an
appointment, order, or support-ticket ID is a suitable choice.

```dart
final response = await qriib.rooms.createQuickVideoRoom(
  projectId: 'PROJECT_ID',
  clientRoomId: 'support-appointment-123',
  metadata: metadata,
  name: 'Support call',
  moderatorId: 'MODERATOR_ID',
  maxParticipants: 20,
  emptyTimeout: 1000,
);
```

For an audio-only immediate room, call the same shape with
`createQuickAudioRoom`, and explicitly select audio-only mode when opening
its fresh link. The meeting facade does not infer audio-only mode from the REST
method or the link:

```dart
final audioResponse = await qriib.rooms.createQuickAudioRoom(
  projectId: 'PROJECT_ID',
  clientRoomId: newClientRoomId(),
  metadata: const QriibRoomMetadata(roomTitle: 'Audio support'),
);
await openMeetingFromResponse(
  context: context,
  qriib: qriib,
  response: audioResponse,
  audioOnly: true,
);
```

Both creation methods accept:

| Parameter | Required | Notes |
| --- | --- | --- |
| `projectId` | Yes | Qriib project identifier. |
| `clientRoomId` | Yes | Unique client-owned ID in that project. |
| `metadata` | Yes | `QriibRoomMetadata`. |
| `name` | No | Room name. |
| `moderatorId` | No | Moderator identifier. |
| `maxParticipants` | No | Sent unchanged; use the type expected by your API contract. |
| `emptyTimeout` | No | Sent unchanged; use the type expected by your API contract. |

### Join an existing room

`joinRoom` returns the service response for one participant. Its usual purpose
is to obtain that participant's fresh `final_link`.

```dart
final response = await qriib.rooms.joinRoom(
  roomId: 'ROOM_ID',
  userInfo: const QriibUserInfo(
    name: 'Ada',
    role: 'attendee',
    isAdmin: false,
    isHidden: false,
  ),
);
```

### Create and start a scheduled room

Creating a scheduled room and opening a meeting are separate actions. Use a
string accepted by the API for `startAt` (for example `2026-12-31T18:30`).

```dart
final scheduled = await qriib.rooms.createScheduledVideoRoom(
  projectId: 'PROJECT_ID',
  clientRoomId: 'review-2026-12-31',
  startAt: '2026-12-31T18:30',
  metadata: const QriibRoomMetadata(roomTitle: 'Scheduled review'),
  maxParticipants: 20,
  emptyTimeout: 1000,
);

final roomId = roomIdFromResponse(scheduled);
if (roomId == null) {
  throw const QriibMeetException('The room response has no room ID.');
}
final started = await qriib.rooms.startScheduledRoom(
  roomId,
  name: 'Scheduled review',
);
```

For a scheduled audio room, explicitly carry `audioOnly: true` through to
meeting entry, whether the fresh link comes from starting or joining the room:

```dart
final scheduledAudio = await qriib.rooms.createScheduledAudioRoom(
  projectId: 'PROJECT_ID',
  clientRoomId: newClientRoomId(),
  startAt: '2026-12-31T18:30',
  metadata: const QriibRoomMetadata(roomTitle: 'Audio review'),
);
final audioRoomId = roomIdFromResponse(scheduledAudio);
if (audioRoomId == null) {
  throw const QriibMeetException('The room response has no room ID.');
}
final startedAudio = await qriib.rooms.startScheduledRoom(audioRoomId);
final audioEntry = finalLinkFromResponse(startedAudio) != null
    ? startedAudio
    : await qriib.rooms.joinRoom(
        roomId: audioRoomId,
        userInfo: const QriibUserInfo(name: 'Karim', role: 'attendee'),
      );
await openMeetingFromResponse(
  context: context,
  qriib: qriib,
  response: audioEntry,
  roomId: audioRoomId,
  audioOnly: true,
);
```

Use the same start-or-join fallback for a scheduled video room, with
`audioOnly: false`. Scheduling alone is not meeting entry.

### Other room operations

| Method | Endpoint purpose | Example |
| --- | --- | --- |
| `createInvitationLink(roomId:, role:)` | Creates an invitation link for `host`, `moderator`, or `attendee` | `await qriib.rooms.createInvitationLink(roomId: id, role: QriibInvitationRole.attendee);` |
| `endRoom(roomId)` | Ends a room through the REST API | `await qriib.rooms.endRoom(id);` |
| `getRoomStatus(roomId)` | Reads one room's status | `await qriib.rooms.getRoomStatus(id);` |
| `getActiveRoomInfo(roomId)` | Reads active information for one room | `await qriib.rooms.getActiveRoomInfo(id);` |
| `getActiveRoomsInfo()` | Reads active-room information | `await qriib.rooms.getActiveRoomsInfo();` |
| `fetchPastRooms(...)` | Lists project room history with optional IDs/pagination/order | See below. |

```dart
final pastRooms = await qriib.rooms.fetchPastRooms(
  projectId: 'PROJECT_ID',
  from: 0,
  limit: 10,
  orderBy: QriibPastRoomsOrder.desc,
);
```

`fetchPastRooms` also accepts optional `roomIds`. The SDK serializes
`QriibPastRoomsOrder.asc`/`desc` as the uppercase `ASC`/`DESC` request value.

## Opening a meeting

The main integration pattern is:

```text
create/start/join room -> receive final_link -> meetings.join -> embedded route
```

Use the exported `finalLinkFromResponse` for either a `data`-wrapped or
top-level response. It selects `data` when that value is a map, otherwise the
response itself, and returns a trimmed nonempty string or `null`. The
application-local room-ID helper below uses the same envelope rule; it is not
an SDK export. Preserve a known API room ID when a later response omits it.

```dart
String? roomIdFromResponse(Map<String, dynamic> response) {
  final payload = response['data'] is Map
      ? Map<String, dynamic>.from(response['data'] as Map)
      : response;
  final roomId = payload['room_id']?.toString().trim();
  return roomId == null || roomId.isEmpty ? null : roomId;
}

Future<void> openMeetingFromResponse({
  required BuildContext context,
  required QriibMeetClient qriib,
  required Map<String, dynamic> response,
  String? roomId,
  bool audioOnly = false,
  String? userName,
}) async {
  final finalLink = finalLinkFromResponse(response);
  if (finalLink == null) {
    throw const QriibMeetException('The room response has no meeting link.');
  }
  if (!context.mounted) return;
  final knownRoomId = roomId?.trim();

  await qriib.meetings.join(
    context: context,
    finalLink: finalLink,
    roomId: roomIdFromResponse(response) ??
        (knownRoomId == null || knownRoomId.isEmpty ? null : knownRoomId),
    audioOnly: audioOnly,
    userName: userName,
    onDisconnected: () {
      // Refresh application state after the meeting route closes.
    },
  );
}
```

`QriibMeetings.join` has this public shape:

```dart
Future<void> join({
  required BuildContext context,
  required String finalLink,
  String? roomId,
  String? userName,
  String? userImage,
  String? mediaServerUrl,
  bool audioOnly = false,
  bool? initialWhiteboardOpen,
  QriibMeetingUiConfig? ui,
  VoidCallback? onDisconnected,
  ValueChanged<QriibToolRenewalStatus>? onToolRenewalStatusChanged,
  ValueChanged<QriibMeetingEvent>? onEvent,
})
```

| Parameter | Meaning |
| --- | --- |
| `context` | Flutter context used to push the full-screen meeting route. |
| `finalLink` | Required complete, fresh link from the room API. |
| `roomId` | Enables the **End for everyone** action in the supplied meeting view. |
| `userName`, `userImage` | Accepted by the signature but currently unused; they do not override participant identity or the built-in whiteboard name. The link remains the source of media authorization. |
| `audioOnly` | Defaults to `false`; explicitly set `true` for quick and scheduled audio-room entry. |
| `initialWhiteboardOpen` | Explicit open-on-entry override; `false` is an override too, not an omitted value. |
| `mediaServerUrl` | Optional Qriib-provided staging/self-hosted media endpoint override. Do not use it for secrets. |
| `ui` | Optional colors, labels, icons, and widget builders for the meeting experience. |
| `onDisconnected` | Called after the pushed route returns. |
| `onToolRenewalStatusChanged` | Renewal status transitions observed by the meeting view. |
| `onEvent` | Typed meeting notifications, including connection/reconnection, disconnect reason, participants, tracks, data, recording, and tool events. |

The SDK reads the `token` query value inside `finalLink`, extracts the internal
media credential, requests camera/microphone access (microphone only in audio-only
mode), connects the private media session and enables permitted initial media,
then pushes `QriibMeetingView`. There is no shipped camera-preview/pre-join route
before connection. It closes the route after leave or
end-for-all. If the context is disposed before navigation, it returns without
pushing a route.

## Meeting UI and lifecycle

The current embedded view provides:

- Local camera and microphone permission requests and toggles.
- Local and remote participant display in an adaptive grid.
- A participant list panel.
- A leave confirmation dialog.
- A collaborative whiteboard with open/close/toggle meeting actions.
- **End for everyone** through the project-signed room API. Pass a normalized,
  nonempty `roomId`; the helper above converts empty IDs to `null`. The actual
  current view guard (including `canEndForAll`) checks only `roomId != null`,
  not emptiness or moderator status. Visibility is not authorization: execution
  requires project credentials and server authorization. Standalone
  `QriibMeetings()` has no management transport and cannot perform this request.

The view is route-owned by the package. Hardware/media cleanup occurs when the
user leaves, and the `onDisconnected` callback is invoked after the pushed
route returns.

### Observe meeting events

Use `join(onEvent: (event) { ... })` to observe events from connection startup
through cleanup, including actual network disconnection before the route closes.
`QriibParticipantPresenceEvent` reports remote arrivals/departures after joining;
`QriibParticipantTrackEvent` reports local and remote publication and mute
changes. `QriibMeetingDataEvent` carries received data bytes, sender, and topic.

Tool events require a trusted WSS endpoint, configured through the client's
`toolRenewalWebSocketUrl` or standalone
`QriibMeetings.withToolWebSocket(url: trustedWebSocketUrl)`. These include
`QriibToolTokenRenewedEvent` for every accepted renewal, shared-media commands,
host-reclaim notifications, and generic non-credential tool messages. The app
handles shared-player commands and host notification UI. These events do not
automatically add a player, chat, or poll interface. Local tests cover protocol
handling; live server compatibility still requires integration validation.

See the [complete event reference and example](../qriib_meet/README.md#meeting-events).

### Use the session only when you host the view yourself

`QriibMeetingSession` is exported for integrations that provide
`QriibMeetingView` themselves. It exposes an immutable `state`, a `states`
stream, camera/microphone toggles, `leave()`, and `endForAll(roomId: ...)`.
It intentionally does not expose a media-engine room, participant tracks, or
raw media buffers.

Sessions may additionally implement `QriibMeetingEventSession` to expose a
broadcast `events` stream. It contains future notifications only and closes on
leave. Existing custom sessions are not required to implement this capability.

```dart
StreamBuilder<QriibMeetingState>(
  stream: session.states,
  initialData: session.state,
  builder: (context, snapshot) {
    final state = snapshot.requireData;
    return Text('${state.participants.length} participants');
  },
)
```

For ordinary application integrations, call `meetings.join` rather than
constructing a session. The factory that connects a private session is not part
of the exported public API.

## Customizing the meeting UI

Pass `QriibMeetingUiConfig` to `meetings.join` to brand or replace parts of the
meeting view. When `ui` is omitted, the package renders its default meeting
experience unchanged. Customization is Flutter-widget based: your application
controls the appearance, while the SDK retains ownership of media permission,
connection, session cleanup, and route cleanup.

### Recommended: data-only style overrides

Use `style` when you want to keep Qriib's meeting behavior and layout but
change its branding. It is the simplest way to customize the screen shown in
the meeting: no private media types, tokens, or session objects are exposed.

```dart
final ui = QriibMeetingUiConfig(
  style: QriibMeetingStyle(
    backgroundColor: const Color(0xff0B1020),
    surfaceColor: const Color(0xff16213A),
    accentColor: const Color(0xff6750A4),
    dangerColor: const Color(0xffD92D20),
    appBar: const QriibMeetingAppBarStyle(
      title: 'Support room',
      backIcon: Icons.close_rounded,
      backTooltip: 'Leave support room',
    ),
    controls: QriibMeetingControlsStyle(
      microphone: QriibMeetingControlStyle(
        enabledIcon: Icons.mic_none_rounded,
        disabledIcon: Icons.mic_off_rounded,
        buttonStyle: IconButton.styleFrom(
          shape: const StadiumBorder(),
        ),
      ),
      camera: const QriibMeetingControlStyle(
        enabledIcon: Icons.videocam_outlined,
        disabledIcon: Icons.videocam_off_outlined,
      ),
      leave: const QriibMeetingControlStyle(
        enabledIcon: Icons.phone_disabled_outlined,
      ),
    ),
    participantTile: const QriibMeetingParticipantTileStyle(
      borderRadius: BorderRadius.all(Radius.circular(28)),
      border: BorderSide(color: Color(0xff6750A4)),
    ),
    participantsPanel: const QriibMeetingSurfaceStyle(
      backgroundColor: Color(0xff16213A),
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    leaveDialog: const QriibMeetingSurfaceStyle(
      backgroundColor: Color(0xff16213A),
      borderRadius: BorderRadius.all(Radius.circular(24)),
    ),
  ),
);

await qriib.meetings.join(
  context: context,
  finalLink: finalLink,
  roomId: roomId,
  ui: ui,
);
```

`QriibMeetingAppBarStyle` controls the title, colors, back icon/tooltip, and
whether the back button is shown. The SDK still routes that button through its
safe leave confirmation flow. `QriibMeetingControlsStyle` contains separate
styles for microphone, camera, participants, and leave; each can set icons,
colors, tooltips, icon size, and a standard Flutter `ButtonStyle`.

`QriibMeetingParticipantTileStyle` controls the default tile only. It can set
the background, border, radius, participant-name styling/padding, and no-video
visuals. `QriibMeetingSurfaceStyle` styles the default participants sheet,
leave dialog, and meeting feedback surface.

If both a `style` value and an older top-level value such as `accentColor` are
provided, `style` wins. If a matching builder is supplied, the builder replaces
that styled default region completely.

```dart
await qriib.meetings.join(
  context: context,
  finalLink: finalLink,
  roomId: roomId,
  ui: QriibMeetingUiConfig(
    backgroundColor: const Color(0xff0B1020),
    surfaceColor: const Color(0xff17213A),
    accentColor: const Color(0xff7C5CFC),
    dangerColor: const Color(0xffE5484D),
    appBarBuilder: (_, chrome) => AppBar(
      title: Text('Support · ${chrome.participantCount} online'),
    ),
    participantTileBuilder: (_, tile) => Stack(
      fit: StackFit.expand,
      children: [
        if (tile.hasVideo) tile.video else tile.placeholder,
        Positioned(
          left: 12,
          bottom: 12,
          child: Text(tile.participant.name),
        ),
      ],
    ),
    controlsBuilder: (_, controls) => Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          tooltip: 'Mute microphone',
          icon: const Icon(Icons.mic_off),
          onPressed: () => controls.actions.setMicrophoneEnabled(false),
        ),
        FilledButton.icon(
          icon: const Icon(Icons.call_end),
          label: const Text('Leave'),
          onPressed: controls.actions.requestLeave,
        ),
      ],
    ),
  ),
);
```

### Colors, text, icons, and tooltips

| `QriibMeetingUiConfig` field | Effect |
| --- | --- |
| `backgroundColor` | Scaffold/background color. |
| `surfaceColor` | Default participant-tile surface color. |
| `accentColor` | Default camera and microphone control background color. |
| `dangerColor` | Default leave-control background color. |
| `textStyle` | Default participant-name text style. |
| `controlIconBuilder` | Replaces the icon for each default `QriibMeetingControl`. |
| `controlTooltipBuilder` | Replaces the tooltip for each default control. |

`QriibMeetingControl` values are `microphone`, `camera`, `participants`,
`whiteboard`, and `leave`. Icon and tooltip builders receive the Qriib meeting state, so they can
change according to camera/microphone state without receiving media-engine
types.

### Replace any visual region

| Builder | Receives | Replaces |
| --- | --- | --- |
| `appBarBuilder` | `QriibMeetingChromeContext` | The app bar. `defaultAppBar` is available if you want to wrap the default. |
| `participantTileBuilder` | `QriibParticipantTileContext` | One participant tile. Use `tile.video` or `tile.placeholder`; do not access a track directly. |
| `controlsBuilder` | `QriibMeetingControlsContext` | The complete bottom controls region. `defaultControls` is available to reuse. |
| `participantsSheetBuilder` | `QriibMeetingParticipantsContext` | The contents of the participants bottom sheet. |
| `leaveDialogBuilder` | `QriibMeetingExitContext` | Leave/end-for-all selection; return a `QriibMeetingExitIntent` or `null` to cancel. |
| `loadingBuilder` | `QriibMeetingChromeContext` | The empty connecting state. |
| `errorBuilder` | `QriibMeetingErrorContext` | A neutral meeting action-error state. |
| `emptyVideoBuilder` | `QriibParticipantTileContext` | The default no-video display in an otherwise default tile. |

Use `tile.hasVideo` before choosing `tile.video`; the widget is always safe to
place, while `tile.placeholder` is the Qriib-ready no-video fallback. The
participant context exposes only Qriib participant data, `isLocal`, and ready
rendering widgets.

### Use safe meeting actions

Every customization context provides `QriibMeetingActions` directly or through
its `actions` property. Use these methods instead of calling a private media
engine or manually disposing a session:

```dart
await actions.setCameraEnabled(true);
await actions.setMicrophoneEnabled(false);
actions.showParticipants();
await actions.requestLeave();       // Shows configured/default confirmation.
await actions.requestEndForAll();   // Project-signed; server authorizes.
actions.setWhiteboardOpen(true);
actions.setWhiteboardOpen(false);
actions.toggleWhiteboard();
```

The SDK catches meeting-action failures and gives `errorBuilder` a
`QriibMeetException` plus a `retry` callback. If a host-supplied UI builder
throws, the package shows a neutral rendering error and keeps the session
connected. Custom UI must not perform its own route pop after leave/end-for-all:
the SDK performs terminal session and navigation cleanup.

## Whiteboard

Whiteboard is shipped, not a roadmap-only feature. The public barrel exports
`QriibWhiteboardView`, `QriibWhiteboardConfig`,
`WhiteboardNativeBridgeController`, `WhiteboardDockControls`, token/config
request and response models, `WhiteboardService`, and `JwtTokenGenerator`.
The service offers room/user lock and unlock operations but requires a
repository; the repository implementation is not a public barrel export.
Use the view for the supported standalone UI integration rather than importing
private implementation paths.

The built-in meeting view offers a whiteboard control and
`QriibMeetingActions.setWhiteboardOpen(bool)` and `toggleWhiteboard()`.
Set `initialWhiteboardOpen: true` on `join` to open it immediately, or set it on
`QriibMeetingUiConfig`. In the current source the exact precedence is
`join.initialWhiteboardOpen ?? ui.initialWhiteboardOpen ?? false`.
There is no `configuration.whiteboard.openOnJoin` property in the current
`QriibMeetingConfiguration`, nor a `configuration` argument on `join`; do not
assume a proposed configuration API is already wired. An explicit join-level
`false` overrides a UI-level `true`.

The built-in whiteboard passes only a room ID, participant identity, participant
name, and `onClose`. It prefers the supplied API room ID, then the session room
ID, then an internal fallback; identity/name come from the session. Supply real
room context instead of relying on fallbacks. It does **not** forward custom
`canEdit`, color, theme, language, endpoint/signing configuration, or a native
bridge controller. Those are standalone `QriibWhiteboardView` options:

```dart
QriibWhiteboardView(
  roomId: roomId,
  identity: participantId,
  name: participantName,
  canEdit: false,
  color: '#3B82F6',
  theme: 'dark',
  lang: 'en',
  config: const QriibWhiteboardConfig(),
  onClose: () => Navigator.of(context).pop(),
)
```

`canEdit` is a client option, not proof of server permission. The view also
accepts `controller`, `showTopBar`, `showDockControls`, `interactionEnabled`,
and `gestureRecognizers`. `QriibWhiteboardConfig` exposes `url`, `apiUrl`,
`apiKey`, and `jwtSecret`; defaults are shipped in client code. The current
whiteboard signs requests in the client and uses client-visible API-key/signing
material. Do not describe that material as protected by the SDK or copy actual
values into documentation. A secure backend-token architecture is a deployment
recommendation, not a claim that the shipped view already removes client-side
signing. Keep backend authorization authoritative.

## Management APIs

### Analytics

```dart
final analytics = await qriib.analytics.getAnalytics(roomId: 'ROOM_ID');
```

`getAnalytics` sends a project-scoped `GET /analytics/get_analytics` request.

### Recordings

```dart
final roomRecord = await qriib.recordings.getRecord(roomId: 'ROOM_ID');
final linkPayload = await qriib.recordings.getRecordingLink(
  recordingId: 'RECORDING_ID',
);
final records = await qriib.recordings.getRecords(projectId: 'PROJECT_ID');
```

These methods read the server payloads. The current SDK does not provide
recording start/stop/pause/resume operations, a typed recording model, or a
binary file-download helper.

### Projects

Project APIs require organization credentials:

```dart
final created = await qriib.projects.createProject(
  organizationId: 'ORGANIZATION_ID',
  projectName: 'Mobile support',
);

final project = await qriib.projects.getProject(projectId: 'PROJECT_ID');
final projects = await qriib.projects.getProjects(
  organizationId: 'ORGANIZATION_ID',
);

await qriib.projects.updateProject(
  projectId: 'PROJECT_ID',
  defaultProject: true,
  webhookUrl: 'https://example.com/qriib-events',
  logoutUrl: 'https://example.com/logout',
  roomFeatures: const [
    {'chat': true},
  ],
  defaultLockSettings: const {
    'locked': true,
  },
);

await qriib.projects.updateProjectStatus(
  projectId: 'PROJECT_ID',
  status: QriibProjectStatus.active,
);
```

`updateProject` requires at least one of `defaultProject`, `webhookUrl`,
`logoutUrl`, `roomFeatures`, or `defaultLockSettings`; the SDK throws a
`QriibMeetException` before sending an empty update request. Supplying a
webhook URL configures that project field only—the current SDK has no public
resource for receiving, parsing, or dispatching webhook events in Flutter.

## Errors and logging

Catch Qriib errors at the feature boundary and show safe messages to users:

```dart
try {
  await openMeetingFromResponse(
    context: context,
    qriib: qriib,
    response: response,
  );
} on QriibValidationException catch (error) {
  showMessage(error.message);
} on QriibAuthenticationException catch (error) {
  showMessage('Your Qriib credentials are not authorized.');
} on QriibApiException catch (error) {
  showMessage(error.message);
} on QriibMeetException catch (error) {
  showMessage(error.message);
}
```

### Public exception model

| Exception | Meaning |
| --- | --- |
| `QriibApiException` | Generic REST failure with `message`, optional `statusCode`, and optional `response`. |
| `QriibValidationException` | HTTP 400 or 422 response. |
| `QriibAuthenticationException` | HTTP 401 or 403 response. |
| `QriibNotFoundException` | HTTP 404 response. |
| `QriibRateLimitException` | HTTP 429 response. |
| `QriibMeetException` | Local meeting/link error. |
| `QriibSessionException` | Meeting connection, permission, or local media problem. |
| `QriibNetworkException` | Reserved meeting-service network failure type. |

For REST failures, `QriibApiTransport` prefers the server's `message` field,
then its `error` field, before falling back to Dio's error text. It does not
implement automatic REST retries. Treat a rate-limit, authentication failure,
or expired/invalid meeting link as an application decision: refresh state or
obtain a new link through your trusted flow.

`enableNetworkLogging` defaults to `true` and enables `PrettyDioLogger` with
headers and bodies disabled. Disable it for production unless you have an
approved, redacted observability policy.

## Platform setup

`qriib_meet` is a Flutter media package with Android and iOS plugin
registrations. The Android plugin manifest declares internet, camera, and
audio-recording permission. Your host application must still provide the iOS
usage descriptions below.

### Declared versus resolved requirements

The package declares Dart `>=3.6.0 <4.0.0`, Flutter `>=3.27.0`, Android
`minSdk = 21` / `compileSdk = 34`, and an iOS `13.0` podspec target. These
are declarations, **not a verified sufficient host configuration**.

The current package lock resolves `webview_flutter 4.13.1`,
`webview_flutter_android 4.12.0`, and `webview_flutter_wkwebview 3.25.0`.
Installed dependency metadata requires Dart 3.9 / Flutter 3.35 or later for
these resolved platform implementations; the Android implementation requires
`minSdk = 24` and uses Flutter's compile SDK. Thus Android 21 and the package's
older Dart/Flutter declarations are insufficient for this resolution.
The installed WKWebView podspec and Swift package declare iOS 13.0, as does
`flutter_webrtc 1.2.1`; the latter also depends on native
`WebRTC-SDK 137.7151.04`. This metadata review does not certify the entire
CocoaPods graph or prove that iOS 13 is sufficient for an application.

Re-resolve dependencies for the consuming app, inspect all native plugin and
transitive pod requirements, and validate Android/iOS builds and physical-device
behavior. Do not force lower targets merely to match the top-level package
manifest. No native build or minimum-OS device validation is claimed here.

### Android

The package manifest includes:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
```

The meeting flow asks for camera/microphone permission at runtime. A user can
join if either permission is declined; that local input simply remains off.

### iOS

Add meaningful host-app values to `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>Camera access is used for Qriib meetings.</string>
<key>NSMicrophoneUsageDescription</key>
<string>Microphone access is used for Qriib meetings.</string>
```

For an app using CocoaPods and `permission_handler`, enable both permission
macros in the host `ios/Podfile` `post_install` configuration:

```ruby
config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] ||= ['$(inherited)']
config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] << 'PERMISSION_CAMERA=1'
config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] << 'PERMISSION_MICROPHONE=1'
```

Test camera and microphone on physical Android and iOS devices. Simulators can
open a meeting but may have no available local capture device.

## Test application and verification

This repository includes `v4_simple_testapp`, a manual API playground with
separate endpoint pages, an **Open video meeting** flow, and a **Customized
video meeting** page. The latter is a runnable reference for
`QriibMeetingUiConfig`, including style overrides and optional advanced
builders.

```bash
cd v4_simple_testapp
cp lib/config.example.dart lib/config.dart
# Edit lib/config.dart with non-production test credentials.
flutter pub get
flutter run
```

`lib/config.dart` is ignored and must not be committed. The example is for
manual validation, not a source of production credential management.

Before publishing or upgrading the package, run from `qriib_meet/`:

```bash
flutter pub get
flutter test
flutter analyze
flutter pub publish --dry-run
```

For a consumer integration, additionally build and test the host application
on Android and iOS with a real, newly issued room link and actual microphone /
camera permission decisions.

## Current scope and limitations

The current public meeting experience is deliberately limited to joining a
room, camera, microphone, participant display, leaving, and ending a room for
everyone. It does **not** currently provide public APIs or UI for:

- Screen sharing.
- In-call chat or messaging.
- Sending participant data-channel/custom real-time messages. Receiving packets
  is supported through `QriibMeetingDataEvent`.
- Polls, livestreaming, or a pre-join preview experience. Whiteboard is shipped;
  see its current configuration and security boundaries above.
- Recording lifecycle control (start/stop/pause/resume).
- Server-webhook event receiving/dispatch.
- Raw audio/video-frame access.
- Published support commitments for web, Windows, macOS, or Linux.

Some of these primitives exist inside the vendored private media engine, but
they are not supported public `qriib_meet` APIs. Do not import private engine
files to enable them; use only documented public interfaces so your
integration remains compatible with future releases.
