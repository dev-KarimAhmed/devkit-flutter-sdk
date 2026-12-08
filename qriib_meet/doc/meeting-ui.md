# Qriib Wiisaal meeting UI and public sessions

Use `package:qriib_wiisaal/qriib_wiisaal.dart` for every type on this page. Supported
hosts are Android and iOS. **Examples target Qriib Wiisaal `^1.0.0`.**
The older `qriib_meet` 0.2.1 has a different join/recording API and does not include this
pre-join API or V5 recording start/stop. Its V4 recording retrieval methods are
not the recording members described here. See the [README](../README.md) for
installation, permission setup, and joining.

## Default layout

- **Top bar:** title/timer capsule, audio route and participant count. Hiding
  it moves audio and participants to the expanded dock.
- **Dock:** six circular icon buttons in camera, microphone, chat, raise-hand,
  recording, leave order. Tap/swipe the handle to expand sharing,
  camera flip and the optional layout switch. Visibility flags and session
  capabilities still apply. Small screens scroll the row instead of shrinking
  touch targets. See [default UI customization](default-ui.md) for the
  configurable order, geometry, visual tokens and region builders.
- **Speaker view:** active screen share takes priority over a pinned tile,
  then the currently/recently speaking remote, then the first remote (or local
  participant when alone). Long-press to pin/unpin. A draggable self-view snaps
  to a corner.
- **Gallery view:** equal tiles, or a shared-screen spotlight with the other
  participants in a filmstrip. The grid uses one column alone, two on phones,
  or three on wide screens with at least three people. Swipe or enable the
  view-mode button to switch. Speaker view shows only the stage and self-view;
  other participants are available in gallery view.
- **Tiles:** initials when camera video is unavailable, participant names,
  speaking highlight, muted-microphone badge, and poor/lost connection warning.
  A shared screen takes precedence over the participant's camera. The local
  participant label appends “(You)” when a real name is available.

Dock tooltips and accessibility labels change with media state (Mute/Unmute,
Stop/Start Video, Share/Stop Share). Primary buttons are icon-only by default;
set `ui.showControlLabels` to show labels. Enabled media uses a light fill with
black icons, inactive media uses dark fill, and Leave is red. The participants sheet shows
mic/camera state and identifies screen presenters; it scrolls and is capped at
60% of screen height. Chat appears when the chat service obtains a credential.
The hand button is disabled until its service is available. Chat opens the
public/private chat view; see [events, chat and renewal](events-chat-renewal.md). The default UI
does not render a whiteboard.

The top/bottom bars hide after five seconds by default. Tap the stage to toggle
them. `controlsAutoHideDelay: null` disables **automatic** hiding only; tapping
can still hide them. The participants sheet reveals the controls when closed.
While bars are hidden the stage, gallery and self-view expand into the vacated
space; interacting with a bar restarts the timer. The timer measures this view's elapsed time, not a server-authoritative room age.

## Configuration reference

Every `QriibMeetingConfiguration` field is optional:

