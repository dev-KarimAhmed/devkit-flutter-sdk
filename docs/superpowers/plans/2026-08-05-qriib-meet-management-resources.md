# Qriib Meet management resources Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make `qriib_meet` the only SDK a Flutter consumer needs for room, meeting, analytics, project, and recording operations, then expose each new endpoint in the test app.

**Architecture:** Move the V4 signing, request preparation, error conversion, and resource implementations into `qriib_meet/lib/src/http`. `QriibMeetClient` owns this internal transport and exposes small resource facades. Retain generic response maps until the API supplies response schemas.

**Tech Stack:** Flutter/Dart 3.6+, Dio 5, `crypto` HMAC-SHA256, `pretty_dio_logger`, flutter_test.

## Global Constraints

- `qriib_meet` must have no `vcloud` dependency or production import.
- The public API must expose Qriib-owned types only, never `Dio`, `vcloud`, or V4-prefixed types.
- Analytics and recordings send `key` only; projects send both `key` and `hash-signature`.
- `updateProject(projectId:)` sends `PUT /projects/update_project/{projectId}` with JSON `{}`.
- Do not invent response models or undocumented request fields.
- Network logger configuration and all credential handling stay inside `qriib_meet`.
- The test application depends only on `qriib_meet` and keeps each endpoint in its own page file.

---

## File structure

| File | Responsibility |
| --- | --- |
| `qriib_meet/lib/src/http/qriib_api_transport.dart` | Base-URL normalization, JSON request creation, signing, headers, map conversion, and error conversion. |
| `qriib_meet/lib/src/http/qriib_request_signer.dart` | Stateless HMAC SHA-256 `hash-signature` generation. |
| `qriib_meet/lib/src/core/qriib_credentials.dart` | Public Qriib credential value objects. |
| `qriib_meet/lib/src/core/qriib_api_exception.dart` | Public neutral API exception hierarchy and response/status details. |
| `qriib_meet/lib/src/rooms/*` | Qriib-owned room request models and existing room methods, detached from VCloud. |
| `qriib_meet/lib/src/analytics/qriib_analytics.dart` | Analytics endpoint facade. |
| `qriib_meet/lib/src/projects/qriib_projects.dart` | Project endpoint facade. |
| `qriib_meet/lib/src/recordings/qriib_recordings.dart` | Recording endpoint facade. |
| `qriib_meet/lib/src/qriib_meet_client.dart` | Owns the transport and constructs all resource facades. |
| `v4_simple_testapp/lib/features/{analytics,projects,recordings}/*.dart` | One endpoint page per new API operation. |
| `v4_simple_testapp/lib/features/dashboard_page.dart` | Cross-resource grouped dashboard replacing the rooms-only dashboard. |

### Task 1: Establish Qriib-owned credentials, errors, and signing

**Files:**
- Create: `qriib_meet/lib/src/core/qriib_credentials.dart`
- Create: `qriib_meet/lib/src/core/qriib_api_exception.dart`
- Create: `qriib_meet/lib/src/http/qriib_request_signer.dart`
- Modify: `qriib_meet/lib/qriib_meet.dart`
- Modify: `qriib_meet/pubspec.yaml`
- Test: `qriib_meet/test/http/qriib_request_signer_test.dart`
- Test: `qriib_meet/test/core/qriib_api_exception_test.dart`

**Interfaces:**
- Produces `QriibProjectCredentials({required String apiKey, required String secretKey})`.
- Produces `QriibOrganizationCredentials({required String apiKey, required String secretKey})`.
- Produces `QriibApiException(String message, {int? statusCode, Object? response})` and status-specific subclasses.
- Produces `QriibRequestSigner.sign({required String secretKey, required String method, String? requestTarget, String? rawBody})`.

- [ ] **Step 1: Write failing signer tests**

```dart
test('signs a GET target including its query string', () {
  expect(
    QriibRequestSigner.sign(
      secretKey: 'secret',
      method: 'GET',
      requestTarget: '/api/v4/projects/get_project?project_id=p1',
    ),
    isNotEmpty,
  );
});

test('normalizes CRLF and surrounding whitespace before a PUT signature', () {
  final signature = QriibRequestSigner.sign(
    secretKey: 'secret', method: 'PUT', rawBody: ' \r\n{}\r\n ',
  );
  expect(signature, isNotEmpty);
});
```

