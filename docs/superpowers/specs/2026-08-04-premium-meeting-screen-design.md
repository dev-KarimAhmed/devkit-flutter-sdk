# Premium Meeting Screen Design

## Goal

Replace the current minimal meeting route with a polished default meeting view
while allowing a consuming application to control its visual identity, icons,
layout regions, and meeting actions without exposing provider-specific types.

## Scope

- Preserve `QriibMeetings.join` as the standard one-call join-and-navigate API.
- Add an optional `QriibMeetingConfiguration` parameter to `join`.
- Provide a dark premium default view when no configuration is supplied.
- Allow a consumer to customize colours, typography, labels, icons, visible
  controls, callbacks, participant tiles, the top bar, and the entire controls
  area.
- Expose only Qriib-named public data and session types.
- Keep media-provider imports and types inside `lib/src/engine/`.

Chat, recording, screen sharing, polls, and whiteboard controls remain outside
this change.

## Public API

```dart
Future<void> QriibMeetings.join({
  required BuildContext context,
  required String finalLink,
  String? userName,
  String? userImage,
  QriibMeetingConfiguration? configuration,
  VoidCallback? onDisconnected,
});
```

`configuration` defaults to `const QriibMeetingConfiguration()`. It does not
accept a media token, endpoint, room object, or provider-specific object.

```dart
class QriibMeetingConfiguration {
  const QriibMeetingConfiguration({
    this.theme = const QriibMeetingTheme(),
    this.showParticipantNames = true,
    this.showTopBar = true,
    this.participantBuilder,
    this.topBarBuilder,
    this.controlsBuilder,
    this.onCameraChanged,
    this.onMicrophoneChanged,
    this.onLeaveRequested,
  });
}
```

`QriibMeetingTheme` provides neutral Flutter values for the default UI:

```dart
class QriibMeetingTheme {
  const QriibMeetingTheme({
    this.backgroundColor = const Color(0xFF0B0C10),
    this.surfaceColor = const Color(0xE61A1D27),
    this.primaryColor = const Color(0xFF8B6CFF),
    this.dangerColor = const Color(0xFFFF5D73),
    this.cameraOnIcon = Icons.videocam_rounded,
    this.cameraOffIcon = Icons.videocam_off_rounded,
    this.microphoneOnIcon = Icons.mic_rounded,
    this.microphoneOffIcon = Icons.mic_off_rounded,
    this.leaveIcon = Icons.call_end_rounded,
  });
}
```

The following builder contracts allow replacement of whole regions. The video
widget is supplied as a child, so a custom participant tile can preserve the
real camera/remote-video renderer without handling engine objects.

```dart
typedef QriibParticipantBuilder = Widget Function(
  BuildContext context,
  QriibMeetingParticipant participant,
  Widget video,
  QriibMeetingSession session,
);

typedef QriibMeetingTopBarBuilder = Widget Function(
  BuildContext context,
  QriibMeetingState state,
  QriibMeetingSession session,
);

typedef QriibMeetingControlsBuilder = Widget Function(
  BuildContext context,
  QriibMeetingState state,
  QriibMeetingSession session,
);
```

`QriibMeetingSession` exposes `state`, `setCameraEnabled`,
`setMicrophoneEnabled`, and `leave`. `QriibMeetingState` contains neutral
camera/microphone booleans and a list of `QriibMeetingParticipant` values.
`QriibMeetingParticipant` exposes only `id`, `label`, and `isLocal`.

The configuration callbacks are:

- `onCameraChanged(QriibMeetingSession session, bool enabled)`
- `onMicrophoneChanged(QriibMeetingSession session, bool enabled)`
- `onLeaveRequested(QriibMeetingSession session)` returning `FutureOr<bool>`;
  returning `false` cancels the default leave action.

## Default Premium Experience

The default `QriibMeetingView` uses a dark background, rounded video tiles,
subtle borders, a compact top bar with participant count, an adaptive video
grid, participant labels over a gradient, and a floating rounded controls
surface. Camera and microphone use the configured primary colour when active;
leave uses the configured danger colour. A video-less participant displays a
neutral avatar placeholder and label.

The layout remains usable for one participant, two participants, and larger
rooms. It does not assume a fixed device orientation or screen size.

## Lifecycle and Errors

`join` still validates the final link, requests permission, connects the
session, pushes the full-screen route, and invokes `onDisconnected` when the
route returns. The view calls `onLeaveRequested` before leaving. If the
callback permits leaving, it calls `session.leave` and closes the route.

Engine failures remain mapped to existing neutral `QriibMeetException` values.
The theme, builders, callbacks, and public model classes must not reference a
media-provider package or type.

## Testing

- Widget tests cover the premium default screen, camera/microphone controls,
  leave behaviour, and an empty-video participant tile.
- Widget tests prove each supplied builder replaces its default region.
- Unit tests verify `onLeaveRequested` can cancel leaving and that the session
  wrapper delegates control methods to the internal engine session.
- `flutter test` and `flutter analyze` must pass for `qriib_meet` and the
  example application.
