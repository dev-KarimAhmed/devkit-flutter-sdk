# VCloud Flutter SDK V4 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the V3-only package API with a scope-safe V4 SDK covering all 25 audited endpoint pages and a secure usage guide.

**Architecture:** `VCloudClient` owns Organization and Project credentials and composes six resource objects. A shared V4 transport selects exactly one scope, adds `key` and callback-generated `hash-signature`, and executes the request. Resources contain only route, parameter, and response mapping.

**Tech Stack:** Dart, Dio 5, package:test.

## Global Constraints

- Use only documented `/api/v4` paths.
- Projects use Organization credentials; rooms, recordings, analytics, branding, and webhooks use Project credentials.
- Do not store, log, test with, or document real secrets.
- Accept `hash-signature` from a callback; do not invent a signing canonicalization rule.
- Preserve backend status and response payload in SDK exceptions.
- Add each behavior through a red-green test cycle.

---

## File Structure

- `lib/src/auth/credentials.dart`: credential value object, signature request, callback type.
- `lib/src/auth/credential_scope.dart`: scope enum and missing-scope exception.
- `lib/src/http/v4_transport.dart`: request execution, scope selection, and headers.
- `lib/src/resources/*.dart`: projects, rooms, recordings, analytics, branding, and webhooks resources.
- `lib/src/models/v4_models.dart`: documented V4 request DTOs.
- `lib/src/vcloud_client.dart`: V4 composition root.
- `lib/vcloud.dart`: public V4 exports.
- `test/v4/*.dart`: request/route/scope tests using injected Dio behavior.
- `V4_USAGE.md`: safe, scope-separated client usage.

## Task 1: Credentials and scoped transport

**Files:** Create `lib/src/auth/credentials.dart`, `lib/src/auth/credential_scope.dart`, `lib/src/http/v4_transport.dart`; create `test/v4/v4_transport_test.dart`.

**Produces:**

```dart
typedef VCloudSignatureProvider = FutureOr<String> Function(VCloudSignatureRequest request);
class VCloudCredentials { const VCloudCredentials({required this.apiKey, required this.signatureProvider}); }
enum CredentialScope { organization, project }
```

- [ ] Write a failing test asserting an Organization request emits `organization-key` and its callback signature.
- [ ] Run `dart test test/v4/v4_transport_test.dart`; verify failure because transport does not exist.
- [ ] Implement `V4Transport.request({required CredentialScope scope, required String method, required String path, Map<String, dynamic>? queryParameters, Object? data})`; it throws `MissingCredentialScopeException` before I/O when its matching credentials are absent.
- [ ] Add a failing test for missing Project credentials, then run it and confirm the expected failure.
- [ ] Implement the missing-scope failure and run `dart test test/v4/v4_transport_test.dart` successfully.

## Task 2: V4 client composition

**Files:** Modify `lib/src/vcloud_client.dart` and `lib/vcloud.dart`; create `test/v4/client_scope_test.dart`.

**Produces:**

```dart
VCloudClient({Dio? dio, String? baseUrl, VCloudCredentials? organizationCredentials, VCloudCredentials? projectCredentials});
final ProjectsResource projects;
final RoomsResource rooms;
final RecordingsResource recordings;
final AnalyticsResource analytics;
final BrandingResource branding;
final WebhooksResource webhooks;
```

- [ ] Write a failing test asserting the six resource getters exist and are constructible without credentials.
- [ ] Run `dart test test/v4/client_scope_test.dart`; verify failure because the resource getters do not exist.
- [ ] Compose one V4 transport with default base URL `https://api.qriib.dev/api/v4`; expose the six resources and export public types.
- [ ] Run `dart test test/v4/client_scope_test.dart` successfully.

## Task 3: Organization-scoped Projects resource

**Files:** Create `lib/src/resources/projects_resource.dart`; modify `lib/src/models/v4_models.dart`; create `test/v4/projects_resource_test.dart`.

