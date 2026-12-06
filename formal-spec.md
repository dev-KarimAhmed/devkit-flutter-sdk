# Qriib SDK Formal Specification

**Status:** Draft — automation-oriented behavioral contract  
**Scope:** v1 only

## Notation

- **Given** states a precondition.
- **When** states one observable event.
- **Then** states an automatable result.
- A blocked row intentionally has no final assertion until backend confirmation.

## SDK-F01 — Client Configuration and Authentication

| ID | Given | When | Then |
|---|---|---|---|
| F01-01 | A client has project credentials. | A project-scoped method is invoked. | The request uses the project `key` and project Secret Key signature. |
| F01-02 | A client has organization credentials. | A project-management method is invoked. | The request uses the organization `key` and organization Secret Key signature. |
| F01-03 | A client has both credential scopes. | Methods from both scopes are invoked. | Each request selects the scope declared by its method. |
| F01-04 | A required scope is missing. | A method requiring that scope is invoked. | A local configuration error is returned and no HTTP request occurs. |
| F01-05 | A GET/DELETE target contains an encoded query. | `hash-signature` is generated. | The HMAC input equals the transmitted `/api/v4` path plus encoded query. |
| F01-06 | A JSON POST/PUT/PATCH body is serialized. | `hash-signature` is generated. | The HMAC input equals the exact transmitted JSON string. |
| F01-07 | Signing input contains CRLF or surrounding whitespace. | Signature generation occurs. | Input is normalized to LF and trimmed before Base64 HMAC-SHA256. |
| F01-08 | A TypeScript client has a Secret Key and runs browser-like. | It is initialized. | Initialization fails before any request and no bypass exists. |
| F01-09 | A TypeScript client has a Secret Key and runs in Node.js, serverless, or approved edge runtime. | It is initialized. | Initialization succeeds. |

## SDK-F02 — Project Management

| ID | Given | When | Then |
|---|---|---|---|
| F02-01 | Organization credentials, organization ID, and project name are present. | `createProject` is called. | `POST /projects/create_project` is sent with those body fields. |
| F02-02 | Organization credentials and project ID are present. | `getProject` is called. | `GET /projects/get_project` is sent with encoded `project_id`. |
| F02-03 | Organization credentials and organization ID are present. | `getProjects` is called. | `GET /projects/get_projects` is sent with encoded `organization_id`. |
| F02-04 | Organization credentials, project ID, and one supported update field are present. | `updateProject` is called. | `PUT /projects/update_project/{projectId}` sends only supplied supported fields. |
| F02-05 | No supported project update field is present. | `updateProject` is called. | Local validation fails and no request occurs. |
| F02-06 | Organization credentials, project ID, and a valid status are present. | `updateProjectStatus` is called. | The update-status PUT sends `project_id` and the status body. |
| F02-B01 | A stable typed project response is required. | A project response is decoded. | [BLOCKED - Pending backend confirmation: OQ-03] |

## SDK-F03 — Room Lifecycle and Meeting Access

| ID | Given | When | Then |
|---|---|---|---|
| F03-01 | Project credentials, project ID, client room ID, and room title are present. | `createQuickAudioRoom` is called. | JSON POST targets `/rooms/create_quick_audio_room`. |
| F03-02 | Project credentials, project ID, client room ID, and room title are present. | `createQuickVideoRoom` is called. | JSON POST targets `/rooms/create_quick_video_room`. |
| F03-03 | Project credentials, project ID, client room ID, start time, and room title are present. | `createScheduledAudioRoom` is called. | JSON POST targets `/rooms/create_schedule_audio_room` and includes `start_at`. |
| F03-04 | The same scheduled inputs are present. | `createScheduledVideoRoom` is called. | JSON POST targets `/rooms/create_schedule_video_room` and includes `start_at`. |
| F03-05 | Any known optional room fields are supplied. | A room creation method is called. | Supplied fields use documented API names. |
| F03-B01 | A disputed creation field is omitted. | Client-side validation is evaluated. | [BLOCKED - Pending backend confirmation: OQ-03] |
| F03-06 | Project credentials, room ID, and allowed invitation role are present. | `createInvitationLink` is called. | JSON POST targets `/rooms/create_invitation_link` with `room_id` and role. |
| F03-B02 | An invitation response is decoded. | The shareable value is selected. | [BLOCKED - Pending backend confirmation: OQ-02] |
| F03-07 | Project credentials, room ID, and user name are present. | `joinRoom` is called. | JSON POST targets `/rooms/join_room` with `user_info.name`. |
| F03-08 | A join role is supplied. | `joinRoom` serializes the request. | Role is placed in `user_info.user_metadata.role`. |
| F03-B03 | A join response contains or omits a meeting link. | The response is exposed. | [BLOCKED - Pending backend confirmation: OQ-02] |
| F03-09 | Project credentials and room ID are present. | `startScheduledRoom` is called. | JSON POST targets `/rooms/start_schedule_room`; name is included only when supplied. |
| F03-B04 | A scheduled-start response contains or omits a meeting link. | The response is exposed. | [BLOCKED - Pending backend confirmation: OQ-02] |
| F03-10 | Project credentials and room ID are present. | `endRoom` is called. | JSON POST targets `/rooms/end_room` with `room_id`. |
| F03-11 | Project credentials and room ID are present. | `getActiveRoomInfo` or `getRoomStatus` is called. | The matching GET path includes encoded `room_id`. |
| F03-12 | Project credentials are present. | `getActiveRoomsInfo` is called. | GET targets `/rooms/get_active_rooms_info` with no request parameters. |
| F03-13 | Project credentials and project ID are present. | `fetchPastRooms` is called. | JSON POST targets `/rooms/fetch_past_rooms` and includes supplied pagination/filter fields. |
| F03-B05 | Room response fields or pagination semantics are typed. | The response is decoded. | [BLOCKED - Pending backend confirmation: OQ-03] |

