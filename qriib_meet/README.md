# Qriib Meet — Flutter integration guide

`qriib_meet` is the single Flutter package an application uses to create and
manage Qriib rooms, then open the embedded Qriib meeting experience.

```dart
import 'package:qriib_meet/qriib_meet.dart';
```

Do not import an additional meeting or media package in the application.
`qriib_meet` contains its private media engine and exports the public room
models and errors needed by the examples below.

## Before you start

`qriib_meet` is a Flutter package for Android and iOS applications. The API
client signs management requests with Qriib credentials, while a meeting is
opened with the fresh `final_link` returned by the Qriib API.

For a production consumer app, do **not** hard-code organization or project
secret keys in source control or expose them to untrusted users. Keep them in a
secure backend or a controlled application configuration, and never log a
`final_link`.

## Installation

After the hosted package release, add the package to your Flutter app:

```yaml
dependencies:
  flutter:
    sdk: flutter
  qriib_meet: ^0.1.0
```

Then fetch dependencies:

```bash
flutter pub get
```

Import only the public package entry point:

```dart
import 'package:qriib_meet/qriib_meet.dart';
```

## Five-minute integration

1. Create one `QriibMeetClient` when your feature starts.
2. Call a room API such as `createQuickVideoRoom` or `joinRoom`.
3. Read the server-returned `final_link` and call `client.meetings.join`.
4. The package pushes the full-screen meeting UI. It owns camera, microphone,
   participants, leaving, and the authorized end-for-everyone action.

```dart
class VideoCallButton extends StatefulWidget {
  const VideoCallButton({super.key});

  @override
  State<VideoCallButton> createState() => _VideoCallButtonState();
}

class _VideoCallButtonState extends State<VideoCallButton> {
  late final QriibMeetClient _qriib;

  @override
  void initState() {
    super.initState();
    _qriib = QriibMeetClient.withProjectCredentials(
      apiKey: 'YOUR_PROJECT_API_KEY',
      secretKey: 'YOUR_PROJECT_SECRET_KEY',
      baseUrl: 'https://api.qriib.dev',
      enableNetworkLogging: false,
    );
  }

  @override
  void dispose() {
    _qriib.close();
    super.dispose();
  }

  Future<void> _startCall() async {
    try {
      final response = await _qriib.rooms.createQuickVideoRoom(
        projectId: 'YOUR_PROJECT_ID',
        clientRoomId: 'support-call-123',
        metadata: const QriibRoomMetadata(roomTitle: 'Support call'),
      );

      final finalLink = response['final_link'];
      if (finalLink is! String || finalLink.isEmpty) {
        throw const QriibMeetException(
          'The room response has no meeting link.',
        );
      }

      await _qriib.meetings.join(
        context: context,
        finalLink: finalLink,
        roomId: response['room_id'] as String?,
      );
    } on QriibMeetException catch (error) {
      _showError(error.message);
    } on QriibApiException catch (error) {
      _showError(error.message);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => ElevatedButton.icon(
        onPressed: _startCall,
        icon: const Icon(Icons.video_call),
        label: const Text('Start video call'),
      );
}
```

`clientRoomId` must be unique in the selected project. Use an ID from your
backend domain, for example an order, appointment, or support-ticket ID.

## What it provides

- `QriibMeetClient` — API client that can use project and organization credentials.
- `client.rooms` — create, schedule, start, join, inspect, and end rooms.
- `client.meetings` — opens the full-screen embedded Qriib meeting from a
  server-issued `final_link`.
- `client.analytics`, `client.projects`, and `client.recordings` — management
  and reporting endpoints.

## Credentials and resource access

The client automatically signs the appropriate requests. You do not create
your own Dio client, headers, `key`, or `hash-signature` values.

| Resource | Required credentials | Main use |
| --- | --- | --- |
| `client.rooms` | Project | Create, join, schedule, inspect, and end rooms |
| `client.meetings` | Project credentials on the client; fresh server `final_link` to join | Open the embedded meeting UI |
| `client.analytics` | Project | Read room analytics |
| `client.recordings` | Project | Read recording data and links |
| `client.projects` | Organization | Create and manage projects |

Use `withProjectCredentials` for meeting and room-only applications. Use
`withCredentials` when the same app also calls organization/project-management
operations.

## Create the client once

Create one client for the selected Qriib project and close it with the widget,
service, or dependency container that owns it.

```dart
late final QriibMeetClient qriib;

@override
void initState() {
  super.initState();
  qriib = QriibMeetClient.withProjectCredentials(
    apiKey: 'YOUR_PROJECT_API_KEY',
    secretKey: 'YOUR_PROJECT_SECRET_KEY',
    baseUrl: 'https://api.qriib.dev',
    enableNetworkLogging: true,
  );
}

@override
void dispose() {
  qriib.close();
  super.dispose();
}
```

