# Wiisaal for Flutter

[Qriib developer documentation](https://developers.qriib.dev/)

Embed an audio or video meeting in an Android or iOS app. Open the ready-made meeting screen with a participant’s join link, or build your own layout with the SDK’s tiles, toolbar, lobby and participant list.

## Installation

```yaml
dependencies:
  qriib_wiisaal: ^1.0.0
```

Run `flutter pub get`. Import the public library:

```dart
import 'package:flutter/material.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';
```

The Dart examples below use these imports. Use public APIs rather than imports
from `src/`.

| Component | Declared requirement |
| --- | --- |
| Dart | `>=3.6.0 <4.0.0` |
| Flutter | `>=3.29.0` |
| Android | Plugin minimum SDK 21; the complete host dependency graph may require a higher minimum |
| iOS | 13.0 or later, using CocoaPods |
| Web and desktop | Not supported meeting-host platforms in this package |

The `flutter_webrtc` dependency is constrained to the 1.2.x family. Its Android
surface API requires Flutter >=3.29.0. Native WebRTC versions and wrapper
constraints must remain compatible; see [publishing and compatibility checks](doc/publishing.md).

## Host setup

### Android

Retain the plugin's internet, camera, microphone and screen-capture foreground
service declarations in the merged manifest. If the host declares media
permissions explicitly, include:

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
```

The SDK requests runtime permissions before capture. Screen sharing additionally
uses Android's system capture-consent prompt and a foreground-service
notification. Verify the merged manifest when the host overrides plugin entries.

### iOS

Add camera and microphone purpose strings to `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>Use the camera to share video in a meeting.</string>
<key>NSMicrophoneUsageDescription</key>
<string>Use the microphone to share audio in a meeting.</string>
```

Merge the following permission definitions into the host's existing Podfile
`post_install` hook, preserving its other settings:

```ruby
post_install do |installer|
  installer.pods_project.targets.each do |target|
    flutter_additional_ios_build_settings(target)
    target.build_configurations.each do |config|
      definitions = config.build_settings['GCC_PREPROCESSOR_DEFINITIONS']
      definitions = definitions.nil? ? ['$(inherited)'] : Array(definitions)
      config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] =
        (definitions + ['PERMISSION_CAMERA=1', 'PERMISSION_MICROPHONE=1']).uniq
    end
  end
