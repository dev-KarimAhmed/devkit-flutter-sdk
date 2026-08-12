# Room API Widget Examples Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add standalone, loading-aware widget examples for all public Qriib room API operations.

**Architecture:** A shared `example_support.dart` provides the UI/action lifecycle, ID generation, response extraction, and meeting navigation. Each one-operation widget passes its API closure into that helper and never imports `main.dart`.

**Tech Stack:** Flutter and the public `qriib_meet` API.

### Task 1: Add shared example support

**Files:**
- Create: `v4_simple_testapp/lib/examples/example_support.dart`
- Modify: `v4_simple_testapp/lib/examples/quick_vroom.dart`

- [ ] Add `ExampleRequestButton` with `Future<void> Function()` action, internal loading state, disabled repeated taps, progress indicator, and error SnackBar.
- [ ] Add `newClientRoomId()`, `meetingDetailsFromResponse()`, and `openMeetingFromResponse()` using only public Qriib types.
- [ ] Update the reference widget to import this support file and preserve quick-video creation plus automatic join.
- [ ] Run: `cd v4_simple_testapp && flutter analyze`.

### Task 2: Add room creation and invitation examples

**Files:**
- Create: `quick_aroom.dart`, `invitation_link.dart`, `scheduled_vroom.dart`, `scheduled_aroom.dart`

- [ ] Create one stateless example widget per file, each accepting `required QriibMeetClient qriib`.
- [ ] Quick audio/video examples generate a new client room ID on each press and open the meeting from `final_link`.
- [ ] Scheduled examples use a future ISO-8601 `startAt` and print the server response.
- [ ] Invitation example calls `createInvitationLink(roomId:, role:)` and prints the response.

### Task 3: Add management and inspection examples

**Files:**
- Create: `end_room.dart`, `past_rooms.dart`, `active_room_info.dart`, `active_rooms_info.dart`, `join_room.dart`, `room_status.dart`, `start_scheduled_room.dart`

- [ ] Each file invokes exactly one matching `qriib.rooms` method through `ExampleRequestButton`.
- [ ] `join_room.dart` and `start_scheduled_room.dart` open the returned meeting link; all others print the formatted response.
- [ ] Use explicit replaceable constants for room/project/user inputs.

### Task 4: Verify examples

**Files:**
- Verify: `v4_simple_testapp/lib/examples/`

- [ ] Run: `cd v4_simple_testapp && dart format lib/examples && flutter analyze && flutter test && flutter build apk --debug`.
- [ ] Commit: `git add v4_simple_testapp/lib/examples && git commit -m "feat: add room API widget examples"`.
