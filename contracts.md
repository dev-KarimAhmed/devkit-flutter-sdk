# Qriib SDK Public Contracts

**Status:** Draft — documentation only  
**Scope:** v1 public contracts and reference-only routes

## 1. Cross-Language Naming

| Canonical operation | Flutter | TypeScript | Python |
|---|---|---|---|
| Resource access | `client.rooms` | `client.rooms` | `client.rooms` |
| Method naming | `createQuickVideoRoom` | `createQuickVideoRoom` | `create_quick_video_room` |
| Request fields | Dart named parameters mapped to API field names | API-shaped object fields | Snake-case keyword arguments mapped to API field names |
| Failure type | `QriibException` family | `QriibError` family | `QriibError` family |

## 2. Shared Public Types

| Type | Fields / meaning |
|---|---|
| `ProjectCredentials` | `apiKey: String`, `secretKey: String`; required for project-scoped operations. |
| `OrganizationCredentials` | `apiKey: String`, `secretKey: String`; required for project-management operations. |
| `QriibClientOptions` | Optional base URL, timeout, project credentials, organization credentials, and opt-in safe diagnostics. |
| `RoomMetadata` | `room_title`; optional `welcome_message`; optional `room_features.room_duration`. |
| `UserInfo` | `name`; optional `role`, `is_admin`, `is_hidden`. A supplied role serializes as `user_metadata.role`. |
| `RawApiResponse` | An unmodified JSON object returned by the API. It is the default return type where a stable schema is not confirmed. |
| `QriibError` | Safe message, error category, HTTP status when available, and safe server details. |

## 3. Client Construction Contract

| Contract | Required input | Result |
|---|---|---|
| Construct a client | At least one credential scope. | A reusable client exposing `projects`, `rooms`, `analytics`, and `recordings`. |
| Combined scopes | Both project and organization credentials. | Valid configuration; each method selects its declared scope. |
| Missing scope | Invoke a method without its required scope. | Local configuration error; no network request. |
| TypeScript runtime policy | A Secret Key-bearing client. | Supported only in Node.js, serverless, and edge runtimes. Browser and web worker initialization fails with no bypass. SSR and React Native are unclassified. |

## 4. v1 Project Methods — Organization Scope

| Canonical method | Parameters | Return type | HTTP operation |
|---|---|---|---|
| `createProject` | `organizationId: String`, `projectName: String`; `limits` is reference-only pending schema confirmation. | `RawApiResponse` | `POST /projects/create_project` |
| `getProject` | `projectId: String`. | `RawApiResponse` | `GET /projects/get_project?project_id={projectId}` |
| `getProjects` | `organizationId: String`. | `RawApiResponse` | `GET /projects/get_projects?organization_id={organizationId}` |
| `updateProject` | `projectId: String`; at least one of `defaultProject: Boolean`, `webhookUrl: String`, `logoutUrl: String`, `roomFeatures: List<Object>`, `defaultLockSettings: Object`. | `RawApiResponse` | `PUT /projects/update_project/{projectId}` |
| `updateProjectStatus` | `projectId: String`, `status: "active" | "inactive"`. | `RawApiResponse` | `PUT /projects/update_project_status?project_id={projectId}` |

**Project response note:** [BLOCKED - Pending backend confirmation: OQ-03] The known examples include `message`, `status`, `project`, and `projects`, but stable response object fields and nullability are not confirmed. v1 must preserve unknown fields rather than inventing typed models.

## 5. v1 Room Methods — Project Scope

| Canonical method | Parameters | Return type | HTTP operation |
|---|---|---|---|
| `createQuickAudioRoom` | `projectId`, `clientRoomId`, `metadata`; optional room values listed below. | `RawApiResponse` | `POST /rooms/create_quick_audio_room` |
| `createQuickVideoRoom` | `projectId`, `clientRoomId`, `metadata`; optional room values listed below. | `RawApiResponse` | `POST /rooms/create_quick_video_room` |
| `createScheduledAudioRoom` | `projectId`, `clientRoomId`, `startAt`, `metadata`; optional room values listed below. | `RawApiResponse` | `POST /rooms/create_schedule_audio_room` |
| `createScheduledVideoRoom` | `projectId`, `clientRoomId`, `startAt`, `metadata`; optional room values listed below. | `RawApiResponse` | `POST /rooms/create_schedule_video_room` |
| `startScheduledRoom` | `roomId`; optional `name`. | `RawApiResponse` | `POST /rooms/start_schedule_room` |
| `createInvitationLink` | `roomId`, `role: "host" | "moderator" | "attendee"`. | `InvitationAccessResponse` | `POST /rooms/create_invitation_link` |
| `joinRoom` | `roomId`, `userInfo: UserInfo`. | `JoinRoomResponse` | `POST /rooms/join_room` |
| `endRoom` | `roomId`. | `RawApiResponse` | `POST /rooms/end_room` |
| `fetchPastRooms` | `projectId`; optional `roomIds: List<String>`, `from: Integer`, `limit: Integer`, `orderBy: "ASC" | "DESC"`. | `RawApiResponse` | `POST /rooms/fetch_past_rooms` |
| `getActiveRoomInfo` | `roomId`. | `RawApiResponse` | `GET /rooms/get_active_room_info?room_id={roomId}` |
| `getActiveRoomsInfo` | No parameters. | `RawApiResponse` | `GET /rooms/get_active_rooms_info` |
| `getRoomStatus` | `roomId`. | `RawApiResponse` | `GET /rooms/room_status?room_id={roomId}` |

