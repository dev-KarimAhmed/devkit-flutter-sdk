# Qriib Wesal test app

This app tests the standalone `qriib_wesal` SDK and its default meeting UI.
Room examples include creation, joining, scheduling and room information.

## Use the correct package

`pubspec.yaml` points to the standalone checkout:

```yaml
qriib_wesal:
  path: ../../qriib_meet
```

From this app directory that resolves to `StudioProjects/qriib_meet`, where the
SDK work lives on `qriib-wessal`. The sibling `../qriib_meet` inside
`devkit-flutter-sdk` is the older package and has a different UI.

1. Copy `lib/config.example.dart` to `lib/config.dart` if not already configured.
2. Fill in the project credentials and IDs for your test deployment.
3. Stop the running app, then run `flutter pub get` and `flutter run`.

A hot reload of the old app is insufficient after changing the package and
native plugins. The new default dock contains camera, microphone, chat,
raise hand, Record and leave. Expand its handle for sharing and camera tools.

## Chat and tool renewal

All active join examples use `lib/meeting_configuration.dart`. The SDK reads
`chat_token` from the outer JWT in `final_link?token=...` and authenticates chat
with that token. There is no manual token entry or client-side signing secret.
Tool renewal/hand commands use `tool_token` from the same link.

The test app explicitly selects the reference tool's production endpoints:

- Chat: `https://api-chat.qriib.live`
- Tool/renewal: `wss://api.qriib.live/ws`

Override them when testing another deployment:

```sh
flutter run \
  --dart-define=QRIIB_CHAT_SERVICE_URL=https://your-chat.example \
  --dart-define=QRIIB_TOOL_RENEWAL_WS_URL=wss://your-tool.example/ws
```

An explicitly empty define disables its service. URLs must be trusted HTTPS
(chat) or WSS (tool), without embedded credentials, query or fragment.
The SDK never takes a service endpoint from decoded token claims.

If a final link has no `chat_token`, chat remains disabled and the console shows
`Meeting chat: unavailable`. A connection failure produces `connect_error`.
Obtain a fresh link from a chat-enabled deployment to test messaging. Event logs
contain names only. Public/private messages and chat token renewal are provided
by the SDK once the service connects.

## Recording

This checkout uses the standalone SDK's V5 recording API, configured through the
project client. The older `QRIIB_RECORDER_BASE_URL` override is not used. Recording
requires the room ID, tool token and server permission. Its control is visible
in the primary dock and disabled when recording access is unavailable.

## Checks

```sh
flutter analyze
flutter test
flutter build apk --debug
```

## Extended meeting tools

The local `qriib_wesal` dependency includes Meeting tools in the expanded dock:
moderation, waiting room, permissions, shared videos/links, livestream, captions
and preferences. Chat includes a file picker and image gallery. Polls UI,
Whiteboard and Shared Notepad are intentionally excluded.

`lib/meeting_configuration.dart` configures the existing Qriib production
chat/tool/recorder endpoints and enables the embedded iOS broadcast extension.
Android PiP is enabled on the Activity. Rebuild the app completely after pulling
these native dependencies; hot reload alone does not register native plugins.

For physical iOS screen sharing, use your signing team and enable the same
App Group for Runner and QriibBroadcast. Simulator builds verify compilation,
not ReplayKit capture or provisioning. Other applications can use the SDK's
`tool/install_ios_broadcast.rb` script to configure their own target.
