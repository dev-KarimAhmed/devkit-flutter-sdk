# Qriib Meeting Style Overrides Design

## Goal

Give Flutter developers a simple, typed way to restyle the built-in Qriib meeting screen—its app bar, controls, participant tiles, panels, dialogs, and feedback states—without rebuilding meeting behavior or accessing QriibKit internals.

## Scope

- Add a `style` field to `QriibMeetingUiConfig`.
- Preserve every existing builder field as an optional advanced extension point.
- Keep no-style behavior pixel-equivalent to the current default meeting UI.
- Extend the test app's meeting example to demonstrate style settings separately from advanced builders.

## Public API

`QriibMeetingUiConfig` gains `QriibMeetingStyle? style`. A non-null style contains optional sub-styles:

- `QriibMeetingAppBarStyle`: background/foreground colors, title text or title resolver, title style, back icon, back icon color, back tooltip, and show-back-button flag.
- `QriibMeetingControlsStyle`: layout spacing plus one `QriibMeetingControlStyle` for microphone, camera, participants, and leave.
- `QriibMeetingControlStyle`: enabled/disabled icons, background and foreground colors, icon size, tooltip, and `ButtonStyle`.
- `QriibMeetingParticipantTileStyle`: surface and border colors, border width/radius, participant-name text style/padding, and no-video icon/color.
- `QriibMeetingSurfaceStyle`: common background, foreground, border, and radius values used by the participants panel, leave dialog, loading, and error states.

All fields are nullable. When a property is absent, the current default is used. If both a style value and a legacy top-level visual field are supplied, the explicit `style` value wins; builders retain final render precedence for their corresponding component.

## Rendering Behavior

The SDK continues to own joining, permissions, state streaming, media lifecycle, exit confirmation flow, and route dismissal. The default app bar uses the internal safe leave flow for its back button. Default controls continue to call only `QriibMeetingActions` internally.

During rendering, `QriibMeetingView` resolves a component's style, then renders the existing default component with those values. A supplied advanced builder replaces that styled default component entirely. Therefore, a developer can change an icon or button shape with data only, while still being able to replace a component when needed.

## Test-App Example

`CustomizedVideoMeetingPage` will add selectors for the built-in style API: accent palette, app-bar back icon and visibility, individual control icons/colors/shapes, participant-tile radius/border, and panel/dialog surface colors. It will keep one clearly labeled advanced-builders option to demonstrate that builders are not required for normal branding.

## Compatibility and Verification

- Existing `QriibMeetingUiConfig` constructors, existing colors, and all builders remain source-compatible.
- Unit/widget tests cover default fallback, style precedence, custom app-bar back routing, each control state, participant tiles, panels/dialogs, and builder precedence.
- `qriib_meet` and `v4_simple_testapp` run formatting, analysis, and tests; the test app also builds an Android debug APK.

## Non-goals

- Do not expose QriibKit rooms, tracks, tokens, or permission implementation.
- Do not introduce a whole-screen builder in this change.
- Do not change the meeting network protocol or server APIs.
