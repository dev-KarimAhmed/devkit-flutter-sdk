# Qriib-Owned Room Integration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Remove the `vcloud` dependency by moving the required V4 room client into `qriib_meet` under Qriib-only names.

**Architecture:** `QriibMeetClient` creates and owns a private Dio-backed `QriibApiTransport`. `QriibRooms` calls this transport using Qriib-owned models. The meeting engine, permissions, and final-link parsing remain unchanged.

**Tech Stack:** Flutter/Dart, Dio, crypto HMAC-SHA256, PrettyDioLogger, flutter_test.

## Global Constraints

- Remove `vcloud` from manifest, public exports, source imports, tests, and README.
- Do not add a path or git dependency on `vcloud_flutter_sdk`.
- Export Qriib-only client, credentials, room models/resources, and API exceptions.
- Retain room method names and `Future<Map<String, dynamic>>` returns; delete VCloud typed-response helpers.
- Sign GET requests using V4 path plus query and writes using exact serialized JSON; send `key` and Base64 HMAC-SHA256 `hash-signature`.
- Do not place credentials, final links, or real room data in tracked files.

---

### Task 1: Add Qriib public values and exceptions

**Files:**
- Create: `lib/src/core/qriib_credentials.dart`
- Create: `lib/src/core/qriib_api_exception.dart`
- Create: `lib/src/rooms/qriib_room_models.dart`
- Modify: `lib/qriib_meet.dart`
- Test: `test/core/qriib_api_exception_test.dart`
- Test: `test/rooms/qriib_room_models_test.dart`

**Interfaces produced:** `QriibProjectCredentials`, `QriibOrganizationCredentials`, `QriibApiException`, `QriibValidationException`, `QriibAuthenticationException`, `QriibNotFoundException`, `QriibRateLimitException`, `QriibRoomMetadata`, `QriibUserInfo`, `QriibInvitationRole`, and `QriibPastRoomsOrder`.

- [ ] **Step 1: Write failing tests**

Add tests that verify `QriibRoomMetadata(roomTitle: 'Daily', welcomeMessage: 'Welcome', roomDuration: 60).toJson()` yields `room_title`, `welcome_message`, and `room_features: {room_duration: 60}`. Add an exception test proving `QriibValidationException('Client room ID already exists', statusCode: 400, response: {'status': false})` retains all values.

- [ ] **Step 2: Verify failure**

Run `flutter test test/core/qriib_api_exception_test.dart test/rooms/qriib_room_models_test.dart`. Expected: compile failure because types do not exist.

- [ ] **Step 3: Implement types**

Create immutable credentials and exceptions with message/status/response. Metadata must emit `room_title`, optional `welcome_message`, and optional `room_features.room_duration`. User info must emit name, optional `is_admin`/`is_hidden`, and optional `user_metadata.role`. Export these files and remove the vcloud export.

- [ ] **Step 4: Verify and commit**

Run `flutter test test/core/qriib_api_exception_test.dart test/rooms/qriib_room_models_test.dart`; expected PASS. Commit all Task 1 files with message `feat: add qriib-owned room API types`.

### Task 2: Add internal signed V4 transport

**Files:**
- Create: `lib/src/http/qriib_request_signer.dart`
- Create: `lib/src/http/qriib_api_transport.dart`
- Test: `test/http/qriib_request_signer_test.dart`
- Test: `test/http/qriib_api_transport_test.dart`

**Interfaces produced:** private `QriibCredentialScope { organization, project }`, `QriibRequestSigner.sign(secretKey:, method:, requestTarget:, rawBody:)`, and `QriibApiTransport.request(scope:, method:, path:, queryParameters:, data:)`.

- [ ] **Step 1: Write failing transport tests**

Use a Dio `InterceptorsWrapper` to capture `RequestOptions` and resolve synthetic responses. Test a GET signs exactly `/api/v4/rooms/room_status?room_id=room-1`; a project POST sends project `key`, non-empty `hash-signature`, and exact JSON; organization scope sends organization key; 400/401/404/429 map to Qriib validation/authentication/not-found/rate-limit exceptions.

- [ ] **Step 2: Verify failure**

Run `flutter test test/http/qriib_request_signer_test.dart test/http/qriib_api_transport_test.dart`. Expected: compile failure because transport/signer do not exist.

