# Audio-Only Meetings Design

## Goal

Make a quick audio room join exactly like a quick video room join while
removing camera capability and every video control from the meeting tool.

## Data Flow

`CreateQuickAudioRoomPage` creates its room, reads `final_link`, and calls
`QriibMeetings.join(audioOnly: true)`. Quick video leaves this optional value
at its `false` default. Qriib forwards the value to
`MeetingIntegrationDataModel.audioOnly`, which the tool passes into pre-join
and room UI.

## Behaviour

When `audioOnly` is true:

- Pre-join does not initialize or request camera permission.
- Pre-join hides camera preview, video toggle, and camera-switch controls.
- The in-meeting bottom controls/dock hide the camera toggle.
- The room does not request camera permission or publish a camera track.
- Microphone, participant, speaker/audio, and leave controls behave normally.

When false, current video-meeting behaviour remains unchanged.

## API

```dart
Future<void> QriibMeetings.join({
  required BuildContext context,
  required String finalLink,
  String? userName,
  String? userImage,
  bool audioOnly = false,
  VoidCallback? onDisconnected,
});
```

`MeetingIntegrationDataModel` adds `required bool audioOnly` to make the
engine signal explicit and impossible to infer incorrectly from credentials.

## Verification

- Unit tests cover the default and true values of the integration model.
- Qriib API-contract tests cover the optional `audioOnly` argument.
- Test-app widget tests cover quick-audio navigation after its successful
room-create result.
- `flutter test`, `flutter analyze`, and Android debug builds pass for the
tool, Qriib package, and test app.