end
```

Install the host's pods after native configuration changes. Screen sharing on
iOS requires a configured Broadcast Upload Extension and App Group, described
under [Screen sharing](#screen-sharing). Add photo-library purpose strings if
your app enables saving chat images.

## Join a meeting

Obtain a fresh **`final_link`** for the authenticated participant from your
application's authorized joining flow. An invitation token or your application's
invitation URL cannot be passed directly to `join`.

```dart
Future<void> openMeeting(
  BuildContext context,
  Future<String> Function() requestFreshLink,
) async {
  try {
    final finalLink = await requestFreshLink();
    if (!context.mounted) return;
    await QriibMeetings().join(
      context: context,
      finalLink: finalLink,
      configuration: const QriibMeetingConfiguration(
        title: 'Team meeting',
        preJoin: QriibPreJoinConfiguration(enabled: true),
      ),
    );
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Unable to join. Please try again.')),
    );
  }
}
```

Call this below a `MaterialApp` and `Scaffold`, and disable the Join button while
the operation is pending. `join` completes when the meeting route closes or
joining returns early, such as when the user cancels pre-join. It returns
`Future<void>`, not a session.

Pre-join is optional and disabled by default. When enabled, it provides media
preview, available camera/audio-device selection and permission-recovery
messages. The chosen camera is carried into the meeting. Device lists depend
on the platform and hardware. Cancelling leaves the meeting unjoined.

For audio-only joining, use this configuration:

```dart
const audioOnly = QriibMeetingConfiguration(
  videoAvailable: false,
  preJoin: QriibPreJoinConfiguration(enabled: true),
);
```

Audio-only joining requests microphone permission and skips camera capture,
including in the built-in preview. Hiding a camera button alone does not select
audio-only behavior. With pre-join enabled, denied permissions offer retry and,
when permanently denied, an option to open device settings.

`finalLinkFromResponse(response)` extracts a non-blank `final_link`. A map-valued
`data` envelope takes precedence over the outer map. The helper does not check
expiry; the joining flow validates the link and media-token expiry. Treat all
meeting links and tokens as credentials, and keep them out of logs and analytics.

## Meeting UI and components

![Default meeting UI](doc/images/meeting.png)

The ready-made `QriibMeetingView` includes speaker/gallery layouts, screen-share
priority, participant pinning, a draggable self-view, participant roster, meeting
timer and leave confirmation. The default dock contains camera, microphone,
chat, raise hand, recording and leave controls. Availability depends on the
configured services, credentials and platform capabilities.

| Customization | Public API |
| --- | --- |
| Colors, typography and icons | `QriibMeetingTheme` |
| Labels and messages | `QriibMeetingTexts` |
| Control order, sizes and layout | `QriibMeetingUi` |
| Arabic/English and feature-label overrides | `QriibMeetingFeatures.languageCode` and `labels` |
| Replace individual controls | `controlBuilder` |
| Replace tiles, header or dock | `participantBuilder`, `topBarBuilder`, `controlsBuilder` |
| Replace stage, chat or complete view | `stageBuilder`, `chatBuilder`, `viewBuilder` |
| Replace participant/audio/leave sheets | `participantsBuilder`, `audioDevicesBuilder`, `leaveConfirmationBuilder` |
| Configure or replace pre-join | `QriibPreJoinConfiguration` and its `builder` |

```dart
const localizedUi = QriibMeetingConfiguration(
  title: 'Team meeting',
  features: QriibMeetingFeatures(languageCode: 'ar-EG'),
  preJoin: QriibPreJoinConfiguration(enabled: true),
  theme: QriibMeetingTheme(primaryColor: Color(0xFF00897B)),
  ui: QriibMeetingUi(controlSize: 48, tileRadius: 16),
);
```

Arabic locale variants such as `ar-EG` and `ar_EG` are recognized. Built-in
pre-join labels and permission dialogs also use the selected language and text
direction. Saved preferences can override the initial language. Application
content and server messages are not automatically translated.

The full public library also exports `Grid`, `VideoTile`, `Toolbar`,
`ParticipantList`, `MeetingHeader`, `RecordingBadge`, `ChatPanel` and `Lobby`.
For just the composable meeting surface, use
`package:qriib_wiisaal/meeting_components.dart`. The ready-made view uses the same
components; they do not create an independent meeting connection.

```dart
Widget meetingStage(QriibMeetingSession session) {
  return ValueListenableBuilder<QriibMeetingState>(
    valueListenable: session.state,
    builder: (context, state, _) => Column(
      children: [
        RecordingBadge(status: state.recordingStatus),
        Expanded(
          child: Grid(
            participants: state.participants,
            tileBuilder: (context, participant, compact) => VideoTile(
              participant: participant,
              video: session.videoViewFor(participant),
              compact: compact,
            ),
          ),
        ),
      ],
    ),
  );
}
```

Use `onSessionReady` or a view builder to obtain a session. Pass its state and
actions to your custom layout. `Lobby` is a local device-preview component, not
server waiting-room admission; its host handles `onJoin` and preview disposal.
Custom preview sessions can implement `QriibCameraSelector` for camera selection.
When decorating built-in controls, retain `action.onPressed` so disabled actions
and SDK error handling are preserved.

See [default UI](doc/default-ui.md) and the [meeting UI reference](doc/meeting-ui.md)
for complete component and builder examples.

## Chat, tools and events

Supply trusted deployment endpoints explicitly:

```dart
final serviceConfiguration = QriibMeetingConfiguration(
  trustedChatServiceEndpoint: Uri.parse('https://your-chat.example'),
  trustedToolTokenRenewalEndpoint: Uri.parse('wss://your-tool.example/ws'),
  onEvent: (event) {
    debugPrint('${event.channel.name}: ${event.name}');
  },
);
```

Replace the example endpoints before use. The SDK does not derive trusted
service endpoints from a token or meeting URL.

| Service | Behavior |
| --- | --- |
| Chat | Uses the outer final-link `chat_token`, or an explicit `chat` configuration with a token provider |
| Chat control | Appears once a chat credential is obtained and remains visible through disconnects; `showChatControl: false` hides it |
| Chat attachments | Public/private messages, history, default file picker up to 25 MB, image previews and attachment actions |
| Tool connection | Optional trusted WSS endpoint for tool messages, raise/lower hand and token renewal |
| Polls | Optional service configuration for events and commands; no built-in polls UI |

Missing chat credentials emit a chat-unavailable event without preventing media
joining. Chat handles its own renewal; tool-token renewal is independently
optional. An explicit chat configuration takes precedence over link credentials.

The Meeting tools panel includes moderation, waiting-room controls, permissions,
shared video/links, livestream, subtitles and preferences. Actions remain subject
to server authorization and observed connection/role/lock state. Native features
include Android PiP and configured interruption/call-session handling. Whiteboard
and Shared Notepad UI are not included.

`onEvent` receives media, tool, chat and optional poll events. Tool messages retain
unknown numeric codes. Use `QriibToolMessageType.wireValue` and `fromWire` for
protocol values; enum `index` is not a wire code. Payloads can contain participant
or message data, so the example logs event names only.

See [chat, events and renewal](doc/events-chat-renewal.md) and
[meeting tools and native setup](doc/meeting-tools.md).

## Screen sharing

Use `session.state.value.canShareScreen` before offering capture in a custom UI.
The default controls hide Share when unavailable; the session rejects unsupported
start requests. Observe `screenShareEnabled` to determine actual capture state.
A completed request or UI callback does not by itself prove capture started.

- **Android:** requests capture consent before starting the foreground service
  and capture. Declining consent leaves sharing disabled.
- **iOS:** requires `QriibMeetingFeatures(useIOSBroadcastExtension: true)`, a
  matching embedded Broadcast Upload Extension and a valid App Group. The
  capability check returns false on the simulator or when setup is incomplete.
- **Other hosts:** this release does not advertise screen-capture support.

The repository includes `tool/install_ios_broadcast.rb` and
`ios/BroadcastExtensionTemplate` to help configure the iOS target. Signing and
App Group provisioning still belong to the host application. Follow the
[screen-sharing guide](doc/screen-sharing.md) for setup, encoding targets and
physical-device checks.

## Recording

The public `QriibRecordings.start` and `stop` methods send server-side V5 recording
commands. Use an API origin or a base URL ending in `/api/v4`; do not pass an
already-V5 URL. Renderer layouts are `speaker` and `gallery` and are independent
of the local meeting layout.

Built-in recording commands require a project-configured
`QriibMeetClient.meetings`, the server room ID and an outer `tool_token`. A plain
`QriibMeetings()` launcher does not provide a recording service. Keep a configured
client alive until its meeting has finished; the server authorizes each command.
Project signing secrets must not be bundled in distributed applications.

The Record control is included by default and disabled when its prerequisites
are missing. Set `showRecordingControl: false` to hide it. The UI distinguishes
command acceptance, observed room state, errors and confirmation timeouts. An
observed active-to-inactive transition can show “Recording stopped.”; it does not
mean the recording file is ready.

Use `onRecordingStatusChanged` for your own notification and
`showRecordingStoppedMessage: false` to disable the default one. File-ready
notifications and recording listing/playback/download APIs are not exposed by
this package. See the [recording guide](doc/recording.md).

## Room management

`QriibMeetClient` provides the complete room facade independently of the other
Qriib SDKs. Project-signed requests use the V4 JSON-body/path signing contract and
include `key`, `hash-signature` and `X-Qriib-SDK`. Protect signing secrets in a
trusted environment; API availability in this package does not make mobile
bundles a safe place to store them.

```dart
QriibMeetClient createManagementClient({
  required String apiKey,
  required String secretKey,
  required String apiBaseUrl,
}) {
  return QriibMeetClient.withProjectCredentials(
    apiKey: apiKey,
    secretKey: secretKey,
    baseUrl: apiBaseUrl,
    enableNetworkLogging: false,
  );
}

