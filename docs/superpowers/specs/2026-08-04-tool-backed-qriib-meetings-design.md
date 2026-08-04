# Tool-Backed Qriib Meetings Design

## Goal

Make `qriib_meet` use `vconnct-meeting-tool` for meeting connection and UI
instead of owning a direct `livekit_client` meeting implementation.

## Dependency Boundary

`qriib_meet` replaces its direct `livekit_client` dependency with the local
monorepo dependency:

```yaml
meet_tool:
  path: ../vconnct-meeting-tool
```

This is intended for the local workspace. Because `meet_tool` is not a hosted
package, this form of `qriib_meet` is not publishable to pub.dev.

## Public API

`QriibMeetings.join` remains the app entry point:

```dart
Future<void> join({
  required BuildContext context,
  required String finalLink,
  String? userName,
  String? userImage,
  VoidCallback? onDisconnected,
});
```

`QriibMeetingConfiguration` is removed from this method. It configured the
retired Qriib-owned meeting view; the tool owns pre-join and in-meeting UI.

## Join Flow

1. Read the non-empty `token` query parameter from `finalLink` as `fullToken`.
2. Decode its JWT payload. On decoding failure, preserve the existing
   control-panel convention: supply empty `tool_token`, `livkit_token`, and
   `chat_token` values rather than throwing at decode time.
3. Create `MeetingIntegrationDataModel` with those values, `roomName: ''`,
   `invitationLink: ''`, `isProUser: true`, `langCode: 'en'`, and the optional
   supplied user values.
4. Push `ConnectMeet(embedded: true, meetingIntegrationDataModel: model)`.
5. Invoke `onDisconnected` after the tool route closes.

The tool receives the raw final-link token shape it already expects and owns
camera/microphone permission handling, pre-join, room connection, media, and
participant UI.

## Retired Active Path

`QriibMeetings.join` no longer creates `MediaMeetingEngine`,
`QriibMeetingSession`, or `QriibMeetingView`. Those internal files may remain
temporarily as unused source but are not part of the active meeting path.

## Verification

- Unit tests cover full-token extraction and decoded/invalid token mapping.
- A widget test verifies `join` pushes the tool adapter route without exposing
  a direct LiveKit type.
- `flutter test`, `flutter analyze`, and `flutter build apk --debug` pass for
  `qriib_meet` and `v4_simple_testapp`.
