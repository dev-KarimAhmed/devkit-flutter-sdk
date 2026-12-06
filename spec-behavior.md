# Qriib SDK Behavioral Specification

**Status:** Draft — documentation only  
**Scope:** Qriib SDK v1 for Flutter, TypeScript, and Python

## Conventions

- “Client” means an SDK client configured with project credentials, organization credentials, or both.
- “Raw response” means the API payload is preserved without inventing undocumented fields.
- A method must not issue an HTTP request after a local configuration or input-validation failure.
- A blocked statement is intentionally not a requirement until backend confirmation is available.

## SDK-F01 — Client Configuration and Authentication

1. If a client has valid project credentials, when it invokes a project-scoped operation, then it sends the project API key in `key` and signs using the project Secret Key.
2. If a client has valid organization credentials, when it invokes a project-management operation, then it sends the organization API key in `key` and signs using the organization Secret Key.
3. If a client has both credential scopes, when it invokes an operation, then it selects the scope declared by that operation and does not reject the combined configuration.
4. If the required scope is absent, when an operation is invoked, then the client returns a local configuration error before sending a request.
5. If a request is `GET` or `DELETE`, when the client creates `hash-signature`, then it signs the transmitted `/api/v4` path and encoded query string.
6. If a request is JSON `POST`, `PUT`, or `PATCH`, when the client creates `hash-signature`, then it signs the exact serialized JSON body sent on the wire.
7. If a signing input contains CRLF or surrounding whitespace, when it is signed, then CRLF is normalized to LF and surrounding whitespace is trimmed before Base64 HMAC-SHA256 calculation.
8. If a TypeScript client is configured with a Secret Key in a browser-like runtime, when the client is initialized, then it fails before any request with a clear configuration error and provides no bypass option.
9. If a TypeScript Secret Key-bearing client runs in Node.js, serverless, or an approved edge runtime, when it is initialized, then it is allowed to initialize normally.
10. If TypeScript is used in SSR or React Native, when compatibility is requested, then support status is not assumed. It requires a separate runtime decision.

## SDK-F02 — Project Management

1. If organization credentials and `organization_id` plus `project_name` are supplied, when `createProject` is called, then the SDK sends `POST /projects/create_project` using organization scope.
2. If organization credentials and `project_id` are supplied, when `getProject` is called, then the SDK sends `GET /projects/get_project?project_id=...` using organization scope.
3. If organization credentials and `organization_id` are supplied, when `getProjects` is called, then the SDK sends `GET /projects/get_projects?organization_id=...` using organization scope.
4. If organization credentials, `project_id`, and at least one supported update field are supplied, when `updateProject` is called, then the SDK sends `PUT /projects/update_project/{project_id}` using organization scope.
5. If no supported update field is supplied, when `updateProject` is called, then the SDK returns a local validation error and sends no request.
6. If organization credentials, `project_id`, and `active` or `inactive` are supplied, when `updateProjectStatus` is called, then the SDK sends `PUT /projects/update_project_status?project_id=...` with `{"status": ...}` using organization scope.
7. [BLOCKED - Pending backend confirmation: OQ-03] If a project response is parsed into a typed result, when undocumented response fields are present or absent, then the typed field set and nullability cannot be specified until the backend schema is confirmed.

## SDK-F03 — Room Lifecycle and Meeting Access

### Room creation

1. If project credentials, `project_id`, `client_room_id`, and room metadata with `room_title` are supplied, when `createQuickAudioRoom` is called, then the SDK sends JSON `POST /rooms/create_quick_audio_room` using project scope.
2. If the same required inputs are supplied, when `createQuickVideoRoom` is called, then the SDK sends JSON `POST /rooms/create_quick_video_room` using project scope.
3. If project credentials, `project_id`, `client_room_id`, `start_at`, and room metadata with `room_title` are supplied, when `createScheduledAudioRoom` is called, then the SDK sends JSON `POST /rooms/create_schedule_audio_room` using project scope.
4. If the same scheduled-room inputs are supplied, when `createScheduledVideoRoom` is called, then the SDK sends JSON `POST /rooms/create_schedule_video_room` using project scope.
5. If optional room creation values are supplied (`name`, `moderator_id`, `max_participants`, `empty_timeout`, welcome message, or room duration), when a room is created, then the SDK serializes the supplied values using the documented request names.
6. [BLOCKED - Pending backend confirmation: OQ-03] If a caller omits a room-creation value whose required/optional status differs between local sources, when validation occurs, then the SDK must not define a final client-side requirement until the backend schema is confirmed.
7. [BLOCKED - Pending backend confirmation: OQ-02] If a quick-room or scheduled-room-start response contains `final_link`, when the SDK exposes the result, then the exact operations that guarantee this field and its contract remain pending backend confirmation.

### Invitations, joining, starting, and ending

8. If project credentials, `room_id`, and one of `host`, `moderator`, or `attendee` are supplied, when `createInvitationLink` is called, then the SDK sends JSON `POST /rooms/create_invitation_link` using project scope.
9. [BLOCKED - Pending backend confirmation: OQ-02] If an invitation response contains a shareable access value, when the SDK exposes that value, then its authoritative field name (`invitation_link` or `invitation_url`) remains pending backend confirmation.
10. If project credentials, `room_id`, and `user_info.name` are supplied, when `joinRoom` is called, then the SDK sends JSON `POST /rooms/join_room` using project scope.
11. If a join role is supplied, when `joinRoom` serializes `user_info`, then it sends the role as `user_metadata.role`; `is_admin` and `is_hidden` are included only when supplied.
12. [BLOCKED - Pending backend confirmation: OQ-02] If `joinRoom` returns a participant access value, when the SDK exposes a raw `final_link`, then its guaranteed presence, expiry, and permission semantics remain pending backend confirmation.
13. If project credentials and `room_id` are supplied, when `startScheduledRoom` is called, then the SDK sends JSON `POST /rooms/start_schedule_room`; it includes `name` only when supplied.
14. [BLOCKED - Pending backend confirmation: OQ-02] If `startScheduledRoom` returns a raw `final_link`, when callers use it to access a meeting, then field guarantee, token format, and expiry remain pending backend confirmation.
15. If project credentials and `room_id` are supplied, when `endRoom` is called, then the SDK sends JSON `POST /rooms/end_room` using project scope.