| Field | Default | Behavior |
| --- | --- | --- |
| `title` | `'Meeting'` | Default header title |
| `theme` | `QriibMeetingTheme()` | Default UI colors/styles/icons |
| `ui` | `QriibMeetingUi()` | Dock order, sizes, tile geometry and sheet radius |
| `showChatControl`, `showRaiseHandControl` | `true` | Optional service controls |
| `trustedChatServiceEndpoint` | `null` | Use the outer final-link chat token with this trusted HTTPS endpoint |
| `controlBuilder` | `null` | Replace/decorate an action using its guarded callback |
| `viewBuilder`, `stageBuilder`, `chatBuilder` | `null` | Replace/decorate a complete region |
| `participantsBuilder`, `audioDevicesBuilder`, `leaveConfirmationBuilder` | `null` | Replace/decorate modal content |
| `showTopBar` | `true` | Show top region; default utilities move down when false |
| `showParticipantNames` | `true` | Default tile labels |
| `showCameraControl` | `true` | Camera toggle |
| `showMicrophoneControl` | `true` | Microphone toggle |
| `showScreenShareControl` | `true` | Share toggle |
| `showRecordingControl` | `true` | Primary recording toggle; disabled without recording access |
| `showRecordingStoppedMessage` | `true` | Notify on observed recording stop; text uses `texts.recordingStopped` |
| `showSwitchCameraControl` | `true` | Flip camera when supported and enabled |
| `showAudioDeviceControl` | `true` | Audio-route picker when supported |
| `showLeaveControl` | `true` | Default Leave button |
| `showParticipantsList` | `true` | Participants control/sheet |
| `showViewModeToggle` | `false` | Speaker/gallery button |
| `showMeetingTimer` | `true` | Elapsed-time text |
| `confirmLeave` | `true` | Default Leave asks for confirmation |
| `initialViewMode` | `QriibMeetingViewMode.speaker` | Opening layout |
| `enableViewModeSwipe` | `true` | Allow horizontal layout swipe |
| `controlsAutoHideDelay` | `Duration(seconds: 5)` | Timer delay; `null` disables timer only |
| `videoAvailable` | `true` | Set false for audio-only joining: skip camera permission and initial capture |
| `preJoin` | `QriibPreJoinConfiguration()` | Optional preview configuration |
| `participantBuilder` | `null` | Replace a participant tile |
| `topBarBuilder` | `null` | Replace the top region |
| `controlsBuilder` | `null` | Replace the bottom controls region |
| `onCameraChanged` | `null` | After default camera control completes |
| `onMicrophoneChanged` | `null` | After default microphone control completes |
| `onScreenShareChanged` | `null` | After default share control completes |
| `onLeaveRequested` | `null` | `FutureOr<bool>` decision replacing default confirmation |

`enableViewModeSwipe: false` alone does not lock the layout if
`showViewModeToggle` is true. Hiding controls is not authorization and does not
stop media. `videoAvailable: false` is the audio-only join policy: it skips camera
permission and starts without camera publishing. Microphone permission remains
required. Media controls in custom layouts should honor the same policy.
Keep pre-join disabled for camera-free audio joining: the built-in preview
starts camera and microphone capture independently of `videoAvailable`.

`onLeaveRequested` overrides `confirmLeave`; return `false` to cancel. This
hook applies to the built-in Leave action, not every navigator/system-back
operation. Own your app's navigation policy if it needs a universal guard.
Media callbacks receive `(session, enabled)` and report the requested value
from the default UI. They are not general state subscriptions: direct session
calls and remote/system changes do not invoke them. In particular, declining
Android sharing can complete without error while the callback receives `true`.
Observe `session.state` for actual current state.

### Theme fields

`QriibMeetingTheme` has these optional fields:

- Colors: `backgroundColor`, `surfaceColor`, `primaryColor`, `dangerColor`,
  `tileColor`, `speakingColor`, `foregroundColor`, `secondaryForegroundColor`.
- Text styles: `participantNameStyle`, `topBarTextStyle`.
- Icons: `cameraOnIcon`, `cameraOffIcon`, `microphoneOnIcon`,
  `microphoneOffIcon`, `screenShareOnIcon`, `screenShareOffIcon`,
  `switchCameraIcon`, `leaveIcon`, `galleryViewIcon`, `speakerViewIcon`,
  `participantsIcon`.
- Recording icons: `recordingOnIcon`, `recordingOffIcon`.

The theme also exposes `chromeColor`, `dockColor`, `controlColor`,
`activeControlColor`, `onActiveControlColor`, `inputColor`,
`incomingMessageColor`, `outgoingMessageColor`, `nameplateColor`,
`avatarColor`, `avatarForegroundColor`, `fontFamily`, `fontFamilyFallback`,
`avatarFontFamilyFallback`, `textTheme`, and chat/hand/audio/more/close/send/
attachment icons. Null avatar colors select the tool's deterministic palette.
The scoped Material theme does not change the host app's theme.