`enableNetworkLogging` prints coloured request/response summaries. Disable it
in production. Never hard-code or log project credentials, `final_link` values,
or decoded meeting tokens.

## Create a quick video room and open it

Quick rooms return a `final_link`. Pass that complete string unchanged to
`meetings.join`; do not decode the token yourself.

```dart
Future<void> createAndOpenVideoRoom(BuildContext context) async {
  final response = await qriib.rooms.createQuickVideoRoom(
    projectId: 'YOUR_PROJECT_ID',
    clientRoomId: 'order-123-video', // Unique inside the project.
    name: 'Support call',
    moderatorId: 'moderator-42',
    maxParticipants: 20,
    emptyTimeout: 1_000,
    metadata: const QriibRoomMetadata(
      roomTitle: 'Support call',
      welcomeMessage: 'Welcome to the call',
      roomDuration: 60,
    ),
  );

  await openReturnedMeeting(context, response, userName: 'Karim');
}

Future<void> openReturnedMeeting(
  BuildContext context,
  Map<String, dynamic> response, {
  String? userName,
}) async {
  final finalLink = response['final_link'];
  if (finalLink is! String || finalLink.isEmpty) {
    throw const QriibMeetException('The room response has no meeting link.');
  }

  await qriib.meetings.join(
    context: context,
    finalLink: finalLink,
    roomId: response['room_id'] as String?,
    userName: userName,
  );
}
```

Use `createQuickAudioRoom` in the same way for an immediate audio room.

## Join an existing room

`joinRoom` returns the participant-specific `final_link` used to open the
meeting. The role is sent as `user_metadata.role`.

```dart
final response = await qriib.rooms.joinRoom(
  roomId: 'ROOM_ID',
  userInfo: const QriibUserInfo(
    name: 'Karim',
    role: 'attendee',
    isAdmin: false,
    isHidden: false,
  ),
);

await openReturnedMeeting(context, response, userName: 'Karim');
```

## Scheduled rooms

Creating a scheduled room is not the same as starting a meeting:

```text
create scheduled room -> room_id
start scheduled room -> final_link
open Qriib meeting -> meetings.join(finalLink: final_link)
```

Create the schedule and store the returned `room_id` in your own backend or
application state:

```dart
final scheduled = await qriib.rooms.createScheduledVideoRoom(
  projectId: 'YOUR_PROJECT_ID',
  clientRoomId: 'order-123-scheduled-video',
  startAt: '2026-12-31T18:30', // Local ISO-8601 minute precision.
  maxParticipants: 20,
  emptyTimeout: 1_000,
  metadata: const QriibRoomMetadata(roomTitle: 'Scheduled review'),
);

final roomId = scheduled['room_id'] as String;
```

When the room is started, open its returned meeting link:

```dart
final started = await qriib.rooms.startScheduledRoom(
  roomId,
  name: 'Scheduled review',
);

await openReturnedMeeting(context, started, userName: 'Karim');
```

Use `createScheduledAudioRoom` for scheduled audio rooms. If the server does
not return `final_link` from `startScheduledRoom`, call `joinRoom` with the
started `room_id`, then pass the link from that join response to
`meetings.join`.

## Other room operations

`client.rooms` currently provides these methods:

| Category | Methods |
| --- | --- |
| Create | `createQuickAudioRoom`, `createQuickVideoRoom`, `createScheduledAudioRoom`, `createScheduledVideoRoom` |
| Enter/share | `joinRoom`, `createInvitationLink` |
| Scheduled | `startScheduledRoom` |
| Inspect | `getRoomStatus`, `getActiveRoomInfo`, `getActiveRoomsInfo`, `fetchPastRooms` |
| End | `endRoom` |

All resource methods return `Future<Map<String, dynamic>>`. This deliberately
preserves the server response while API response schemas remain flexible. Read
only the fields your integration needs, such as `room_id` and `final_link`.

## Analytics, projects, and recordings

`client.analytics.getAnalytics(roomId: ...)` and all `client.recordings`
methods require project credentials. Project management methods require
organization credentials, so initialize the client with both scopes when your
app uses all resources:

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
);