Future<Map<String, dynamic>> createVideoRoom(
  QriibMeetClient client,
  String projectId,
) {
  return client.rooms.createQuickVideoRoom(
    projectId: projectId,
    clientRoomId: newClientRoomId(),
    name: 'Meeting host',
    maxParticipants: 10,
    emptyTimeout: 300,
    metadata: const QriibRoomMetadata(
      roomTitle: 'Team meeting',
      welcomeMessage: 'Welcome to the team meeting',
    ),
  );
}
```

The client owner calls `close()` after its requests and meetings finish. Room
operations return `Future<Map<String, dynamic>>`, preserving a service `data`
envelope when present. They do not navigate or start local media. Use
`finalLinkFromResponse` and explicitly call `meetings.join` when appropriate.

| Operation | Method |
| --- | --- |
| Quick audio/video room | `createQuickAudioRoom`, `createQuickVideoRoom` |
| Schedule audio/video room | `createScheduledAudioRoom`, `createScheduledVideoRoom` |
| Start a scheduled room | `startScheduledRoom` |
| Ordinary room join | `joinRoom` |
| Direct authenticated join/rejoin | `joinAuthenticated` |
| Public invitation link | `createInvitationLink` |
| Protected invitation token | `createProtectedInvitation` |
| Redeem a protected invitation | `redeemProtectedInvitation` |
| End room | `endRoom` |
| Room status | `getRoomStatus` |
| Active room information | `getActiveRoomInfo`, `getActiveRoomsInfo` |
| Past-room information | `fetchPastRooms` |

Quick video rooms require a non-blank `metadata.welcomeMessage`. Generate a new
`clientRoomId` for each creation. The service controls participant limits,
duration and scheduling; `roomDuration` is not a client-side timer. Supply
`startAt` in the service's accepted format and start a scheduled room before
joining it.

`joinAuthenticated` uses `QriibAuthenticatedUserInfo` and optional
`QriibAuthenticatedUserMetadata`. Populate identity and privileged metadata from
a verified session. Omitted metadata preserves existing values on rejoin;
`clearNonVerbal: true` explicitly clears that status. For a protected invitation,
use redemption instead: direct authenticated join does not enforce invitation
recipient, role, expiry or revocation rules.

## Protected invitations

Both creation and redemption are available directly on `client.rooms`. These
project-signed operations are intended for the application's trusted backend.
Human-user authentication and room authorization are separate from HMAC signing;
no particular backend language or other Qriib SDK is required.

| Creation option | Contract |
| --- | --- |
| `accessControlledLink` | Backend authorizes each user; omit a recipient ID |
| `recipientRestrictedLink` | Requires an exact `recipientExternalUserId` |
| Participant role | `moderator` or `attendee` |
| Expiry | Optional future ISO-8601 timestamp with timezone; server validates it against its clock |
| One-time usage | Omit or set `false`; protected invitations are reusable |

Creation returns a **token and invitation ID**, not `final_link` or an application
URL. Build your own login/join URL with proper token encoding. Preserve the
invitation ID if you plan to revoke it through your backend; this package does
not expose a protected-invitation revoke method.

The following function demonstrates the two independent operations using an
already authenticated and authorized user's identity. In an application, creation
and redemption normally happen in separate requests:

```dart
Future<String> createAndRedeemInvitation({
  required QriibMeetClient client,
  required String projectId,
  required String roomId,
  required String verifiedUserId,
  required String verifiedDisplayName,
}) async {
  final invitation = await client.rooms.createProtectedInvitation(
    projectId: projectId,
    roomId: roomId,
    accessMode: QriibProtectedInvitationAccessMode.recipientRestrictedLink,
    participantRole: QriibProtectedInvitationRole.attendee,
    recipientExternalUserId: verifiedUserId,
  );
  final response = await client.rooms.redeemProtectedInvitation(
    projectId: projectId,
    roomId: roomId,
    token: invitation['token'] as String,
    userInfo: QriibProtectedInvitationUserInfo(
      externalUserId: verifiedUserId,
      name: verifiedDisplayName,
    ),
  );
  final link = finalLinkFromResponse(response);
  if (link == null) {
    throw const QriibMeetException('Redemption returned no meeting link.');
  }
  return link;
}
```

Redemption validates non-blank identity/name values up to 255 Unicode code points
without trimming identifiers. It rejects known metadata role/privilege overrides;
the invitation determines the role and the service enforces all authorization.
The response retains `participant_id`, `invitation_id` and `final_link`.

The service contract permits reuse until expiry/revocation and gives the same
participant ID to the same user in the same room. Revocation prevents later
authorization; it does not disconnect users or invalidate already-issued meeting
credentials. The SDK does not emulate these server guarantees, automatically
redeem a token, or fall back to another join endpoint after rejection.

## Errors and lifecycle

| Failure | SDK result |
| --- | --- |
| Local argument validation | `ArgumentError`; some facade methods throw before returning a future |
| HTTP 400/422 | `QriibValidationException` |
| HTTP 401/403 | `QriibAuthenticationException` |
| HTTP 404 | `QriibNotFoundException` |
| HTTP 429 | `QriibRateLimitException` |
| Other room HTTP failures, including 409/410/5xx | `QriibApiException` with status and response |
| Meeting/link failures | `QriibMeetException` and session/network subclasses |

Recording requests use `QriibApiException` for failures. Catch operations at the
application's async boundary and avoid displaying raw response data. Requests
are not automatically retried; do not blindly repeat creation or recording
commands after an uncertain outcome.

The ready-made meeting view leaves its session on disposal, and server disconnects
close the meeting and its open sheets. Custom leave controls should await
`session.leave()` before dismissing the route. Cancel subscriptions owned by the
application. The joining flow disposes its preview; an independently embedded
`Lobby` requires the caller to own preview disposal.

`client.close()` closes HTTP clients; it does not leave an active meeting.
`onDisconnected` on `join` runs after the meeting route returns. Use `onEvent`
for connection changes while the view is open. The header timer measures time
since opening the view, not the server's room age.

## Examples and verification

Run the repository playground:

```sh
flutter pub get
cd example
flutter run
```

**Open demo meeting** uses offline data to inspect the UI. It does not verify
real media, recording, invitation authorization or service connectivity.

From the package root, run the automated checks:

```sh
flutter analyze
flutter test
```

The tests include room/signature contracts, lifecycle behavior, device-capability
handling, composable regions and visual comparison of custom/default layouts.
Local tests and simulated service responses do not establish production
interoperability. Validate your configured services and physical Android/iOS
capture, routing and recording before rollout. See the
[publishing checklist](doc/publishing.md) for archive and native-build checks.

| Symptom | First check |
| --- | --- |
| Missing symbols or old UI | Resolved `qriib_wiisaal` version/path and public imports |
| Missing Chat | Trusted endpoint/token provider and `showChatControl` |
| Missing Share on iOS | Physical device, broadcast opt-in, embedded extension and App Group |
| Disabled Record | Project recording service, server room ID and outer `tool_token` |
| Recording stays pending | Observed room confirmation; HTTP acceptance alone is insufficient |
| Quick video request fails locally | Non-blank `welcomeMessage` |
| Invitation rejected | Verified identity, exact recipient, project/room scope, expiry and room availability |
| Android surface compilation failure | Flutter SDK compatibility in both IDE and build environment |

Further reading:

- [Minimal example](example/example.md), [fresh-link widget](example/lib/join_link_example.dart) and [playground](example/README.md)
- [Meeting UI](doc/meeting-ui.md), [tools](doc/meeting-tools.md) and [chat/events](doc/events-chat-renewal.md)
- [Recording](doc/recording.md) and [screen sharing](doc/screen-sharing.md)
- [Android surface troubleshooting](doc/troubleshooting.md#android-surface-callback-compilation-error)
- [Release notes](CHANGELOG.md)

Licensed under Apache 2.0. Bundled fonts use the SIL Open Font License. Preserve
[LICENSE](LICENSE), [NOTICE](NOTICE) and the font licenses in `assets/fonts`.