### Room creation parameter note

`name`, `moderatorId`, `maxParticipants`, `emptyTimeout`, `metadata.welcomeMessage`, and `metadata.roomDuration` are known request fields. [BLOCKED - Pending backend confirmation: OQ-03] Their final required/optional status and accepted representations must not be tightened beyond the confirmed backend schema.

### Meeting and invitation response options

#### `InvitationAccessResponse`

- **Option A — pending confirmation:** `{ invitation_link: String, status?: Boolean }`
- **Option B — pending confirmation:** `{ invitation_url: String, status?: Boolean }`
- [BLOCKED - Pending backend confirmation: OQ-02] No canonical invitation access-field name is defined for v1.

#### `JoinRoomResponse`

- **Option A — pending confirmation:** `{ joined: Boolean, final_link?: String, status?: Boolean, msg?: String }`
- **Option B — pending confirmation:** `{ joined: Boolean, status?: Boolean, msg?: String }` with no meeting access value.
- [BLOCKED - Pending backend confirmation: OQ-02] `final_link` guarantee, raw URL format, expiry, and permission semantics are not a finalized public contract.

#### Quick-room and scheduled-room-start responses

- **Option A — pending confirmation:** `{ room_id: String, status: Boolean | String, message?: String, final_link?: String }`
- **Option B — pending confirmation:** `{ room_id: String, status: Boolean | String, message?: String }`
- [BLOCKED - Pending backend confirmation: OQ-02] The operations that guarantee `final_link` are not confirmed.

## 6. v1 Analytics Methods — Project Scope

| Canonical method | Parameters | Return type | HTTP operation |
|---|---|---|---|
| `getAnalytics` | `roomId: String`. | `AnalyticsResponse` | `GET /analytics/get_analytics?room_id={roomId}` |

`AnalyticsResponse` is `{ data: Object, status: Boolean }` for the evidenced outer envelope. [BLOCKED - Pending backend confirmation: OQ-03] The fields inside `data` are not a stable SDK contract.

## 7. v1 Recording Methods — Project Scope

| Canonical method | Parameters | Return type | HTTP operation |
|---|---|---|---|
| `getRecord` | `roomId: String`. | `RecordingResponse` | `GET /recordings/get_record?room_id={roomId}` |
| `getRecordingLink` | `recordingId: String`. | `RecordingLinkResponse` | `GET /recordings/get_recording_link/{recordingId}` |
| `getRecords` | `projectId: String`. | `RecordingListResponse` | `GET /recordings/get_records?project_id={projectId}` |

`RecordingResponse` is evidenced as `{ data: Object, status: Boolean }`; known `data` fields include `room_id` and `url`.

`RecordingListResponse` is evidenced as `{ count: Integer, items: List<Object> }`; known item fields include `id`, `created_at`, and `url`.

#### `RecordingLinkResponse`

- **Option A — pending confirmation:** JSON payload containing recording metadata or a signed URL.
- **Option B — pending confirmation:** Binary response with a content type and optional filename.
- [BLOCKED - Pending backend confirmation: OQ-03] The SDK must not select a JSON or binary public return type until the backend confirms the endpoint response contract.

## 8. Reference-Only Routes — Out of Scope for v1

The following four routes appear in local source evidence but are not v1 public methods and must not be exposed by the v1 contract.

| Route | Reference request shape | v1 status |
|---|---|---|
| `POST /branding` | Multipart `project_id`; optional logo/image files. | Out of scope for v1. |
| `PATCH /branding` | Same multipart request shape. | Out of scope for v1. |
| `GET /webhook/get_room_events/{room_id}` | Path `room_id`. | Out of scope for v1. |
| `POST /webhook/get_room_events/{room_id}` | Path/body `room_id`, `user_info`. | Out of scope for v1. |

## 9. Documentation-Only Usage Patterns

These examples describe the intended public shape; they are not implementation code.

| Language | Project operation pattern | Room operation pattern |
|---|---|---|
| Flutter | Construct a client with organization credentials, then call `client.projects.createProject(...)`. | Construct a client with project credentials, then call `client.rooms.createQuickVideoRoom(...)`. |
| TypeScript | Construct a server-only `QriibClient` with organization credentials, then call `client.projects.createProject(...)`. | Construct a server-only `QriibClient` with project credentials, then call `client.rooms.createQuickVideoRoom(...)`. |
| Python | Construct `QriibClient` with organization credentials, then call `client.projects.create_project(...)`. | Construct `QriibClient` with project credentials, then call `client.rooms.create_quick_video_room(...)`. |