- [ ] **Step 2: Run the signer test to verify it fails**

Run: `cd qriib_meet && flutter test test/http/qriib_request_signer_test.dart`

Expected: FAIL because `QriibRequestSigner` does not exist.

- [ ] **Step 3: Add public Qriib value types and signer**

```dart
class QriibProjectCredentials {
  const QriibProjectCredentials({required this.apiKey, required this.secretKey});
  final String apiKey;
  final String secretKey;
}

class QriibRequestSigner {
  static String sign({required String secretKey, required String method,
      String? requestTarget, String? rawBody}) { /* HMAC-SHA256/base64 */ }
}
```

Use `crypto: ^3.0.0`, choose `requestTarget` for GET/DELETE and `rawBody` for other methods, and export only Qriib types from `qriib_meet.dart`.

- [ ] **Step 4: Add failing API-exception tests and implement the exception hierarchy**

```dart
test('retains server status and response details', () {
  final error = QriibApiException('Duplicate room', statusCode: 409,
      response: {'message': 'Duplicate room'});
  expect(error.statusCode, 409);
  expect(error.response, {'message': 'Duplicate room'});
});
```

Implement `QriibValidationException` for 400/422, `QriibAuthenticationException` for 401/403, `QriibNotFoundException` for 404, `QriibRateLimitException` for 429, and use `QriibApiException` for remaining statuses.

- [ ] **Step 5: Format and run focused tests**

Run: `cd qriib_meet && dart format lib test && flutter test test/http/qriib_request_signer_test.dart test/core/qriib_api_exception_test.dart`

Expected: PASS.

- [ ] **Step 6: Commit the foundation**

```bash
git add qriib_meet/pubspec.yaml qriib_meet/lib qriib_meet/test
git commit -m "feat: add Qriib API signing foundation"
```

### Task 2: Build the internal Qriib HTTP transport

**Files:**
- Create: `qriib_meet/lib/src/http/qriib_api_transport.dart`
- Test: `qriib_meet/test/http/qriib_api_transport_test.dart`

**Interfaces:**
- Consumes `QriibProjectCredentials`, `QriibOrganizationCredentials`, `QriibRequestSigner`, and Dio.
- Produces `QriibApiTransport.request({required QriibCredentialScope scope, required String method, required String path, Map<String, dynamic>? queryParameters, Object? data, bool signed = true})` returning `Future<Map<String, dynamic>>`.

- [ ] **Step 1: Write failing request-capture tests**

```dart
test('uses a normalized /api/v4 base URL and key-only request', () async {
  final request = await capture((transport) => transport.request(
    scope: QriibCredentialScope.project, method: 'GET',
    path: '/analytics/get_analytics', queryParameters: {'room_id': 'room 1'},
    signed: false,
  ));
  expect(request.uri.path, '/api/v4/analytics/get_analytics');
  expect(request.headers['key'], 'project-key');
  expect(request.headers.containsKey('hash-signature'), isFalse);
});

test('serializes and signs an empty JSON PUT body', () async {
  final request = await capture((transport) => transport.request(
    scope: QriibCredentialScope.project, method: 'PUT',
    path: '/projects/update_project/p1', data: const {},
  ));
  expect(request.data, '{}');
  expect(request.headers['hash-signature'], isNotEmpty);
});
```

- [ ] **Step 2: Run the transport test to verify it fails**

Run: `cd qriib_meet && flutter test test/http/qriib_api_transport_test.dart`

Expected: FAIL because `QriibApiTransport` does not exist.

- [ ] **Step 3: Implement transport behavior**

Build query strings with `Uri.encodeQueryComponent(...).replaceAll('%20', '+')`; encode non-read bodies with `jsonEncode(data ?? const {})`; sign GET/DELETE full normalized request targets and other requests exact JSON bodies. Add `Content-Type: application/json` for JSON requests and omit `hash-signature` when `signed` is false.

- [ ] **Step 4: Add failing error-conversion tests, then implement them**

```dart
test('uses the API message rather than Dio text', () async {
  await expectLater(
    transport.request(/* interceptor returns 409, {message: duplicate} */),
    throwsA(isA<QriibApiException>().having(
      (error) => error.message, 'message', contains('duplicate'),
    )),
  );
});
```

