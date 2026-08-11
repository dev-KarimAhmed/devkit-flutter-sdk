# Room API Widget Examples Design

## Goal

Provide copyable Flutter widget examples for every public room operation in
`v4_simple_testapp/lib/examples/`, using `quick_vroom.dart` as the reference.

## Structure

`example_support.dart` owns the premium `TestButton`, UUID-style
`newClientRoomId()`, response parsing, and safe automatic meeting navigation.
Each operation receives a `QriibMeetClient`, has one public widget, and calls
exactly one `qriib.rooms` method. It does not import `main.dart`.

## Behavior

Room creation, joining, and scheduled-room start read `final_link` from the
response and call `qriib.meetings.join`. Read and management examples present
their response through a callback or `debugPrint`, making them usable as a
small reference widget without a dashboard dependency.

Every example is stateful while a request is active: its button shows a compact
progress indicator, becomes disabled to prevent duplicate API calls, and
returns to its normal state in `finally`. `QriibApiException` and
`QriibMeetException` are reported through a caller-provided message callback
or `ScaffoldMessenger` fallback.

## Files

- `quick_vroom.dart` (updated reference)
- `quick_aroom.dart`
- `invitation_link.dart`
- `scheduled_vroom.dart`
- `scheduled_aroom.dart`
- `end_room.dart`
- `past_rooms.dart`
- `active_room_info.dart`
- `active_rooms_info.dart`
- `join_room.dart`
- `room_status.dart`
- `start_scheduled_room.dart`
- `example_support.dart`

## Constraints

- No credentials in examples; IDs remain explicit replaceable placeholders.
- One API operation per file.
- No raw Dio calls, private SDK imports, or engine types.