### Inspection and history

16. If project credentials and `room_id` are supplied, when `getActiveRoomInfo` is called, then the SDK sends `GET /rooms/get_active_room_info?room_id=...`.
17. If project credentials are supplied, when `getActiveRoomsInfo` is called, then the SDK sends `GET /rooms/get_active_rooms_info`.
18. If project credentials and `room_id` are supplied, when `getRoomStatus` is called, then the SDK sends `GET /rooms/room_status?room_id=...`.
19. If project credentials and `project_id` are supplied, when `fetchPastRooms` is called, then the SDK sends JSON `POST /rooms/fetch_past_rooms`; it includes supplied `room_ids`, `from`, `limit`, and `order_by` values.
20. [BLOCKED - Pending backend confirmation: OQ-03] If room responses are converted from raw payloads to stable typed room models, when optional fields differ between source evidence, then the final response model and pagination behavior remain pending backend confirmation.

## SDK-F04 — Analytics

1. If project credentials and `room_id` are supplied, when `getAnalytics` is called, then the SDK sends `GET /analytics/get_analytics?room_id=...` using project scope.
2. If the API returns the locally evidenced `{data, status}` envelope, when the SDK exposes the response, then it preserves both fields.
3. [BLOCKED - Pending backend confirmation: OQ-03] If callers require a typed analytics-data schema, when the response is decoded, then its inner fields and nullability remain pending backend confirmation.

## SDK-F05 — Recordings

1. If project credentials and `room_id` are supplied, when `getRecord` is called, then the SDK sends `GET /recordings/get_record?room_id=...` using project scope.
2. If project credentials and `project_id` are supplied, when `getRecords` is called, then the SDK sends `GET /recordings/get_records?project_id=...` using project scope.
3. If project credentials and `recording_id` are supplied, when `getRecordingLink` is called, then the SDK sends `GET /recordings/get_recording_link/{recording_id}` using project scope.
4. [BLOCKED - Pending backend confirmation: OQ-03] If `getRecordingLink` succeeds, when the SDK exposes its result, then whether the result is JSON metadata, a signed URL, or binary content remains pending backend confirmation.
5. [BLOCKED - Pending backend confirmation: OQ-03] If callers require typed recording-list items, when `getRecords` returns `items`, then full item fields and pagination semantics remain pending backend confirmation.

## SDK-F06 — Unified Error Contract

1. If the required credential scope is missing, when a method is invoked, then the SDK returns a local configuration error and sends no HTTP request.
2. If the API responds with 401 or 403, when the SDK maps the failure, then it returns an authentication/authorization category while preserving the HTTP status and safe response details.
3. If the API responds with 400 or 422, when the SDK maps the failure, then it returns a validation category while preserving the HTTP status and safe response details.
4. If the API responds with 404, when the SDK maps the failure, then it returns a not-found category.
5. If the API responds with 429, when the SDK maps the failure, then it returns a rate-limit category and exposes `Retry-After` only when supplied and parseable.
6. If a network or unknown failure occurs, when the SDK maps the failure, then it returns a safe SDK error without retrying automatically.
7. [BLOCKED - Pending backend confirmation: OQ-03] If stable backend error codes or payload fields are required, when errors are classified, then their definitive schema remains pending backend confirmation.

## SDK-F07 — Diagnostics and Privacy

1. If diagnostics are disabled, when the client makes a request, then it emits no SDK request/response diagnostic output.
2. If diagnostics are enabled, when the client emits request or response details, then API keys, Secret Keys, signatures, `final_link` values, and meeting tokens are fully redacted.
3. If an SDK exception is created, when its message and details are exposed, then it contains no API secret, signature, raw meeting link, or decoded meeting token.
4. If a raw meeting link is returned to an application, when the SDK documents the method, then it warns the caller not to log, insecurely persist, or expose the value to unauthorized users.

## SDK-F08 — Cross-Language Contract Parity

1. If a v1 resource operation is approved, when it is released, then Flutter, TypeScript, and Python expose equivalent logical parameters, credential scope, signing behavior, and error category semantics.
2. If a language uses idiomatic naming, when it exposes a method, then it maps unambiguously to the same canonical operation and request field names.
3. [BLOCKED - Pending backend confirmation: OQ-02] If meeting access is represented in public result types, when parity is verified, then `final_link` guarantees and token lifecycle semantics remain pending backend confirmation.
4. [BLOCKED - Pending backend confirmation: OQ-03] If typed response models are compared across languages, when a response field has conflicting or incomplete evidence, then parity acceptance cannot be finalized until the backend schema is confirmed.

## SDK-F09 — Distribution and Release Management

1. If a package version changes a public contract incompatibly, when it is published, then its version uses a Semantic Versioning major increment.
2. If a compatible feature is added, when it is published, then its version uses a Semantic Versioning minor increment.
3. If a compatible defect is fixed, when it is published, then its version uses a Semantic Versioning patch increment.
4. If equivalent functionality is released across all three languages, when versions are coordinated, then the packages use the same version number where practical.
5. If a published release is found defective, when rollback is initiated, then release automation is paused, affected consumers are advised, and a corrected release is published rather than replacing the immutable artifact.