Customize built-in labels and messages using `QriibMeetingConfiguration.texts`
(`QriibMeetingTexts`). Set `showRecordingError: false` to suppress the default
generic recording error message and present your own app-owned UI. Recording
callbacks on the configuration distinguish HTTP command acknowledgement from
observed room status; see [recording](recording.md). Existing builders remain
available when your layout needs deeper changes.

Pre-join has its own `theme` and configurable join/device labels; setting the
meeting theme does not automatically replace the pre-join theme.

## Assemble a meeting layout

The prejoin screen lists available cameras, forwards the selected camera to
the meeting, and displays permission recovery before starting local capture.
With `QriibMeetingFeatures(languageCode: 'ar-EG')`, the built-in lobby uses
Arabic labels and right-to-left layout. Custom preview sessions can expose
camera choices through `QriibPreJoinState.videoInputs` and implement
`QriibCameraSelector` to receive selections.

The ready-made view imports the same public controls and state exposed by
`package:qriib_wiisaal/meeting_components.dart`. Use `MeetingHeader` to include
the standard meeting title, participant control and recording indicator.
Run `flutter test test/ui/meeting_parity_test.dart` to compare a complete
consumer layout with the ready-made screen before and after muting the mic
and opening the roster. Set `QRIIB_PARITY_OUTPUT` to retain the full-screen
images and pixel measurements. Each comparison allows up to 1% changed pixels.

Import `package:qriib_wiisaal/qriib_wiisaal.dart` to use `VideoTile`, `Grid`,
`Toolbar`, `ParticipantList`, `ChatPanel`, `RecordingBadge` and `Lobby`.
Use one meeting session. Listen to `session.state` for roster and recording
changes and pass its actions to your controls. A parent such as `Column`
determines the layout. Components in the same region follow the parent's
widget order.

```dart
Widget meetingStage(QriibMeetingSession session) {
  return ValueListenableBuilder<QriibMeetingState>(
    valueListenable: session.state,
    builder: (context, state, _) => Column(children: [
      RecordingBadge(status: state.recordingStatus),
      Expanded(child: Grid(
        participants: state.participants,
        tileBuilder: (context, p, compact) => VideoTile(
          participant: p, video: session.videoViewFor(p), compact: compact,
        ),
      )),
    ]),
  );
}
```

`ParticipantList(session: session)` observes the roster directly. `Toolbar`
renders the supplied primary and secondary actions. Pass the participant's
credentialed chat client and local user ID to `ChatPanel`. Before connecting,
mount `Lobby` with the preview session and handle its device selection in
`onJoin`. The host owns preview disposal.

## Replace regions without private imports

The builders receive public neutral session/participant types. The tile builder
also receives the SDK's video widget (which can be a screen share). Preserve
camera-off behavior, accessibility, and a way to leave. Custom controls must
handle their own errors, leave confirmation, and route dismissal.

This example replaces all three meeting regions. Its input is explicit, and it
uses only Flutter plus the public package import:

```dart
import 'package:flutter/material.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

QriibMeetingConfiguration customMeetingUi({required String title}) {
  return QriibMeetingConfiguration(
    title: title,
    participantBuilder: (context, participant, video, session) {
      if (participant.isScreenSharing || participant.isCameraEnabled) {
        return video;
      }
      final initial = participant.label.isEmpty
          ? '?'
          : participant.label.characters.first.toUpperCase();
      return Semantics(
        label: '${participant.label}, camera off',
        child: ColoredBox(
          color: const Color(0xFF171923),
          child: Center(child: CircleAvatar(child: Text(initial))),
        ),
      );
    },
    topBarBuilder: (context, state, session) => SafeArea(
      child: Text('$title · ${state.participants.length} participants',
          style: const TextStyle(color: Colors.white)),
    ),
    controlsBuilder: (context, state, session) => SafeArea(
      child: Wrap(
        alignment: WrapAlignment.center,
        children: [
          IconButton(
            tooltip: state.microphoneEnabled ? 'Mute' : 'Unmute',
            icon: Icon(state.microphoneEnabled ? Icons.mic : Icons.mic_off),
            onPressed: () => runMeetingAction(context,
                () => session.setMicrophoneEnabled(!state.microphoneEnabled)),
          ),
          TextButton(
            onPressed: () => runMeetingAction(context, () async {
              final leave = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Leave meeting?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Stay'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Leave'),
                    ),
                  ],
                ),
              );
              if (leave != true || !context.mounted) return;
              await session.leave();
              if (context.mounted) Navigator.of(context).pop();
            }),
            child: const Text('Leave'),
          ),
        ],
      ),
    ),
  );
}

Future<void> runMeetingAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('The meeting action could not complete.')),
    );
  }
}
```