Catch `DioException`; use a string `message`, then a string `error`, then the Dio message. Store the status and raw response. Wrap non-object responses as `{'data': responseData}`.

- [ ] **Step 5: Run focused transport tests**

Run: `cd qriib_meet && flutter test test/http/qriib_api_transport_test.dart`

Expected: PASS.

- [ ] **Step 6: Commit the transport**

```bash
git add qriib_meet/lib/src/http qriib_meet/test/http
git commit -m "feat: add internal Qriib HTTP transport"
```

### Task 3: Detach the existing client and room surface from VCloud

**Files:**
- Create: `qriib_meet/lib/src/rooms/qriib_room_models.dart`
- Modify: `qriib_meet/lib/src/rooms/qriib_rooms.dart`
- Modify: `qriib_meet/lib/src/qriib_meet_client.dart`
- Modify: `qriib_meet/lib/qriib_meet.dart`
- Modify: `qriib_meet/pubspec.yaml`
- Modify: `qriib_meet/test/qriib_meet_client_test.dart`
- Modify: `qriib_meet/test/rooms/qriib_rooms_test.dart`

**Interfaces:**
- Consumes `QriibApiTransport`.
- Produces Qriib-only `QriibRoomMetadata`, `QriibInvitationRole`, `QriibUserInfo`, and `QriibPastRoomsOrder`.
- Produces `QriibMeetClient.withProjectCredentials(...)` and `QriibMeetClient.withOrganizationCredentials(...)`; public constructor no longer accepts `VCloudClient`.

- [ ] **Step 1: Rewrite client tests against Qriib-owned types**

```dart
test('creates an owned client and exposes all resource groups', () {
  final client = QriibMeetClient.withProjectCredentials(
    apiKey: 'key', secretKey: 'secret', baseUrl: 'https://api.example.test',
  );
  addTearDown(client.close);
  expect(client.rooms, isA<QriibRooms>());
  expect(client.analytics, isA<QriibAnalytics>());
});
```

- [ ] **Step 2: Run client test to verify it fails**

Run: `cd qriib_meet && flutter test test/qriib_meet_client_test.dart`

Expected: FAIL because the new client/resource surface does not exist.

- [ ] **Step 3: Copy only the existing room request shapes into Qriib models**

Implement `toJson()` for metadata and user info. Preserve the exact current room method parameter names and request keys. Implement the room endpoints using `QriibApiTransport`; mark all existing room operations as signed project-scoped calls, preserving their existing API behavior.

- [ ] **Step 4: Replace the VCloud-backed client**

The client constructs its Dio with the existing redacted `PrettyDioLogger`, configures the internal transport, and constructs `rooms`, `meetings`, `analytics`, `projects`, and `recordings`. Remove `vcloud` from `pubspec.yaml`, every `qriib_meet/lib` import, and every public export.

- [ ] **Step 5: Update room tests to use a client transport interceptor**

```dart
await client.rooms.createQuickVideoRoom(
  projectId: 'project-1', clientRoomId: 'client-room-1',
  metadata: const QriibRoomMetadata(roomTitle: 'Daily'),
);
expect(jsonDecode(captured.data as String)['project_id'], 'project-1');
```

Verify quick video, room status query, scheduled room values, and an API error's Qriib exception.

- [ ] **Step 6: Format and run package tests**

Run: `cd qriib_meet && dart format lib test && flutter test`

Expected: PASS.

- [ ] **Step 7: Confirm the dependency boundary and commit**

Run: `rg -n "package:vcloud|vcloud:" qriib_meet/lib qriib_meet/pubspec.yaml`

Expected: no output.

```bash
git add qriib_meet
git commit -m "refactor: make Qriib Meet own room transport"
```

### Task 4: Add Analytics, Projects, and Recordings resources

**Files:**
- Create: `qriib_meet/lib/src/analytics/qriib_analytics.dart`
- Create: `qriib_meet/lib/src/projects/qriib_projects.dart`
- Create: `qriib_meet/lib/src/recordings/qriib_recordings.dart`
- Modify: `qriib_meet/lib/src/qriib_meet_client.dart`
- Modify: `qriib_meet/lib/qriib_meet.dart`
- Test: `qriib_meet/test/analytics/qriib_analytics_test.dart`
- Test: `qriib_meet/test/projects/qriib_projects_test.dart`
- Test: `qriib_meet/test/recordings/qriib_recordings_test.dart`

