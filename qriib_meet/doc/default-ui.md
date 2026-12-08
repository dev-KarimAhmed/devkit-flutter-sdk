# Meeting-tool default UI

`QriibMeetingConfiguration()` uses the vconnct meeting-tool presentation:
dark surfaces, the title/timer capsule, circular camera/mic/chat/hand/record/leave
buttons, an expandable tool dock, rounded participant tiles, speaking borders,
nameplates, deterministic avatar colors and styled public/private chat.

Geist is bundled for Latin text, Almarai for Arabic UI and Readex Pro for Arabic
avatar initials. Fonts work offline. Their OFL licenses ship in `assets/fonts`.
The SDK scopes its Material theme to its own views.

## Keep the defaults

```dart
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

const config = QriibMeetingConfiguration(title: 'Design review');
// Pass config as the configuration when joining, or to QriibMeetingView.
```

The chat action requires configured chat services. Set
`trustedChatServiceEndpoint` to use the `chat_token` in the final link, or supply
an explicit `chat` configuration with a token provider. The button appears
once a chat credential is available and remains visible during a disconnect.
Raise/lower hand requires
the configured trusted tool connection; its state follows connection changes
and host lowering.
Hide either with `showChatControl: false` or `showRaiseHandControl: false`.
The controls do not create service credentials or grant server permissions.
See [service setup](events-chat-renewal.md).

The expanded dock includes Meeting tools: participant moderation, waiting room,
permissions, shared content, livestream, captions and settings. See
[meeting tools](meeting-tools.md) for setup and customization. Polls UI,
Whiteboard and Shared Notepad are excluded; no reaction picker is added.

## Customize the built-in layout

Record is in the primary dock immediately before Leave. It never starts
recording automatically. It is disabled with a configurable
`texts.recordingUnavailable` tooltip if recording service/room credentials
are missing; the server still authorizes commands.

Set `showRecordingControl: false` to hide it. Move
`QriibMeetingControl.recording` between `ui.primaryControls` and
`ui.secondaryControls` to change its position. Customize its icons with
`theme.recordingOnIcon` / `recordingOffIcon`, labels through `texts`, or
replace its entire button with `controlBuilder` while keeping
`action.onPressed` for the SDK's guarded start/stop behavior.

```dart
final config = QriibMeetingConfiguration(
  theme: const QriibMeetingTheme(
    primaryColor: Color(0xFF00897B),
    activeControlColor: Color(0xFFB2DFDB),
    onActiveControlColor: Colors.black,
    tileColor: Color(0xFF152323),
    fontFamily: 'MyAppFont',
  ),
  ui: const QriibMeetingUi(
    controlSize: 48,
    controlIconSize: 24,
    tileRadius: 16,
    showControlLabels: true,
    primaryControls: [
      QriibMeetingControl.microphone,
      QriibMeetingControl.camera,
      QriibMeetingControl.screenShare,
      QriibMeetingControl.leave,
    ],
    secondaryControls: [
      QriibMeetingControl.chat,
      QriibMeetingControl.raiseHand,
      QriibMeetingControl.recording,
      QriibMeetingControl.participants,
    ],
  ),
);
```

Import Flutter's material library for `Color`, `Colors` and widget examples.
Control order, sizes, dock width/height, expansion, labels, tile radii/gap,
stage padding, gallery columns/aspect ratio, self-view size and sheet radius
are exposed by `QriibMeetingUi`. Visibility/capability checks still apply to
reordered controls. Increase `dockHeight` when using unusually large controls.
Colors, text styles, fonts and icons are exposed by `QriibMeetingTheme`;
localize tooltips, labels and messages through `QriibMeetingTexts`.

## Replace or decorate any region

| Scope | API |
| --- | --- |
| Whole meeting / overlays | `viewBuilder` |
| Stage / gallery / self-view | `stageBuilder` |
| Participant tile | `participantBuilder` |
| Header | `topBarBuilder` |
| Entire dock | `controlsBuilder` |
| Individual action | `controlBuilder` |
| Chat panel | `chatBuilder` |
| Participant list | `participantsBuilder` |
| Device picker | `audioDevicesBuilder` |
| Leave confirmation | `leaveConfirmationBuilder` |
| Prejoin | `QriibPreJoinConfiguration.builder` |

New region builders receive `(context, state, session, defaultChild)`.
Return `defaultChild` to retain the built-in region or wrap it to decorate it.
Existing tile/header/dock builders retain their original signatures.

```dart
final config = QriibMeetingConfiguration(
  controlBuilder: (context, action, defaultControl) {
    if (action.id != QriibMeetingControl.leave) return defaultControl;
    return FilledButton(
      onPressed: action.onPressed,
      child: Text(action.label),
    );
  },
  stageBuilder: (context, state, session, defaultStage) => Stack(
    fit: StackFit.expand,
    children: [
      defaultStage,
      const Positioned(top: 90, left: 24, child: Text('My brand')),
    ],
  ),
);
```

`QriibMeetingControlData` exposes the current icon, label, active/busy state,
badge and guarded callback. Keep `action.onPressed` to retain SDK action
handling, callbacks and leave confirmation. A null callback means disabled.
Full replacements own their layout and accessibility. Modal builders dismiss
their route with `Navigator.pop`; a custom leave-confirmation sheet returns
`true` to leave or `false` to stay.

For deeper chat customization, return your own `QriibChatView` from
`chatBuilder`. It accepts `theme`, `texts`, `messageBuilder`,
`attachmentBuilder` and `composerBuilder`. A composer builder receives the
selected target ID, text controller, send callback and default composer.
The chat client remains session-owned; a replacement view must not dispose it.

## Preview and verification

Run the example's offline meeting demo to inspect the defaults and toggle dock
labels, compact sizes, themes and custom region builders. Live chat/hand actions
need the corresponding services.

Widget coverage includes compact and expanded docks, chat, a custom theme,
custom region callbacks, narrow phones, landscape and RTL. Visual snapshots
are in `test/ui/goldens`; run `flutter test` to check them. Regenerate snapshots
only after reviewing intentional UI changes with:

```sh
flutter test test/ui/meeting_tool_ui_test.dart --update-goldens
```
