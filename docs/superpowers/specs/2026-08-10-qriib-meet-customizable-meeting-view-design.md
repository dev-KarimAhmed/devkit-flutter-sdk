# Qriib Meet: fully customizable meeting view design

**Status:** Approved for implementation
**Date:** 2026-08-10

## Goal

Let a Flutter developer fully brand and compose the visible Qriib meeting
experience while `qriib_meet` continues to own connection lifecycle, media
permissions, camera and microphone operations, participant state, and safe
leave/end-for-all behavior.

## Problem

`QriibMeetingView` currently renders a fixed dark `Scaffold`, participant grid,
app bar, bottom controls, participants sheet, and leave confirmation. A host
application can neither align the meeting with its own product design nor
replace visible components without forking the package.

## Non-goals

- Exposing QriibKit, upstream media, WebRTC, or engine room/track types.
- Making the host application responsible for connecting/disconnecting the
  room, requesting permissions, or disposing media resources.
- Giving a builder direct access to raw end-for-all HTTP credentials.
- Changing the Whiteboard backend scope.

## Public API

`QriibMeetings.join` gains a backward-compatible optional `ui` parameter:

```dart
await client.meetings.join(
  context: context,
  finalLink: finalLink,
  roomId: roomId,
  ui: const QriibMeetingUiConfig(
    accentColor: Color(0xFF6D5DFB),
  ),
);
```

`QriibMeetingView` accepts the same optional configuration. Omitting it keeps
the package's default UI and behavior unchanged.

```dart
class QriibMeetingUiConfig {
  const QriibMeetingUiConfig({
    this.backgroundColor,
    this.surfaceColor,
    this.accentColor,
    this.dangerColor,
    this.textStyle,
    this.appBarBuilder,
    this.participantTileBuilder,
    this.controlsBuilder,
    this.participantsSheetBuilder,
    this.leaveDialogBuilder,
    this.loadingBuilder,
    this.errorBuilder,
    this.emptyVideoBuilder,
  });
}
```

The configuration provides both token-level styling and full widget slots.
Slots are optional and independently replace their default portion of the
screen.

## Neutral builder contexts

Each builder receives only public Qriib value types and widgets:

- `QriibMeetingChromeContext`: current `QriibMeetingState`, participant count,
  safe `QriibMeetingActions`, and the default chrome widget where relevant.
- `QriibParticipantTileContext`: `QriibMeetingParticipant`, whether it is the
  local participant, a ready-to-place Qriib video widget, and a ready-to-place
  fallback widget. The video widget renders internally and never exposes a raw
  media track.
- `QriibMeetingControlsContext`: state, actions, and a ready-to-place default
  controls row.
- `QriibMeetingExitContext`: whether end-for-all is available and safe actions.
- `QriibMeetingErrorContext`: a neutral `QriibMeetException` and retry action
  when retrying is valid.

`QriibMeetingActions` is the only way a custom UI invokes protected meeting
operations:

```dart
abstract class QriibMeetingActions {
  Future<void> setCameraEnabled(bool enabled);
  Future<void> setMicrophoneEnabled(bool enabled);
  Future<void> requestLeave();
  Future<void> requestEndForAll();
  void showParticipants();
}
```

The action object runs the same permission checks, server calls, disconnection,
route cleanup, and error translation as the default UI. A consumer can build
its own button but cannot bypass those safeguards.

## Customizable regions

1. **Screen shell:** colours and base typography, or a custom app bar.
2. **Participant tile:** complete layout around the supplied internal video or
   fallback widget; name, badges, reactions, and local-user treatment are
   application controlled.
3. **Controls:** complete replacement of the mic/camera/participants/leave
   row. The developer may use default controls as a child or render an entirely
   new layout with `QriibMeetingActions`.
4. **Participants panel:** custom bottom sheet or side panel, built from the
   supplied participant state and safe actions.
5. **Exit confirmation:** custom dialog/sheet. It returns a Qriib exit intent;
   the SDK performs the selected operation after the UI dismisses.
6. **Loading, errors, and no-video state:** custom branded states with a
   package-provided retry action where applicable.

## Data and lifecycle flow

1. The host calls `client.meetings.join(..., ui: config)`.
2. `QriibMeetings` connects its private session exactly as it does today and
   passes `config` to `QriibMeetingView`.
3. The view listens to the existing `QriibMeetingSession.states` stream.
4. On every state update, the view selects a custom builder when supplied or a
   default Qriib component otherwise.
5. A custom control calls an action on `QriibMeetingActions`.
6. The SDK validates permission/room state, executes the private session
   operation, updates the stream, and handles terminal navigation exactly once.

## Default UI and backward compatibility

All new parameters are nullable/optional. Existing applications that call
`join` or instantiate `QriibMeetingView` without a UI configuration retain the
same controls and navigation behavior. The default implementation is composed
through the same public-neutral contexts so custom and default paths use the
same lifecycle code.

## Error handling and accessibility

- Builder exceptions are caught at the view boundary and replaced by a neutral
  Qriib error state rather than crashing/disconnecting the meeting.
- All default controls retain semantic labels and at least 48x48 logical-pixel
  touch targets.
- The default layout remains responsive for narrow, landscape, and safe-area
  constrained screens. Custom builders receive constraints/safe-area context
  but control their own layout.
- `QriibMeetException` messages are safe for display; raw engine exceptions are
  never supplied to builders.

## Verification

1. Unit-test the public configuration defaults and every action delegate.
2. Widget-test default fallback UI, each replacement builder, and a fully
   customized screen composed from all slots.
3. Widget-test custom exit UI: leave and end-for-all each invoke their safe
   SDK action once and close the route once.
4. Test that a custom participant tile can place the supplied video widget
   without importing internal engine types.
5. Run `flutter analyze`, `flutter test`, Android/iOS builds, and
   `flutter pub publish --dry-run`.
6. Scan public exports/signatures to confirm no `qriibkit`, `livekit`, WebRTC,
   or raw engine types appear.

## Acceptance criteria

- A developer can replace the app bar, participant tile, controls, participant
  panel, exit UI, loading UI, error UI, and no-video UI.
- A developer can define colours, typography, and icons without replacing a
  whole region.
- Every custom control uses Qriib-owned actions and preserves safe media/session
  lifecycle behavior.
- Existing consumers receive the unchanged default meeting UI when no
  configuration is passed.
- The public API contains no engine-specific types.