**Interfaces:**
- Produces `QriibAnalytics.getAnalytics({required String roomId})`.
- Produces `QriibProjects.createProject`, `getProject`, `getProjects`, `updateProject`, `updateProjectStatus`.
- Produces `QriibRecordings.getRecord`, `getRecordingLink`, `getRecords`.

- [ ] **Step 1: Write failing analytics and recordings capture tests**

```dart
await client.analytics.getAnalytics(roomId: 'room-1');
expect(captured.uri.queryParameters['room_id'], 'room-1');
expect(captured.headers.containsKey('hash-signature'), isFalse);

await client.recordings.getRecordingLink(recordingId: 'recording-1');
expect(captured.uri.path, '/api/v4/recordings/get_recording_link/recording-1');
expect(captured.headers.containsKey('hash-signature'), isFalse);
```

- [ ] **Step 2: Run those tests to verify they fail**

Run: `cd qriib_meet && flutter test test/analytics/qriib_analytics_test.dart test/recordings/qriib_recordings_test.dart`

Expected: FAIL because the resources do not exist.

- [ ] **Step 3: Implement key-only Analytics and Recordings methods**

```dart
Future<Map<String, dynamic>> getAnalytics({required String roomId}) =>
  _transport.request(scope: QriibCredentialScope.project, method: 'GET',
    path: '/analytics/get_analytics', queryParameters: {'room_id': roomId},
    signed: false);
```

Implement the three recordings paths exactly as the documented endpoints, all `GET`, all project-scoped key-only requests.

- [ ] **Step 4: Write failing project capture tests**

```dart
await client.projects.createProject(
  organizationId: 'org-1', projectName: 'Mobile',
);
expect(captured.method, 'POST');
expect(jsonDecode(captured.data as String), {
  'organization_id': 'org-1', 'project_name': 'Mobile',
});
expect(captured.headers['hash-signature'], isNotEmpty);

await client.projects.updateProject(projectId: 'project-1');
expect(captured.uri.path, '/api/v4/projects/update_project/project-1');
expect(captured.data, '{}');
```

- [ ] **Step 5: Implement the five signed project methods**

Use organization credentials for `createProject`; use project credentials for `getProject`, `getProjects`, `updateProject`, and `updateProjectStatus`. Define `QriibProjectStatus` with `active` and `inactive`; serialize `status.name`. Send update status JSON `{'status': status.name}` and query `{'project_id': projectId}`.

- [ ] **Step 6: Run all new resource tests**

Run: `cd qriib_meet && flutter test test/analytics test/projects test/recordings`

Expected: PASS.

- [ ] **Step 7: Commit resource endpoints**

```bash
git add qriib_meet/lib qriib_meet/test
git commit -m "feat: add Qriib analytics projects and recordings"
```

### Task 5: Add separated premium test-app pages and dashboard sections

**Files:**
- Create: `v4_simple_testapp/lib/features/analytics/get_analytics_page.dart`
- Create: `v4_simple_testapp/lib/features/projects/create_project_page.dart`
- Create: `v4_simple_testapp/lib/features/projects/get_project_page.dart`
- Create: `v4_simple_testapp/lib/features/projects/get_projects_page.dart`
- Create: `v4_simple_testapp/lib/features/projects/update_project_page.dart`
- Create: `v4_simple_testapp/lib/features/projects/update_project_status_page.dart`
- Create: `v4_simple_testapp/lib/features/recordings/get_record_page.dart`
- Create: `v4_simple_testapp/lib/features/recordings/get_recording_link_page.dart`
- Create: `v4_simple_testapp/lib/features/recordings/get_records_page.dart`
- Create: `v4_simple_testapp/lib/features/dashboard_page.dart`
- Modify: `v4_simple_testapp/lib/main.dart`
- Modify: `v4_simple_testapp/lib/ui/endpoint_page.dart`
- Test: `v4_simple_testapp/test/widget_test.dart`

**Interfaces:**
- Consumes only `QriibMeetClient` and public Qriib model types.
- Produces a dashboard with Rooms, Analytics, Projects, and Recordings sections.

- [ ] **Step 1: Update test-app error handling to Qriib exceptions only**

Replace the `VCloudError` catch branch with `QriibApiException`; format its response map when no message exists. Keep the existing `SelectableText` response panel unchanged so users can select and copy fragments.