## SDK-F04 — Analytics

| ID | Given | When | Then |
|---|---|---|---|
| F04-01 | Project credentials and room ID are present. | `getAnalytics` is called. | GET targets `/analytics/get_analytics` with encoded `room_id`. |
| F04-02 | The response has `data` and `status`. | It is returned. | The outer envelope is preserved. |
| F04-B01 | Inner analytics fields are typed. | The data object is decoded. | [BLOCKED - Pending backend confirmation: OQ-03] |

## SDK-F05 — Recordings

| ID | Given | When | Then |
|---|---|---|---|
| F05-01 | Project credentials and room ID are present. | `getRecord` is called. | GET targets `/recordings/get_record` with encoded `room_id`. |
| F05-02 | Project credentials and project ID are present. | `getRecords` is called. | GET targets `/recordings/get_records` with encoded `project_id`. |
| F05-03 | Project credentials and recording ID are present. | `getRecordingLink` is called. | GET targets `/recordings/get_recording_link/{recordingId}`. |
| F05-B01 | A recording-link response is returned. | The SDK selects a JSON or binary return type. | [BLOCKED - Pending backend confirmation: OQ-03] |
| F05-B02 | Recording item fields or pagination are typed. | The list is decoded. | [BLOCKED - Pending backend confirmation: OQ-03] |

## SDK-F06 — Unified Error Contract

| ID | Given | When | Then |
|---|---|---|---|
| F06-01 | The server returns 400 or 422. | The SDK maps the response. | A validation error preserves status and safe details. |
| F06-02 | The server returns 401 or 403. | The SDK maps the response. | An authentication/authorization error preserves status and safe details. |
| F06-03 | The server returns 404. | The SDK maps the response. | A not-found error preserves status and safe details. |
| F06-04 | The server returns 429. | The SDK maps the response. | A rate-limit error is returned; parse `Retry-After` only when valid. |
| F06-05 | A network, timeout, 5xx, or unknown failure occurs. | The SDK maps the response. | A safe SDK error is returned and no automatic retry occurs. |
| F06-B01 | Backend-specific error codes are mapped. | An error payload is decoded. | [BLOCKED - Pending backend confirmation: OQ-03] |

## SDK-F07 — Diagnostics and Privacy

| ID | Given | When | Then |
|---|---|---|---|
| F07-01 | Diagnostics are disabled. | A request completes or fails. | No SDK diagnostics are emitted. |
| F07-02 | Diagnostics are enabled. | A request/response is reported. | API keys, Secret Keys, signatures, meeting links, and meeting tokens are redacted. |
| F07-03 | An exception is exposed. | Its string or structured representation is read. | It contains no API secret, signature, raw meeting link, or decoded token. |
| F07-04 | A raw meeting link is returned. | Method documentation is read. | It warns callers not to log, insecurely persist, or expose the value. |

## SDK-F08 — Cross-Language Contract Parity

| ID | Given | When | Then |
|---|---|---|---|
| F08-01 | A v1 method exists in one language. | Parity is evaluated. | An equivalent canonical operation exists in Flutter, TypeScript, and Python. |
| F08-02 | Equivalent signing input is used in all languages. | Signatures are generated. | Each language produces the same Base64 HMAC-SHA256 output. |
| F08-03 | Equivalent invalid input or HTTP status occurs. | Errors are mapped. | Each language maps it to the same canonical category. |
| F08-B01 | Meeting-link public result behavior is compared. | Parity is evaluated. | [BLOCKED - Pending backend confirmation: OQ-02] |
| F08-B02 | Typed response models are compared. | Parity is evaluated. | [BLOCKED - Pending backend confirmation: OQ-03] |

## SDK-F09 — Distribution and Recovery

| ID | Given | When | Then |
|---|---|---|---|
| F09-01 | A public change is classified as breaking. | A release version is chosen. | The major version increments. |
| F09-02 | A public compatible feature is added. | A release version is chosen. | The minor version increments. |
| F09-03 | A compatible defect is fixed. | A release version is chosen. | The patch version increments. |
| F09-04 | A published release is defective. | Recovery begins. | Adoption is paused, an advisory is issued, and a corrected immutable release is published. |