If your custom tiles implement an audio-only presentation, apply that policy
explicitly rather than relying on the default tile's `videoAvailable` handling.
Do not cache a video widget or session beyond its lifetime. Serialize/disable
custom controls while their async actions run where repeated taps are possible.

## Public meeting session reference

`QriibMeetingSession.state` is a `ValueListenable<QriibMeetingState>`; use a
`ValueListenableBuilder` or remove any manually added listener before leaving.

| Method | Input / purpose |
| --- | --- |
| `setCameraEnabled(bool enabled)` | Publish/unpublish local camera |
| `setMicrophoneEnabled(bool enabled)` | Enable/disable local microphone |
| `setScreenShareEnabled(bool enabled)` | Start/stop OS screen capture |
| `switchCamera()` | Flip front/back when `canSwitchCameraPosition` |
| `selectAudioInput(QriibAudioDevice device)` | Select input when supported |
| `selectAudioOutput(QriibAudioDevice device)` | Select output when supported |
| `setSpeakerphoneOn(bool enabled)` | Mobile speaker routing |
| `setRecordingEnabled(bool enabled)` | Request server-side recording start/stop |
| `leave()` | Release session; does not itself pop a custom route |
| `videoViewFor(QriibMeetingParticipant participant)` | Renderer for a current participant |

All methods except `videoViewFor` return `Future<void>`.

`QriibMeetingState` exposes `participants`, `cameraEnabled`,
`microphoneEnabled`, `screenShareEnabled`, `canSwitchCameraPosition`, and the
audio fields below. Recording fields include legacy local `isRecording`,
`canControlRecording`, `recordingActionInProgress`, observed `recordingStatus`,
`recordingAwaitingConfirmation`, and `recordingOutcomeUnconfirmed`. See
[recording](recording.md) for the distinction between acceptance, observed room
state, and file readiness.

`QriibMeetingParticipant` has required `id`, `label`, `isLocal`, plus
`isScreenSharing`, `isMicrophoneEnabled`, `isCameraEnabled`, `isSpeaking`, and
`connectionQuality`. `QriibConnectionQuality` values are `unknown`, `lost`,
`poor`, `good`, and `excellent`. Participants are snapshots; use the latest
state rather than retaining old instances.

### Audio routing

State exposes `audioInputs`, `audioOutputs`, `selectedAudioInputId`,
`selectedAudioOutputId`, `speakerOn`, `canToggleSpeakerphone`, and
`canSelectSpecificDevice`. A `QriibAudioDevice` has required `id`, `label`, and
`kind` (`QriibAudioDeviceKind.input` or `.output`).

On Android/iOS the default picker uses a Speaker toggle. Wired/Bluetooth devices
and OS routing policy may take precedence. Do not promise a named-device picker
on mobile just because device lists exist in the state. Specific selection is
capability-gated; internal desktop paths do not imply desktop/web SDK support.

```dart
Future<void> toggleSpeaker(QriibMeetingSession session) async {
  final state = session.state.value;
  if (state.canToggleSpeakerphone) {
    await session.setSpeakerphoneOn(!state.speakerOn);
  }
}

Future<void> selectReportedDevices(QriibMeetingSession session) async {
  final state = session.state.value;
  if (!state.canSelectSpecificDevice) return;
  if (state.audioInputs.isNotEmpty) {
    await session.selectAudioInput(state.audioInputs.first);
  }
  if (state.audioOutputs.isNotEmpty) {
    await session.selectAudioOutput(state.audioOutputs.first);
  }
}
```