- [ ] **Step 3: Implement signer and transport**

Use `crypto` HMAC-SHA256 and Base64. GET/DELETE signatures cover the request target; POST/PUT signatures cover a once-serialized JSON body. Default base URL is `https://api.qriib.dev/api/v4`; host-only URLs receive `/api/v4`. Select credentials by scope; map service `message` or `error` and HTTP statuses to Task 1 errors. Do not export HTTP source files.

- [ ] **Step 4: Verify and commit**

Run `flutter test test/http/qriib_request_signer_test.dart test/http/qriib_api_transport_test.dart`; expected PASS. Commit Task 2 files with message `feat: add signed qriib API transport`.

### Task 3: Replace VCloud facade with Qriib client and rooms

**Files:**
- Modify: `lib/src/qriib_meet_client.dart`
- Modify: `lib/src/rooms/qriib_rooms.dart`
- Modify: `lib/qriib_meet.dart`
- Modify: `test/qriib_meet_client_test.dart`
- Modify: `test/rooms/qriib_rooms_test.dart`

**Interfaces produced:** `QriibMeetClient.withProjectCredentials(apiKey:, secretKey:, baseUrl:, enableNetworkLogging:)` and `withCredentials(organization:, project:, baseUrl:, enableNetworkLogging:)`. `QriibRooms` retains its current invitation, quick/scheduled audio/video, start/join/end/status, active-room, and past-room methods with map responses.

- [ ] **Step 1: Rewrite tests with Qriib types**

Replace every VCloud constructor/model with Qriib types. Assert a project-scoped Qriib client exposes `QriibRooms`; assert `withCredentials()` with no scopes throws `ArgumentError`; test exact V4 paths and bodies, including `fetchPastRooms(projectId: ...)`.

- [ ] **Step 2: Verify failure**

Run `flutter test test/qriib_meet_client_test.dart test/rooms/qriib_rooms_test.dart`. Expected: failure until source stops using VCloud types.

- [ ] **Step 3: Implement Qriib client and room resource**

Delete `QriibMeetClient(VCloudClient)` and `_ownedVCloud`. Create Dio internally, add PrettyDioLogger only when enabled, construct transport, initialize rooms plus unchanged meetings, and make `close()` close transport. Replace `RoomsResource delegate` with project-scope V4 calls. Include create optional fields only if supplied. Delete `endRoomResponse`, `joinRoomResponse`, and `startScheduledRoomResponse` because they expose legacy VCloud types.

- [ ] **Step 4: Verify and commit**

Run `flutter test test/qriib_meet_client_test.dart test/rooms/qriib_rooms_test.dart`; expected PASS. Commit Task 3 files with message `refactor: make qriib meet own room APIs`.

### Task 4: Remove dependency and validate hosted package boundary

**Files:**
- Modify: `pubspec.yaml`
- Modify: `README.md`
- Modify: `CHANGELOG.md`
- Modify: remaining tests only if they retain VCloud names

- [ ] **Step 1: Update manifest and documentation**

Remove `vcloud`; retain `dio` and `pretty_dio_logger`; add `crypto` if absent. Replace VCloud/V4 README names, remove local vcloud override guidance, and document `QriibMeetClient.withProjectCredentials(apiKey: 'YOUR_PROJECT_API_KEY', secretKey: 'YOUR_PROJECT_SECRET_KEY')`. Add a CHANGELOG entry for the Qriib-only breaking API cleanup.

- [ ] **Step 2: Refresh resolution and static removal gate**

Run `flutter pub get`, then search `lib test README.md pubspec.yaml` for `package:vcloud`, `VCloud`, and `V4`. Expected: successful resolution and zero matches.

- [ ] **Step 3: Run quality gates**

Run `flutter analyze`; `flutter test`; and `dart pub publish --dry-run`. Expected: no analyzer issues, all tests pass, and no dependency-related publication error/warning.

- [ ] **Step 4: Commit**

Commit manifest, docs, tests, and source with message `chore: remove vcloud dependency from qriib meet`.

## Self-Review

- Tasks 1–3 deliver all public types, signing, transport, client, and rooms needed by the specification.
- Task 4 removes the dependency and verifies the hosted-package boundary.
- Every Task 3 input type is defined in Tasks 1–2.
