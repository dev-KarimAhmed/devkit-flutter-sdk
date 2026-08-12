# Qriib Dark Premium Meeting Default Design

**Date:** 2026-08-11  
**Status:** Approved for planning

## Goal

Replace the plain built-in `QriibMeetingView` presentation with a polished
dark Qriib meeting experience. Consumers that provide no UI configuration get
the new default automatically; consumers using `QriibMeetingUiConfig` retain
the same override points and safe Qriib-only actions.

## Visual Direction

- Use a deep slate/near-black background with a restrained Qriib-purple accent.
- Keep video content visually dominant through larger rounded tiles, subtle
  borders, and a readable name pill over the lower edge.
- Present actions in a floating bottom control dock, with clear selected,
  inactive, and destructive states.
- Use consistently rounded premium surfaces for participant and leave panels.

## Default Screen Structure

1. **Header** — a transparent header with a clear leave/back action, room
   context derived from the existing participant count, and a compact connection
   status indicator.
2. **Video canvas** — responsive participant grid with wider tiles. A video-off
   participant receives a branded initial avatar and camera-off status rather
   than an empty surface.
3. **Controls dock** — fixed inside `SafeArea`; microphone, camera,
   participants, and leave controls use larger touch targets. The camera action
   is omitted in audio-only meetings.
4. **Supporting surfaces** — participants sheet, leave confirmation, loading,
   and action-error states inherit the same dark rounded-surface language.

## Behaviour and Compatibility

- This is a presentation-only change: joining, permissions, tracks, session
  cleanup, routes, leave/end-for-all, and media-engine boundaries remain
  unchanged.
- `QriibMeetingStyle` continues to take precedence for every field it already
  supports.
- `QriibMeetingUiConfig` builders still replace their matching default regions;
  no builder receives engine rooms, tracks, credentials, or network clients.
- Accessibility remains functional: controls retain tooltips and semantic
  meanings, and the default color contrast must remain readable on the dark
  background.

## Implementation Boundaries

- Primary changes belong in `qriib_meet/lib/src/meetings/qriib_meeting_view.dart`.
- Extend `qriib_meet/lib/src/meetings/qriib_meeting_ui.dart` only if a small,
  backwards-compatible style option is required to support a default surface.
- Do not alter the public meeting transport, QriibKit implementation, or room
  API resources.

## Validation

- Update widget tests to assert the new default header, control dock, and
  audio-only camera omission.
- Preserve tests proving custom app bar, controls, tiles, panels, errors, and
  dialogs still override the defaults.
- Run `flutter test` for `qriib_meet` and the existing `v4_simple_testapp`
  widget test after implementation.