## Pre-join reference

`QriibPreJoinConfiguration` fields are `enabled` (false), `title` (null, falling
back to the meeting title), `theme` (default theme), `showDeviceSelector` (true),
and `builder` (null). `QriibPreJoinBuilder` receives
`(context, state, session, onJoin)`. Call the supplied `onJoin` after user
confirmation; cancel by popping the preview route without a result.

```dart
QriibPreJoinConfiguration customPreview({required String title}) {
  return QriibPreJoinConfiguration(
    enabled: true,
    title: title,
    builder: (context, state, session, onJoin) => Column(
      children: [
        Text(title),
        Expanded(
          child: state.cameraEnabled
              ? session.previewVideoView()
              : const Center(child: Text('Camera off')),
        ),
        TextButton(onPressed: onJoin, child: const Text('Join')),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
}
```

`QriibPreJoinSession` exposes `state`, `previewVideoView()`,
`setCameraEnabled`, `setMicrophoneEnabled`, `selectAudioInput`,
`selectAudioOutput`, `setSpeakerphoneOn`, and `dispose()`. Its
`QriibPreJoinState` has camera/microphone booleans and the same audio fields as
meeting state, but no participants, sharing, recording, or camera-flip control.

The preview starts local camera/microphone media. `QriibPreJoinResult` carries
`cameraEnabled`, `microphoneEnabled` and optional `selectedAudioInput` /
`selectedAudioOutput` devices. `join` forwards these to the new meeting session.
The speakerphone boolean and camera position are not separate result fields;
reapply supported routing preferences in the meeting when needed. There is no
pre-join front/back-camera API. Keep pre-join disabled for camera-free audio
joining.

## View/session ownership

Normally use `QriibMeetings.join`, which creates the sessions and presents:

- `QriibPreJoinView(session: ..., roomTitle: ..., configuration: ...)`;
- `QriibMeetingView(session: ..., configuration: ...)`.

These views are also exported for hosts supplying their own public-session
implementations (the [example](../example/README.md) uses fake sessions for
an offline demo). They do not create media connections themselves.

`QriibPreJoinView` pops a `QriibPreJoinResult` on Join; its caller owns preview
disposal. `QriibMeetingView` calls `session.leave()` on disposal if its built-in
leave path has not already done so. Make custom session cleanup idempotent.
Do not treat view disposal as an awaitable guarantee that all async teardown
has completed. Client `close()` releases HTTP clients, not either view/session.

## Platform limitation

The iOS Share control requires a configured, embedded Broadcast Upload Extension;
see [screen sharing](screen-sharing.md).

## Widget-test keys

These keys describe the current default implementation, not a substitute for
public session contracts:

| Key | Element |
| --- | --- |
| `qriib-meeting-top-bar`, `qriib-meeting-controls` | Bars |
| `qriib-meeting-timer` | Elapsed time |
| `qriib-toggle-microphone`, `qriib-toggle-camera`, `qriib-toggle-screen-share` | Media toggles |
| `qriib-toggle-recording` | Recording control |
| `qriib-switch-camera`, `qriib-toggle-audio-route`, `qriib-toggle-view-mode` | Utilities |
| `qriib-participants-badge`, `qriib-participants-sheet`, `qriib-participant-row-<id>` | Participants |
| `qriib-leave-meeting`, `qriib-leave-sheet`, `qriib-confirm-leave`, `qriib-cancel-leave` | Leaving |
| `qriib-view-pager`, `qriib-speaker-view`, `qriib-gallery-view` | Layout pages |
| `qriib-stage-<id>`, `qriib-self-view` | Speaker stage/self-view |
| `qriib-screen-share-spotlight`, `qriib-screen-share-filmstrip` | Share layout |
| `qriib-local-participant`, `qriib-remote-participant-<id>` | Tiles |
| `qriib-mic-muted-badge`, `qriib-connection-quality` | Tile badges |
| `qriib-audio-route-speaker`, `qriib-audio-input-<id>`, `qriib-audio-output-<id>` | Audio picker |
