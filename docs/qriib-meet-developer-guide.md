# Qriib Meet Flutter SDK — Developer Guide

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

Create a `QriibMeetClient` once, then use its resource properties:

| Resource | Purpose | Credential scope |
| --- | --- | --- |
| `client.rooms` | Create, schedule, start, join, inspect, invite to, and end rooms | Project |
| `client.meetings` | Push the embedded meeting route from a fresh `finalLink` | Project client plus `finalLink` |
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
  qriib_meet: ^0.1.0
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
For a production consumer app, obtain short-lived room links and credentials
from a trusted backend or protected configuration. The Flutter client cannot
keep a secret from an untrusted application user.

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
`createQuickAudioRoom`. Both methods accept:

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

final roomId = scheduled['room_id'] as String;
final started = await qriib.rooms.startScheduledRoom(
  roomId,
  name: 'Scheduled review',
);
```

Use `createScheduledAudioRoom` for a scheduled audio room. If the start
response contains a `final_link`, open it as shown in the next section. If it
does not, obtain a participant-specific link with `joinRoom(roomId: ...)`.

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

Use one small helper to validate a flexible room response before navigation:

```dart
Future<void> openMeetingFromResponse({
  required BuildContext context,
  required QriibMeetClient qriib,
  required Map<String, dynamic> response,
  String? userName,
}) async {
  final finalLink = response['final_link'];
  if (finalLink is! String || finalLink.trim().isEmpty) {
    throw const QriibMeetException('The room response has no meeting link.');
  }

  await qriib.meetings.join(
    context: context,
    finalLink: finalLink.trim(),
    roomId: response['room_id'] as String?,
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
  QriibMeetingUiConfig? ui,
  VoidCallback? onDisconnected,
})
```

| Parameter | Meaning |
| --- | --- |
| `context` | Flutter context used to push the full-screen meeting route. |
| `finalLink` | Required complete, fresh link from the room API. |
| `roomId` | Enables the **End for everyone** action in the supplied meeting view. |
| `userName`, `userImage` | Optional integration fields retained by the public signature. The server-issued link remains the source of media authorization. |
| `mediaServerUrl` | Optional Qriib-provided staging/self-hosted media endpoint override. Do not use it for secrets. |
| `ui` | Optional colors, labels, icons, and widget builders for the meeting experience. |
| `onDisconnected` | Called after the pushed route returns. |

The SDK reads the `token` query value inside `finalLink`, extracts the internal
media credential, requests camera/microphone access, creates the private media
session, and pushes `QriibMeetingView`. It closes the route after leave or
end-for-all. If the context is disposed before navigation, it returns without
pushing a route.

## Meeting UI and lifecycle

The current embedded view provides:

- Local camera and microphone permission requests and toggles.
- Local and remote participant display in an adaptive grid.
- A participant list panel.
- A leave confirmation dialog.
- **End for everyone** when `roomId` was supplied and the server authorizes the
  corresponding room request.

The view is route-owned by the package. Hardware/media cleanup occurs when the
user leaves, and the `onDisconnected` callback is invoked after the pushed
route returns.

### Use the session only when you host the view yourself

`QriibMeetingSession` is exported for integrations that provide
`QriibMeetingView` themselves. It exposes an immutable `state`, a `states`
stream, camera/microphone toggles, `leave()`, and `endForAll(roomId: ...)`.
It intentionally does not expose a media-engine room, participant tracks, or
raw media buffers.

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

`QriibMeetingControl` values are `microphone`, `camera`, `participants`, and
`leave`. Icon and tooltip builders receive the Qriib meeting state, so they can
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
await actions.requestEndForAll();   // Uses the SDK's authorized flow.
```

The SDK catches meeting-action failures and gives `errorBuilder` a
`QriibMeetException` plus a `retry` callback. If a host-supplied UI builder
throws, the package shows a neutral rendering error and keeps the session
connected. Custom UI must not perform its own route pop after leave/end-for-all:
the SDK performs terminal session and navigation cleanup.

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
- Participant data channels/custom real-time messages.
- Polls, whiteboard, livestreaming, or pre-join experience.
- Recording lifecycle control (start/stop/pause/resume).
- Server-webhook event receiving/dispatch.
- Raw audio/video-frame access.
- Published support commitments for web, Windows, macOS, or Linux.

Some of these primitives exist inside the vendored private media engine, but
they are not supported public `qriib_meet` APIs. Do not import private engine
files to enable them; use only documented public interfaces so your
integration remains compatible with future releases.