final analytics = await qriib.analytics.getAnalytics(roomId: 'ROOM_ID');
final recordings = await qriib.recordings.getRecords(projectId: 'PROJECT_ID');
final project = await qriib.projects.getProject(projectId: 'PROJECT_ID');
```

All three resources return `Map<String, dynamic>` so every server field stays
available while the API response schemas remain undocumented.

Update a project by supplying at least one documented field. Nested settings
are passed as JSON-shaped collections because their inner schema is API-owned:

```dart
await qriib.projects.updateProject(
  projectId: 'PROJECT_ID',
  defaultProject: true,
  webhookUrl: 'https://example.com/qriib-webhook',
  roomFeatures: const [
    {'chat': true},
  ],
  defaultLockSettings: const {
    'locked': true,
  },
);
```

## Meeting behavior

`meetings.join` pushes the embedded meeting route. It accepts:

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

The package extracts the required internal credentials from `finalLink`, then
the embedded Qriib meeting handles camera, microphone, participants, leaving,
and ending the room for everyone. Pass the `room_id` from the room response to
enable the authorized **End for everyone** action. When the user leaves or the
room is disconnected, the meeting route closes and `onDisconnected` is called.

| Parameter | Use |
| --- | --- |
| `context` | The Flutter context used to push the full-screen meeting route. |
| `finalLink` | Required. Pass the complete, fresh server response unchanged. |
| `roomId` | Optional, but required for the authorized **End for everyone** control. |
| `userName`, `userImage` | Optional integration fields. The server-issued meeting link remains the source of participant identity and authorization. |
| `mediaServerUrl` | Optional Qriib-provided staging/self-hosted endpoint override. |
| `onDisconnected` | Optional callback after the meeting route closes. |

`mediaServerUrl` is optional and defaults to the Qriib meeting endpoint. Use
it only for a Qriib-provided staging or self-hosted endpoint; never place media
secrets in the client application.

Never pass only one decoded token, a room ID, or an invitation URL to
`meetings.join`: it requires the complete fresh `final_link` returned by the
server for that participant.

## Customize the meeting UI

Pass `QriibMeetingUiConfig` when opening the meeting to brand individual
regions or replace them with your own Flutter widgets. The SDK still owns
connection state, media permissions, camera/microphone actions, participant
state, leaving, ending the room, and route cleanup.

```dart
await qriib.meetings.join(
  context: context,
  finalLink: finalLink,
  roomId: roomId,
  ui: QriibMeetingUiConfig(
    backgroundColor: const Color(0xff0B1020),
    accentColor: const Color(0xff7C5CFC),
    appBarBuilder: (_, chrome) => AppBar(
      title: Text('Team room · ${chrome.participantCount} online'),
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
          tooltip: 'Mute',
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

Available widget slots are `appBarBuilder`, `participantTileBuilder`,
`controlsBuilder`, `participantsSheetBuilder`, `leaveDialogBuilder`,
`loadingBuilder`, `errorBuilder`, and `emptyVideoBuilder`. For lighter
customization, use `backgroundColor`, `surfaceColor`, `accentColor`,
`dangerColor`, `textStyle`, `controlIconBuilder`, and
`controlTooltipBuilder`.

Always invoke microphone, camera, participants, leave, and end-for-all through
`QriibMeetingActions` from the builder context. The contexts intentionally do
not expose media-engine types, room objects, credentials, or direct navigator
cleanup controls.

## Errors

Handle SDK errors at the call site and show only safe messages to the user:

```dart
try {
  await createAndOpenVideoRoom(context);
} on QriibMeetException catch (error) {
  showMessage(error.message);
} on QriibApiException catch (error) {
  showMessage(error.message);
}
```

`QriibMeetException` covers local validation, including a missing or malformed
meeting link and local meeting/device errors. `QriibSessionException` and
`QriibNetworkException` are meeting-specific subclasses. `QriibApiException`
represents a failed API request and includes the server response and HTTP
status for application-level error handling.

For API errors, prefer `error.message`; it contains a meaningful server message
when one is available, for example `Client room ID already exists`. Do not show
or log raw request credentials or meeting links.

## Host application permissions

The package requests camera and microphone access when a meeting opens. Its
Android plugin declares the required Android permissions automatically. Host
apps must provide meaningful iOS usage descriptions in
`ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>Camera access is used for Qriib meetings.</string>
<key>NSMicrophoneUsageDescription</key>
<string>Microphone access is used for Qriib meetings.</string>
```

For CocoaPods-based iOS apps, enable the two permission-handler flags in the
app's `ios/Podfile` `post_install` block:

```ruby
config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] ||= ['$(inherited)']
config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] << 'PERMISSION_CAMERA=1'
config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] << 'PERMISSION_MICROPHONE=1'
```

The embedded meeting requests media access when the user enters the meeting
flow. A simulator may not provide a real camera or microphone; in that case the
meeting can still open with local media disabled. Verify camera and microphone
behavior on physical Android and iOS devices before releasing your app.

## Test application

This repository includes [`v4_simple_testapp`](../v4_simple_testapp), a manual
SDK playground. It has separate forms for room, project, analytics, and
recording APIs, plus **Open video meeting** for pasting a `final_link` directly.

```bash
cd ../v4_simple_testapp
flutter pub get
flutter run
```

Copy `lib/config.example.dart` to `lib/config.dart` and provide test-only
credentials before running it. Never commit that generated configuration file.
