# V4 REST API vs. `vcloud_flutter_sdk` Gap Analysis

**Audit scope:** the V4 REST API, API Reference, and Webhooks documentation only. The TypeScript and Python SDK documentation was intentionally excluded.

**Audit result:** The local package has 14 semantically corresponding client methods, but all call `/api/v3/...` endpoints, use a different default host, and set `key` without the V4-required `hash-signature`. There are **0 Matches, 14 Outdated endpoints, and 11 Missing endpoints**.

## Documentation conventions and limitations

- V4 API server: `https://api.qriib.dev/api/v4`.
- Every API Reference endpoint declares `key` and Base64 HMAC-SHA256 `hash-signature` headers.
- The docs explicitly identify organization-level credentials for the project endpoints. Credential scope for other endpoint groups is not specified in the endpoint pages.
- Most response sections provide examples rather than a formal response schema; this report records the published example shape.
- The repeated `hash-signature` description says the signature uses request parameters `(room_id)`, including endpoints without a `room_id` and body-based requests. The canonical signing input is therefore not specified consistently.

## Local package facts

`VCloudClient` is the only public API client; there are no resource clients such as `client.rooms` or `client.projects`.

- Default base URL: `https://v.cloudapi.vconnct.me`
- Default headers: `Content-Type: application/json` and `key`
- No method creates or attaches `hash-signature`.
- All wire paths are literal `/api/v3/...` paths.

| Dart method | Actual HTTP request | Request data | Return type |
|---|---|---|---|
| `createQuickAudioRoom({required RoomCreationRequest request})` | POST `/api/v3/rooms/create_quick_audio_room` | `project_id`, `name`, optional `client_room_id`, `moderator_id`, `max_participants`, `empty_timeout`, `metadata` | `RoomCreationResponse` |
| `createQuickVideoRoom({required RoomCreationRequest request})` | POST `/api/v3/rooms/create_quick_video_room` | Same room-creation body | `RoomCreationResponse` |
| `createScheduledAudioRoom({request, required DateTime startAt})` | POST `/api/v3/rooms/create_schedule_audio_room` | Room body plus minute-precision `start_at` | `RoomCreationResponse` |
| `createScheduledVideoRoom({request, required DateTime startAt})` | POST `/api/v3/rooms/create_schedule_video_room` | Same body; rejects past dates locally | `RoomCreationResponse` |
| `getRoomStatus({required String roomId})` | GET `/api/v3/rooms/room_status` | query `room_id` | `RoomStatusResponse` |
| `startScheduledRoom({required StartRoomRequest request})` | POST `/api/v3/rooms/start_schedule_room` | `room_id`, `name` | `StartRoomResponse` |
| `joinRoom({required JoinRoomRequest request})` | POST `/api/v3/rooms/join_room` | `room_id`, `user_info:{name,is_hidden?,is_admin?}` | `JoinRoomResponse` |
| `createInvitationLink({required CreateInvitationRequest request})` | POST `/api/v3/rooms/create_invitation_link` | `room_id`, `role: admin \| viewer` | `InvitationResponse` |
| `getActiveRoomInfo({required String roomId})` | GET `/api/v3/rooms/get_active_room_info` | query `room_id` | `ActiveRoomResponse` |
| `getActiveRoomsInfo()` | GET `/api/v3/rooms/get_active_rooms_info` | none | `ActiveRoomsResponse` |
| `endRoom({required EndRoomRequest request})` | POST `/api/v3/rooms/end_room` | `room_id` | `EndRoomResponse` |
| `fetchPastRooms({required FetchPastRoomsRequest request})` | POST `/api/v3/rooms/fetch_past_rooms` | required `room_ids`; optional `from`, `limit`, `order_by` | `FetchPastRoomsResponse` |
| `getRecording({required String roomId})` | GET `/api/v3/recordings/get_record` | query `room_id` | `GetRecordingResponse` |
| `getAnalytics({required String roomId})` | GET `/api/v3/analytics/get_analytics` | query `room_id` | `Map<String, dynamic>?` |

`_createRoom` is an internal dynamic-path POST helper. `setBaseUrl`, `setApiKey`, and `close` do not make HTTP requests.

## Endpoint comparison