- [ ] **Step 2: Write failing dashboard widget assertions**

```dart
expect(find.text('Analytics'), findsOneWidget);
expect(find.text('Get analytics'), findsOneWidget);
expect(find.text('Projects'), findsOneWidget);
expect(find.text('Create project'), findsOneWidget);
expect(find.text('Recordings'), findsOneWidget);
expect(find.text('Get recording link'), findsOneWidget);
```

- [ ] **Step 3: Run the widget test to verify it fails**

Run: `cd v4_simple_testapp && flutter test test/widget_test.dart`

Expected: FAIL because the dashboard sections do not exist.

- [ ] **Step 4: Create the nine endpoint pages**

Every page owns and disposes its `TextEditingController`s, composes existing `EndpointTextField`s, and calls exactly one resource method:

```dart
action: () => widget.client.analytics.getAnalytics(
  roomId: _required(_roomIdController, 'Room ID'),
),
```

Fields: Analytics uses room ID; create project uses organization ID and project name; get/update project uses project ID; get projects uses organization ID; update status uses project ID plus a dropdown for `active`/`inactive`; get record uses room ID; get recording link uses recording ID; get records uses project ID.

- [ ] **Step 5: Replace the rooms-only root dashboard with a grouped dashboard**

Move room card data into the new dashboard and add the three new sections using the existing `_EndpointSection` and premium card style. Update `main.dart` to use `DashboardPage(client: _client)`.

- [ ] **Step 6: Run application tests and static analysis**

Run: `cd v4_simple_testapp && dart format lib test && flutter analyze && flutter test`

Expected: PASS.

- [ ] **Step 7: Commit the test-app UI**

```bash
git add v4_simple_testapp/lib v4_simple_testapp/test
git commit -m "feat: add management API test pages"
```

### Task 6: Document and verify the standalone SDK boundary

**Files:**
- Modify: `qriib_meet/README.md`
- Modify: `v4_simple_testapp/README.md`
- Test: `qriib_meet/test/public_api_boundary_test.dart`

**Interfaces:**
- Documents one-import integration: `import 'package:qriib_meet/qriib_meet.dart';`.
- Produces a regression test that rejects `vcloud` in package production sources.

- [ ] **Step 1: Write the failing public-boundary test**

```dart
test('production library has no VCloud import', () {
  final files = Directory('lib').listSync(recursive: true)
      .whereType<File>().where((file) => file.path.endsWith('.dart'));
  for (final file in files) {
    expect(file.readAsStringSync(), isNot(contains('package:vcloud')));
  }
});
```

- [ ] **Step 2: Run it to verify the already-migrated code passes**

Run: `cd qriib_meet && flutter test test/public_api_boundary_test.dart`

Expected: PASS.

- [ ] **Step 3: Update both READMEs**

Document credential setup, all five resource groups, the key-only versus signed endpoint behavior as implementation detail only, Qriib-owned error handling, `client.close()`, and the test app's separate pages. Do not document `vcloud`, Dio, or any meeting-engine provider.

- [ ] **Step 4: Run complete verification**

Run:

```bash
cd qriib_meet && flutter pub get && flutter analyze && flutter test
cd ../v4_simple_testapp && flutter pub get && flutter analyze && flutter test
rg -n "package:vcloud|vcloud:" ../qriib_meet/lib ../qriib_meet/pubspec.yaml ../v4_simple_testapp/lib ../v4_simple_testapp/pubspec.yaml
```

Expected: both packages pass analysis/tests; final ripgrep command prints no matches.

- [ ] **Step 5: Commit documentation and verification gate**

```bash
git add qriib_meet/README.md v4_simple_testapp/README.md qriib_meet/test/public_api_boundary_test.dart
git commit -m "docs: document standalone Qriib Meet SDK"
```

## Plan self-review

- Scope coverage: Tasks 1–3 establish the Qriib-only foundation and preserve Rooms; Task 4 covers all nine supplied endpoints and their authentication scope; Task 5 provides a separate test-app page per endpoint; Task 6 documents and verifies the dependency boundary.
- Placeholder scan: no undecided implementation fields remain. `updateProject` explicitly sends `{}` because that is the supplied contract.
- Type consistency: all later tasks consume the Qriib credential, transport, resource, and exception names introduced by Tasks 1–3.