- [ ] Write failing route/header/body tests for `createProject`, `getProject`, `getProjects`, `updateProject`, and `updateProjectStatus`.
- [ ] Assert `createProject(organizationId: 'org-1', projectName: 'Demo')` sends `POST /projects/create_project`, body `organization_id`, and the Organization key.
- [ ] Run `dart test test/v4/projects_resource_test.dart`; verify failure because `ProjectsResource` does not exist.
- [ ] Implement exact V4 routes: `POST /projects/create_project`, `GET /projects/get_project`, `GET /projects/get_projects`, `PUT /projects/update_project/{projectId}`, `PUT /projects/update_project_status`. Return JSON maps where docs specify examples only.
- [ ] Run `dart test test/v4/projects_resource_test.dart` successfully.

## Task 4: Project-scoped Rooms resource

**Files:** Create `lib/src/resources/rooms_resource.dart`; modify `lib/src/models/v4_models.dart`; create `test/v4/rooms_resource_test.dart`.

- [ ] Write failing route/scope tests for all twelve operations: invitation; quick audio/video; scheduled audio/video; end; past rooms; active room; active rooms; join; status; start scheduled room.
- [ ] Include a failing test that `joinRoom` serializes `user_info.user_metadata.role`, and a failing test that room operations use Project credentials.
- [ ] Run `dart test test/v4/rooms_resource_test.dart`; verify failure because `RoomsResource` does not exist.
- [ ] Implement exact routes under `/rooms/`; use documented invitation roles `host|moderator|attendee`, required `metadata.room_title`, and scheduled `start_at`.
- [ ] Return JSON maps for conflicting or example-only response shapes, then run `dart test test/v4/rooms_resource_test.dart` successfully.

## Task 5: Recordings and Analytics resources

**Files:** Create `lib/src/resources/recordings_resource.dart`, `lib/src/resources/analytics_resource.dart`; create `test/v4/recordings_resource_test.dart`, `test/v4/analytics_resource_test.dart`.

- [ ] Write failing tests for `GET /recordings/get_record?room_id=`, `GET /recordings/get_recording_link/{recording_id}`, `GET /recordings/get_records?project_id=`, and `GET /analytics/get_analytics?room_id=`.
- [ ] Assert every call uses Project credentials.
- [ ] Run `dart test test/v4/recordings_resource_test.dart test/v4/analytics_resource_test.dart`; verify failure because these resources do not exist.
- [ ] Implement the four methods using JSON-map responses where the docs lack a stable schema.
- [ ] Run the two test files successfully.

## Task 6: Branding and Webhooks resources

**Files:** Create `lib/src/resources/branding_resource.dart`, `lib/src/resources/webhooks_resource.dart`; create `test/v4/branding_resource_test.dart`, `test/v4/webhooks_resource_test.dart`.

- [ ] Write failing tests for `POST /branding`, `PATCH /branding`, `GET /webhook/get_room_events/{room_id}`, and `POST /webhook/get_room_events/{room_id}` with Project credentials.
- [ ] Run `dart test test/v4/branding_resource_test.dart test/v4/webhooks_resource_test.dart`; verify failure because these resources do not exist.
- [ ] Implement the four documented paths. For webhook POST, expose both the path `roomId` and the separately documented body fields without inventing reconciliation behavior.
- [ ] Run the two test files successfully.

## Task 7: Replace V3 exports and write usage documentation

**Files:** Modify `lib/vcloud.dart`; create `V4_USAGE.md`; modify `README.md` only to link the guide; create or update `test/v4/client_scope_test.dart`.

- [ ] Write a failing compile-level test that constructs the documented client with both credential scopes and accesses `projects` and `rooms`.
- [ ] Run `dart test test/v4/client_scope_test.dart`; confirm the public documentation API is tested directly.
- [ ] Remove V3-only public exports and publish all V4 client, credential, resource, model, and exception types.
- [ ] Write `V4_USAGE.md` with separate Organization/Project configuration, callback signing boundary, one projects example, one project-content example, and missing-scope error behavior. Do not include secrets.
- [ ] Run `dart format --set-exit-if-changed lib test && dart analyze && dart test` and resolve all failures.

## Plan self-review

- Scope coverage: Tasks 3–6 cover the 25 audited API Reference endpoint pages; Task 7 covers public API and usage documentation.
- Authentication coverage: Tasks 1–2 enforce distinct credential scopes and callback-provided signatures.
- No HMAC payload convention is inferred from incomplete documentation.