| Documented REST Endpoint (method + path) | Matching Dart Method (if any) | Status | Notes |
|---|---|---|---|
| [GET `/api/v4/analytics/get_analytics`](https://developers.qriib.dev/docs/v4/openapi/analytics/get_analytics/get) | `getAnalytics` | Outdated | Required query: `room_id` UUID. Docs example response: `{data:{}, status:true}`. Package calls V3, omits HMAC, and returns untyped JSON. |
| [POST `/api/v4/branding`](https://developers.qriib.dev/docs/v4/openapi/branding/post) | — | Missing | Required body: `project_id` UUID; optional binary `fav_icon`, `logo`, `dark_logo`, `mobile_logo`, `mobile_dark_logo`. Example response: `message`, `branding`. |
| [PATCH `/api/v4/branding`](https://developers.qriib.dev/docs/v4/openapi/branding/patch) | — | Missing | Same documented body and example response as POST. |
| [POST `/api/v4/projects/create_project`](https://developers.qriib.dev/docs/v4/openapi/projects/create_project/post) | — | Missing | Organization-level credentials. Required: `organization_id:string`, `project_name:string`; optional `limits` object with four integer limits and `extra_config:object`. Example response: `message`, `status`; error may include `errors`. |
| [GET `/api/v4/projects/get_project`](https://developers.qriib.dev/docs/v4/openapi/projects/get_project/get) | — | Missing | Organization-level credentials. Required query `project_id` UUID. Response example: `project:{}`. |
| [GET `/api/v4/projects/get_projects`](https://developers.qriib.dev/docs/v4/openapi/projects/get_projects/get) | — | Missing | Organization-level credentials. Required query `organization_id` UUID. Response example: `organization`, `projects[]`; item example includes `id`, `api_key`, `secret_key`, and additional fields. |
| [PUT `/api/v4/projects/update_project/{projectId}`](https://developers.qriib.dev/docs/v4/openapi/projects/update_project/projectid/put) | — | Missing | Organization-level credentials. Required path `projectId` UUID. Optional body: `default_project`, `webhook_url`, `logout_url`, `room_features[]`, `default_lock_settings`; nested settings are booleans/integers. Response example: `message`; error variants documented. |
| [PUT `/api/v4/projects/update_project_status`](https://developers.qriib.dev/docs/v4/openapi/projects/update_project_status/put) | — | Missing | Required query `project_id` UUID; required body `status: "active" \| "inactive"`. Credential scope is not specified. Response example: `message`, `status`. |
| [GET `/api/v4/recordings/get_record`](https://developers.qriib.dev/docs/v4/openapi/recordings/get_record/get) | `getRecording` | Outdated | Required query `room_id` UUID. Docs example: `{data:{room_id,url}, status:true}`; package expects `data` to be a list. It calls V3 and omits HMAC. |
| [GET `/api/v4/recordings/get_recording_link/{recording_id}`](https://developers.qriib.dev/docs/v4/openapi/recordings/get_recording_link/recording_id/get) | — | Missing | Required path `recording_id` UUID. The page specifies auth but provides no response body/schema. |
| [GET `/api/v4/recordings/get_records`](https://developers.qriib.dev/docs/v4/openapi/recordings/get_records/get) | — | Missing | Required query `project_id` UUID. Example response: `count`, `items[]` with at least `id`, `created_at`, `url`; no formal response schema. |
| [POST `/api/v4/rooms/create_invitation_link`](https://developers.qriib.dev/docs/v4/openapi/rooms/create_invitation_link/post) | `createInvitationLink` | Outdated | Required body: `room_id:string`, `role: "host" \| "moderator" \| "attendee"`. Docs key is `invitation_link`; package sends `admin \| viewer`, expects `invitation_url`, calls V3, and omits HMAC. |
| [POST `/api/v4/rooms/create_quick_audio_room`](https://developers.qriib.dev/docs/v4/openapi/rooms/create_quick_audio_room/post) | `createQuickAudioRoom` | Outdated | Required: `project_id`, `client_room_id`, `metadata.room_title`; optional `name`, `max_participants:string\|int`, `empty_timeout:string\|int`, `metadata.welcome_message`, `metadata.room_features.room_duration`. Package additionally sends required `moderator_id`, requires fields docs mark optional, calls V3, and omits HMAC. Docs response examples are inconsistent. |
| [POST `/api/v4/rooms/create_quick_video_room`](https://developers.qriib.dev/docs/v4/openapi/rooms/create_quick_video_room/post) | `createQuickVideoRoom` | Outdated | Same request schema as quick audio. Docs success example: `{room_id, status:"created", message}`; package expects boolean `status` and optional `final_link`, calls V3, sends undocumented `moderator_id`, and omits HMAC. |
| [POST `/api/v4/rooms/create_schedule_audio_room`](https://developers.qriib.dev/docs/v4/openapi/rooms/create_schedule_audio_room/post) | `createScheduledAudioRoom` | Outdated | Required: `project_id`, `start_at:string`, `client_room_id`, `metadata.room_title`; remaining room fields optional as above. Package adds `name` and undocumented `moderator_id`, calls V3, and omits HMAC. Docs provide only a response example. |
| [POST `/api/v4/rooms/create_schedule_video_room`](https://developers.qriib.dev/docs/v4/openapi/rooms/create_schedule_video_room/post) | `createScheduledVideoRoom` | Outdated | Same documented schema as scheduled audio. Package has the same V3, authentication, and body mismatch. |
| [POST `/api/v4/rooms/end_room`](https://developers.qriib.dev/docs/v4/openapi/rooms/end_room/post) | `endRoom` | Outdated | Required body `room_id:string`; docs success example `{ended:true}`. Package calls V3, omits HMAC, and expects `{status,message}`. |
| [POST `/api/v4/rooms/fetch_past_rooms`](https://developers.qriib.dev/docs/v4/openapi/rooms/fetch_past_rooms/post) | `fetchPastRooms` | Outdated | Docs mark all fields optional: `room_ids:string[]`, `from:int`, `limit:int`, `order_by:"ASC"\|"DESC"`. Package makes `room_ids` required, calls V3, omits HMAC, and expects a V3 pagination object rather than docs’ `{rooms:[{room_id,status}]}` example. |
| [GET `/api/v4/rooms/get_active_room_info`](https://developers.qriib.dev/docs/v4/openapi/rooms/get_active_room_info/get) | `getActiveRoomInfo` | Outdated | Required query `room_id:string`; docs example `{room:{room_id,status}}`. Package calls V3, omits HMAC, and expects V3-shaped `status`, `msg`, `result`. |
| [GET `/api/v4/rooms/get_active_rooms_info`](https://developers.qriib.dev/docs/v4/openapi/rooms/get_active_rooms_info/get) | `getActiveRoomsInfo` | Outdated | No documented parameters. Docs example `{rooms:[{room_id,status}]}`. Package calls V3, omits HMAC, and reads a V3 `response` wrapper. |
| [POST `/api/v4/rooms/join_room`](https://developers.qriib.dev/docs/v4/openapi/rooms/join_room/post) | `joinRoom` | Outdated | Required: `room_id`, `user_info.name`, `user_info.user_metadata.role`; role is `host\|moderator\|presenter\|attendee`. Optional `is_admin`, `is_hidden`. Package omits `user_metadata.role`, calls V3, omits HMAC, and expects `{status,final_link}` versus docs `{joined:true}`. |
| [GET `/api/v4/rooms/room_status`](https://developers.qriib.dev/docs/v4/openapi/rooms/room_status/get) | `getRoomStatus` | Outdated | Required query `room_id:string`; docs also explicitly list `key` and `hash-signature`. Docs example `{status:"active",room_id}`; package calls V3, omits HMAC, and expects boolean status plus `message`. |
| [POST `/api/v4/rooms/start_schedule_room`](https://developers.qriib.dev/docs/v4/openapi/rooms/start_schedule_room/post) | `startScheduledRoom` | Outdated | Required body `room_id:string`; optional `name:string`. Docs example `{room_id,started:true}`. Package calls V3, omits HMAC, and expects `{status,final_link,room_id}`. |
| [GET `/api/v4/webhook/get_room_events/{room_id}`](https://developers.qriib.dev/docs/v4/openapi/webhook/get_room_events/room_id/get) | — | Missing | Required path `room_id:string`, `key`, and signature. Success example `{events:[{event,user_id}]}`. Credential scope is not specified. |
| [POST `/api/v4/webhook/get_room_events/{room_id}`](https://developers.qriib.dev/docs/v4/openapi/webhook/get_room_events/room_id/post) | — | Missing | The path contains `{room_id}`, but the page declares no path parameter and instead requires body `room_id` plus `user_info.name` and `user_metadata.role`. This is a documentation inconsistency. Success example `{joined:true}`. |

## Webhooks overview

The [Webhooks page](https://developers.qriib.dev/docs/v4/webhooks) says that webhooks support CRUD and organization, project, and room scopes, but it does not define CRUD endpoint paths or schemas. No undocumented endpoints were inferred.

For delivery verification, it specifies an `X-Signature` header containing a Base64 HMAC-SHA256 of UTF-8 JSON serialized with sorted keys. The documented events are:

`room_started`, `track_published`, `room_finished`, `track_unpublished`, `start_rtmp`, `end_rtmp`, `participant_joined`, `participant_left`, `session_ended`, `analytics_proceeded`, `start_recording`, `recording_proceeded`, and `recording_ended`.
