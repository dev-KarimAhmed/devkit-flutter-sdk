# Qriib Meet: secure collaborative whiteboard design

**Status:** Approved for implementation
**Date:** 2026-08-10

## Goal

Add a collaborative whiteboard to the embedded Qriib meeting experience.
The whiteboard must be backed by a server: it persists and synchronizes board
content, authenticates participants, and enforces whether each participant can
edit. `qriib_meet` is a client of that service; it is not the authority for
board data or permissions.

The first release is intentionally limited to opening and closing a board,
viewing shared changes, drawing with a pen, choosing colours, erasing, and
clearing the board when the server grants that permission.

## Non-goals

- A frontend-only canvas or peer-to-peer board state.
- Shipping an API key, signing secret, or privileged token in `qriib_meet`.
- Copying the existing tool's client-side HS256 JWT signing implementation.
- Advanced V2 editor capabilities in this release: shapes, text, image
  insertion, laser pointer, pages, or native bridge controls.
- Exposing WebView, HTTP-client, media-engine, or whiteboard-vendor types in
  the public API.

## Security finding

The existing `vconnct-meeting-tool` Whiteboard V2 client signs whiteboard JWTs
locally using an HS256 secret and sends a separate API key for configuration
updates. That pattern is unsuitable for a hosted Flutter package because both
values can be extracted from a compiled application. It must not be ported to
`qriib_meet`.

## Server contract

The existing Whiteboard service at `whiteboard.dragonteam.dev` is the intended
backend. It needs a Qriib-authorized endpoint that creates a short-lived
whiteboard session. The endpoint path below is the proposed contract and must
be confirmed by the backend before implementation.

```http
POST /api/session
Authorization: Bearer <meeting access token>
Content-Type: application/json
```

```json
{
  "room_id": "room-id",
  "name": "Participant name",
  "theme": "dark",
  "language": "ar"
}
```

The server derives the participant identity, `can_edit`, moderator privileges,
and any room-level board locks from its trusted meeting identity and
authorization data; the client does not submit any of those values as a trusted
decision.

Success response:

```json
{
  "whiteboard_url": "https://whiteboard.dragonteam.dev/#token=<short-lived-token>",
  "expires_at": "2026-08-10T12:00:00Z",
  "can_edit": true,
  "can_clear": true
}
```

The service must validate the bearer token, issue and validate its own
short-lived board token, persist board content by `room_id`, broadcast changes
to authorized participants, and reject mutations from view-only users. It must
also expose server-authorized clear-board behavior, either through the embedded
board protocol or a protected service endpoint.

## Public API

`qriib_meet` continues to expose Qriib-only types. The meeting view receives a
new optional Whiteboard action. No vendor implementation types appear in
`lib/qriib_meet.dart`.

The public surface will use this shape:

```dart
class QriibWhiteboardOptions {
  const QriibWhiteboardOptions({
    this.theme = QriibWhiteboardTheme.system,
    this.languageCode,
  });

  final QriibWhiteboardTheme theme;
  final String? languageCode;
}

class QriibWhiteboardView extends StatelessWidget {
  const QriibWhiteboardView({
    required this.session,
    super.key,
  });

  final QriibWhiteboardSession session;
}
```

The final method names may be refined during implementation, but the public
contract remains Qriib-neutral: opening a board returns or pushes a
`QriibWhiteboardView`; all failures are `QriibWhiteboardException` (a
Qriib-owned meeting exception), with actionable server messages where safe.

`QriibMeetingView` owns the toolbar entry and opens the board as a full-screen
route. Closing that route returns the user to the same active meeting without
disconnecting camera, microphone, or the meeting session.

## Client architecture

Private implementation belongs under `qriib_meet/lib/src/whiteboard/`:

1. `qriib_whiteboard_client.dart` requests a board session using the package's
   existing private transport and the meeting access token.
2. `qriib_whiteboard_session.dart` holds the server-returned URL, expiry, and
   effective capabilities (`canEdit`, `canClear`).
3. `qriib_whiteboard_view.dart` hosts the authorized board URL in a private
   WebView integration, displays loading/retry/error states, and exposes only
   Qriib UI.
4. `qriib_meeting_view.dart` adds the Whiteboard toolbar action and opens the
   board route.

The service owns real-time synchronization. Flutter must not attempt to mirror
canvas state through the media room or make local permission decisions.

## Flow

1. The consumer joins a meeting through `client.meetings.join` as today.
2. The participant taps the Whiteboard action in `QriibMeetingView`.
3. Private Qriib code sends the meeting access token and local presentation
   preferences to the Whiteboard session endpoint.
4. The backend authenticates the participant, evaluates room/user permissions,
   and returns a short-lived authorized board URL and effective capabilities.
5. `QriibWhiteboardView` opens that URL in the embedded board client.
6. The whiteboard backend synchronizes and persists drawing operations for all
   authorized participants.
7. Closing the board returns to the still-connected meeting. Leaving or ending
   the meeting closes the board route first and then performs normal meeting
   cleanup.

## Error handling

- Missing meeting identity/token, malformed session responses, unauthorized
  board access, and WebView load failures become `QriibWhiteboardException`.
- A structured backend message is surfaced when present; signing secrets,
  bearer tokens, and raw authorization headers are never logged or included in
  a public error.
- A view-only session renders normally but hides/disables drawing and clear
  controls based on backend capabilities.
- An expired session shows a retry action that requests a fresh server session;
  it never tries to mint a token locally.

## Dependencies and publication

- The package may add a hosted WebView dependency if one is not already
  available. It must not add a path or Git dependency on `meet_tool`.
- It must not contain the existing whiteboard JWT secret or API key.
- Public exports must contain no vendor types or vendor-specific configuration.
- The feature remains Flutter-only, consistent with `qriib_meet`'s existing
  embedded media implementation.

## Verification

1. Unit-test the session request, response parsing, expiry/retry behavior, and
   Qriib-owned error translation using a mocked transport.
2. Widget-test the Whiteboard toolbar action, loading state, view-only state,
   clear permission state, close-to-meeting behavior, and user-facing errors.
3. Test an authorized editor and an authorized viewer on two devices against a
   non-production board environment; verify synchronized drawing and denied
   mutations for the viewer.
4. Test Android and iOS builds and manual navigation from an active meeting to
   the board and back.
5. Run `dart format`, `flutter analyze`, `flutter test`, and
   `flutter pub publish --dry-run` for `qriib_meet`.

## Acceptance criteria

- Board content and real-time synchronization are owned by the Whiteboard
  backend, not by a frontend-only Flutter canvas.
- `qriib_meet` ships no whiteboard signing secret or privileged API key.
- An authorized participant can open the shared board from an active meeting.
- A participant without edit permission can view but cannot draw or clear.
- A permitted participant can draw, select a colour, erase, and clear the
  board, with changes visible to other authorized participants.
- Closing the board returns to the active meeting without ending it.
- Public Qriib API and docs expose only Qriib names and Qriib-owned errors.
