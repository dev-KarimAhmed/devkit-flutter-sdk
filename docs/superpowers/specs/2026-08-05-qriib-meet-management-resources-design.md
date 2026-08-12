# Qriib Meet management resources design

## Goal

Extend `qriib_meet` so it owns the REST implementation for analytics,
projects, and recordings, and expose these capabilities through the same
`QriibMeetClient` used for rooms and meetings. The consumer and the test app
must import `qriib_meet` only; neither may use `vcloud` APIs or configure Dio.

## Scope

The feature covers these v4 endpoints:

| Resource | Public method | HTTP endpoint | Authentication |
| --- | --- | --- | --- |
| Analytics | `getAnalytics` | `GET /analytics/get_analytics` | `key` |
| Projects | `createProject` | `POST /projects/create_project` | `key`, `hash-signature` |
| Projects | `getProject` | `GET /projects/get_project` | `key`, `hash-signature` |
| Projects | `getProjects` | `GET /projects/get_projects` | `key`, `hash-signature` |
| Projects | `updateProject` | `PUT /projects/update_project/{projectId}` | `key`, `hash-signature` |
| Projects | `updateProjectStatus` | `PUT /projects/update_project_status` | `key`, `hash-signature` |
| Recordings | `getRecord` | `GET /recordings/get_record` | `key` |
| Recordings | `getRecordingLink` | `GET /recordings/get_recording_link/{recordingId}` | `key` |
| Recordings | `getRecords` | `GET /recordings/get_records` | `key` |

`updateProject` takes only `projectId` and sends `{}` as its JSON request
body, matching the supplied API contract. No unverified editable fields will
be invented.

## Public API

`QriibMeetClient` will be the sole client type and expose these resource
properties:

```dart
client.rooms;
client.meetings;
client.analytics;
client.projects;
client.recordings;
```

The new resource methods use neutral Qriib names and return
`Future<Map<String, dynamic>>`. The API documentation provides no response
schema, so generic maps preserve every server field without promising an
incorrect model.

The client accepts project credentials (`apiKey`, `secretKey`) and retains its
existing configurable base URL and coloured network logging. It creates and
owns the Dio instance, request construction, required headers, response
normalization, and lifecycle. `close()` closes only the client-owned Dio
instance.

## Internal architecture

`qriib_meet/lib/src` gains a private HTTP layer that:

1. Builds endpoint URLs below `/api/v4` from the configured base URL.
2. Adds `key` to all methods in this scope.
3. Adds `hash-signature` only to project endpoints.
4. Sends the exact HTTP method, query parameters, path parameters, and JSON
   body defined above.
5. Converts JSON-object responses to `Map<String, dynamic>`.
6. Converts Dio/server failures into the package's public neutral exception
   type, retaining HTTP status and API `message` where supplied.

The logger remains internal to `qriib_meet`, uses `PrettyDioLogger`, and must
not log credential headers or request bodies.

## Test application

`v4_simple_testapp` will keep endpoint implementations in separate feature
files and add three dashboard sections:

- Analytics: one page for analytics by room ID.
- Projects: one page per create, read-one, list, update, and status operation.
- Recordings: one page per record-by-room, recording-link, and list-by-project
  operation.

Each page uses the existing `EndpointPage` shell: labeled input fields, a
single action, loading/error state, and formatted response shown through
`SelectableText` so a user can copy only a selected fragment.

## Error handling

All resource methods throw a Qriib-owned exception, never a `DioException` or
`vcloud` type. When the server returns a structured error such as
`{ "message": "Client room ID already exists", "status": false }`, the
exception message exposes that server message. It also preserves the HTTP
status and the response map for callers that need diagnostic detail.

## Verification

1. Unit-test every resource's HTTP method, URL, query, body, and header
   selection using Dio's mock adapter/interceptor approach.
2. Test response-map conversion and structured error conversion.
3. Widget-test every new endpoint page's required inputs and invocation.
4. Run `dart format`, `flutter analyze`, and `flutter test` for both
   `qriib_meet` and `v4_simple_testapp` when dependencies are resolvable.
5. Confirm `rg -n "package:vcloud|vcloud:" qriib_meet v4_simple_testapp`
   returns no production dependency on `vcloud` after the migration.

## Constraints

- Do not change the meeting-tool integration.
- Do not add invented endpoint fields or typed response models without API
  schemas.
- Do not expose Dio types through the public API.
- Do not hard-code credentials in the SDK or test app.
