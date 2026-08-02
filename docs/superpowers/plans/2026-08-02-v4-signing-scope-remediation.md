# V.cloud V4 Signing and Scope Remediation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the Flutter SDK generate the confirmed V4 HMAC signature itself, enforce the Organization/Project credential split, and correctly represent multipart branding and binary recording downloads.

**Architecture:** Centralize request preparation and signing in the transport. It must serialize a request exactly once, sign the exact serialized target or body, then give those same bytes/string to Dio. Add distinct Organization and Project credential types while retaining a deprecated callback compatibility route. Resource classes remain small path-and-parameter adapters.

**Tech Stack:** Dart 3, Flutter, Dio 5, `crypto` for HMAC-SHA256, `dart:convert`, `dart:typed_data`, package:test.

## Global Constraints

- Use the confirmed signing rule: GET/DELETE sign `path?query`; POST/PATCH/PUT sign the exact transmitted body; normalize CRLF to LF and trim before HMAC-SHA256/Base64.
- Only `POST /projects/create_project` uses Organization credentials; every other endpoint uses Project credentials.
- Do not use TypeScript or Python SDK documentation as an API reference.
- Preserve null-safety and current lint rules.
- Do not commit, push, or stage unrelated changes in the shared current worktree.
- Keep raw maps where the REST docs do not define a stable response schema; do not invent DTO fields.

---

## File map

- Create: `vcloud_flutter_sdk/lib/src/auth/v4_request_signer.dart` — canonical signing-input normalization and HMAC generation.
- Create: `vcloud_flutter_sdk/lib/src/auth/scoped_credentials.dart` — Organization and Project credentials containing API key and secret.
- Create: `vcloud_flutter_sdk/lib/src/http/v4_prepared_request.dart` — exact target/body/content-type produced before signing and sending.
- Create: `vcloud_flutter_sdk/lib/src/models/recording_download.dart` — byte response for a recording download.
- Create: `vcloud_flutter_sdk/lib/src/models/branding_file.dart` — explicit binary branding-file value.
- Modify: `vcloud_flutter_sdk/lib/src/auth/credentials.dart` — retain only deprecated callback compatibility types, clearly marked.
- Modify: `vcloud_flutter_sdk/lib/src/http/v4_transport.dart` — prepare once, sign internally, send the same prepared content, select scope.
- Modify: `vcloud_flutter_sdk/lib/src/vcloud_client.dart` — accept new typed credential pairs and deprecated legacy pairs without ambiguity.
- Modify: `vcloud_flutter_sdk/lib/src/resources/projects_resource.dart` — use Organization scope only for creation.
- Modify: `vcloud_flutter_sdk/lib/src/resources/branding_resource.dart` — prepare multipart branding requests.
- Modify: `vcloud_flutter_sdk/lib/src/resources/recordings_resource.dart` — return `RecordingDownload` from the binary endpoint.
- Modify: `vcloud_flutter_sdk/lib/vcloud.dart` — export the new public credentials, models, and exceptions.
- Modify: `vcloud_flutter_sdk/test/v4/v4_client_test.dart` — correct credential-scope expectations and test all endpoint construction.
- Create: `vcloud_flutter_sdk/test/auth/v4_request_signer_test.dart` — fixed HMAC vectors, normalization, query, and DELETE coverage.
- Create: `vcloud_flutter_sdk/test/http/v4_transport_test.dart` — assert signed input equals the actual request URI/body captured by Dio.
- Create: `vcloud_flutter_sdk/test/resources/branding_resource_test.dart` — multipart request construction and signature-body identity.
- Create: `vcloud_flutter_sdk/test/resources/recordings_resource_test.dart` — binary response handling.
- Modify: `vcloud_flutter_sdk/README.md`, `vcloud_flutter_sdk/V4_USAGE.md`, `vcloud_flutter_sdk/CHANGELOG.md`, `vcloud_flutter_sdk/pubspec.yaml` — migration guidance, version, and release notes.
- Modify: `v4_simple_testapp/lib/config.example.dart`, `v4_simple_testapp/lib/main.dart`, `v4_simple_testapp/test/widget_test.dart` — use typed key/secret credentials rather than a precomputed signature callback.

## Public interfaces introduced by this plan

```dart
class VCloudOrganizationCredentials {
  const VCloudOrganizationCredentials({
    required String apiKey,
    required String secretKey,
  });
}

class VCloudProjectCredentials {
  const VCloudProjectCredentials({
    required String apiKey,
    required String secretKey,
  });
}

class RecordingDownload {
  const RecordingDownload({
    required List<int> bytes,
    required String? contentType,
    required String? fileName,
  });
}

class BrandingFile {
  const BrandingFile({
    required List<int> bytes,
    required String fileName,
    String? contentType,
  });
}
```

The new client construction path is:

```dart
VCloudClient(
  organization: const VCloudOrganizationCredentials(
    apiKey: 'organization-key',
    secretKey: 'organization-secret',
  ),
  project: const VCloudProjectCredentials(
    apiKey: 'project-key',
    secretKey: 'project-secret',
  ),
);
```

The existing `organizationCredentials` / `projectCredentials` callback parameters remain temporarily, marked deprecated. The client rejects supplying both a new and legacy value for the same scope.

### Task 1: Add deterministic V4 signing primitives

**Files:**
- Create: `vcloud_flutter_sdk/lib/src/auth/v4_request_signer.dart`
- Modify: `vcloud_flutter_sdk/pubspec.yaml`
- Test: `vcloud_flutter_sdk/test/auth/v4_request_signer_test.dart`

**Produces:** `V4RequestSigner.sign(secretKey, method, requestTarget, rawBody)` returning the Base64 HMAC string.

- [x] **Step 1: Write failing signing-vector tests**

```dart
test('signs GET path and query', () {
  expect(
    V4RequestSigner.sign(
      secretKey: 'test-secret',
      method: 'GET',
      requestTarget: '/rooms/room_status?room_id=room%201&include=true',
    ),
    'eEmNVrGoxx0gX+uFGXJyqDto+TZLayMU8pyvmaAeBlA=',
  );
});

test('normalizes and trims a write body before signing', () {
  expect(
    V4RequestSigner.sign(
      secretKey: 'test-secret',
      method: 'POST',
      rawBody: '{\r\n  "b": 2,\r\n  "a": "hello"\r\n}\r\n',
    ),
    'Nln1ZftxtPS5G0O75kSC+7qh7+2jJugWPAlkXFKC9Tc=',
  );
});
```

- [x] **Step 2: Run the signer test and verify it fails because the class is absent**

Run: `cd vcloud_flutter_sdk && dart test test/auth/v4_request_signer_test.dart`

Expected: compilation failure naming `V4RequestSigner`.

- [x] **Step 3: Add `crypto` and implement the signer**

```dart
static String sign({
  required String secretKey,
  required String method,
  String? requestTarget,
  String? rawBody,
}) {
  final source = method == 'GET' || method == 'DELETE'
      ? requestTarget!
      : rawBody ?? '';
  final normalized = source.replaceAll('\r\n', '\n').trim();
  final digest = Hmac(sha256, utf8.encode(secretKey))
      .convert(utf8.encode(normalized));
  return base64Encode(digest.bytes);
}
```

Add tests for DELETE using the GET branch and for a POST whose property order is intentionally preserved.

- [x] **Step 4: Run the signer test and verify it passes**

Run: `cd vcloud_flutter_sdk && dart test test/auth/v4_request_signer_test.dart`

Expected: all signing vectors pass.

### Task 2: Prepare each JSON request once and sign what Dio sends

**Files:**
- Create: `vcloud_flutter_sdk/lib/src/http/v4_prepared_request.dart`
- Modify: `vcloud_flutter_sdk/lib/src/http/v4_transport.dart`
- Test: `vcloud_flutter_sdk/test/http/v4_transport_test.dart`

**Consumes:** `V4RequestSigner` from Task 1.

**Produces:** JSON writes passed to Dio as the exact `String` signed; GET/DELETE targets passed to Dio with the exact query string signed.

- [x] **Step 1: Write a failing transport test that captures Dio `RequestOptions`**

```dart
expect(captured.uri.path + '?${captured.uri.query}', signedRequestTarget);
expect(captured.data, signedRawBody);
expect(captured.headers['hash-signature'], expectedSignature);
```

Cover a GET with a space in a query value, a POST whose map order is `b` then `a`, and an empty JSON body.

- [x] **Step 2: Run the transport test and verify it fails**

Run: `cd vcloud_flutter_sdk && dart test test/http/v4_transport_test.dart`

Expected: current transport supplies a map to the callback and uses Dio query parameters separately.

- [x] **Step 3: Implement `V4PreparedRequest` and replace callback-only signing for new credentials**

For JSON writes, call `jsonEncode` once, preserve that string as both `rawBody` and Dio `data`, and set `application/json`. For GET/DELETE, build a single percent-encoded path-plus-query string in insertion order, sign it, and pass that same target to Dio without a separate `queryParameters` map. Keep request data immutable after preparation.

- [x] **Step 4: Run the transport test and verify it passes**

Run: `cd vcloud_flutter_sdk && dart test test/http/v4_transport_test.dart`

Expected: the captured URI/body and signed input are byte-for-byte equivalent for JSON and character-for-character equivalent for GET/DELETE targets.

### Task 3: Introduce typed scopes and correct project-operation scope

**Files:**
- Create: `vcloud_flutter_sdk/lib/src/auth/scoped_credentials.dart`
- Modify: `vcloud_flutter_sdk/lib/src/auth/credentials.dart`
- Modify: `vcloud_flutter_sdk/lib/src/vcloud_client.dart`
- Modify: `vcloud_flutter_sdk/lib/src/http/v4_transport.dart`
- Modify: `vcloud_flutter_sdk/lib/src/resources/projects_resource.dart`
- Modify: `vcloud_flutter_sdk/lib/vcloud.dart`
- Test: `vcloud_flutter_sdk/test/v4/v4_client_test.dart`

**Consumes:** prepared signing from Task 2.

**Produces:** separate compile-time Organization and Project credential parameters; only `createProject` selects Organization scope.

- [x] **Step 1: Change the endpoint test to expect one Organization call and 24 Project calls**

```dart
expect(calls.first.headers['key'], 'organization-key');
expect(calls.skip(1).every(
  (call) => call.headers['key'] == 'project-key',
), isTrue);
```

Add a test that invokes a Project operation with only Organization credentials and expects `MissingCredentialScopeException(CredentialScope.project)`.

- [x] **Step 2: Run the endpoint test and verify it fails**

Run: `cd vcloud_flutter_sdk && dart test test/v4/v4_client_test.dart`

Expected: existing implementation uses Organization credentials for five project methods.

- [x] **Step 3: Add typed credentials and select scopes at the resource call sites**

`ProjectsResource.createProject` calls transport with `CredentialScope.organization`. `getProject`, `getProjects`, `updateProject`, and `updateProjectStatus` call it with `CredentialScope.project`. Preserve `organization_id` request data where the REST reference requires it; the identifier does not change credential scope.

- [x] **Step 4: Run the endpoint test and verify it passes**

Run: `cd vcloud_flutter_sdk && dart test test/v4/v4_client_test.dart`

Expected: all 25 routes remain present; exactly the project-creation request uses the Organization key.

### Task 4: Make branding multipart and recording downloads binary-safe

**Files:**
- Create: `vcloud_flutter_sdk/lib/src/models/branding_file.dart`
- Create: `vcloud_flutter_sdk/lib/src/models/recording_download.dart`
- Modify: `vcloud_flutter_sdk/lib/src/http/v4_prepared_request.dart`
- Modify: `vcloud_flutter_sdk/lib/src/resources/branding_resource.dart`
- Modify: `vcloud_flutter_sdk/lib/src/resources/recordings_resource.dart`
- Test: `vcloud_flutter_sdk/test/resources/branding_resource_test.dart`
- Test: `vcloud_flutter_sdk/test/resources/recordings_resource_test.dart`

**Consumes:** exact-body signing infrastructure from Tasks 1–2.

**Produces:** multipart branding requests whose exact payload is signed, and `RecordingDownload` responses containing downloaded bytes.

- [x] **Step 1: Write failing multipart and binary-response tests**

```dart
expect(captured.headers[Headers.contentTypeHeader],
    startsWith('multipart/form-data; boundary='));
expect(captured.data, isA<List<int>>());
expect(captured.headers['hash-signature'], expectedMultipartSignature);

expect(download.bytes, <int>[1, 2, 3]);
expect(download.contentType, 'application/octet-stream');
```

- [x] **Step 2: Run the focused resource tests and verify they fail**

Run: `cd vcloud_flutter_sdk && dart test test/resources/branding_resource_test.dart test/resources/recordings_resource_test.dart`

Expected: branding is JSON and recording-link returns a generic map.

- [x] **Step 3: Implement raw multipart preparation and binary response handling**

Build a multipart payload once with an explicit boundary, store the complete bytes and content type in `V4PreparedRequest`, sign those exact bytes, then pass those bytes unchanged to Dio. Configure the recording-link call with `ResponseType.bytes` and return `RecordingDownload` with response bytes, content type, and an optional filename parsed only from a documented `Content-Disposition` value when present.

- [x] **Step 4: Run the focused resource tests and verify they pass**

Run: `cd vcloud_flutter_sdk && dart test test/resources/branding_resource_test.dart test/resources/recordings_resource_test.dart`

Expected: multipart requests are signed from the transmitted bytes and downloads preserve binary payloads.

### Task 5: Add documented response models without inventing undocumented fields

**Files:**
- Create: `vcloud_flutter_sdk/lib/src/models/analytics_models.dart`
- Create: `vcloud_flutter_sdk/lib/src/models/recording_models.dart`
- Create: `vcloud_flutter_sdk/lib/src/models/room_response_models.dart`
- Modify: relevant resource classes and `vcloud_flutter_sdk/lib/vcloud.dart`
- Test: `vcloud_flutter_sdk/test/resources/*_resource_test.dart`

**Consumes:** stable schemas enumerated in the V4 REST reference.

**Produces:** typed returns for documented stable shapes: analytics `{data,status}`, single recording data, recording list items, end-room `{ended}`, active-room lists, join `{joined}`, and scheduled-room start fields.

- [x] **Step 1: Write failing parsing tests for explicitly documented fields only**

```dart
final response = AnalyticsResponse.fromJson({
  'data': <String, dynamic>{},
  'status': true,
});
expect(response.status, isTrue);
```

- [x] **Step 2: Run the focused parsing tests and verify they fail**

Run: `cd vcloud_flutter_sdk && dart test test/resources`

Expected: the typed response classes and typed resource returns are absent.

- [x] **Step 3: Add immutable null-safe DTOs and retain raw maps for incomplete schemas**

Do not model project, invitation, quick-room, scheduled-room, fetch-past-room, branding, webhook-event, or room-status fields beyond what the docs explicitly state. Those methods remain `Future<Map<String, dynamic>>` and receive Dartdoc stating that the response shape is not fully specified in the reference.

- [x] **Step 4: Run the resource tests and verify they pass**

Run: `cd vcloud_flutter_sdk && dart test test/resources`

Expected: documented fields parse correctly and unspecified shapes remain unguessed.

### Task 6: Document, migrate the test app, and release the additive update

**Files:**
- Modify: `vcloud_flutter_sdk/README.md`
- Modify: `vcloud_flutter_sdk/V4_USAGE.md`
- Modify: `vcloud_flutter_sdk/CHANGELOG.md`
- Modify: `vcloud_flutter_sdk/pubspec.yaml`
- Modify: `v4_simple_testapp/lib/config.example.dart`
- Modify: `v4_simple_testapp/lib/main.dart`
- Modify: `v4_simple_testapp/test/widget_test.dart`

**Produces:** documented new credential API, explicit migration path, test app that signs with secrets locally, and version `0.2.0`.

- [x] **Step 1: Update the test app test to construct typed Organization and Project credentials**

```dart
final client = VCloudClient(
  organization: const VCloudOrganizationCredentials(
    apiKey: 'organization-key',
    secretKey: 'organization-secret',
  ),
  project: const VCloudProjectCredentials(
    apiKey: 'project-key',
    secretKey: 'project-secret',
  ),
);
```

- [x] **Step 2: Run the test-app test and verify it fails**

Run: `cd v4_simple_testapp && flutter test`

Expected: the new typed credential API does not yet exist or the app still uses signature callbacks.

- [x] **Step 3: Add Dartdoc and migration documentation**

Document the exact signing rule, the scope split, the deprecated callback path, multipart `BrandingFile` usage, `RecordingDownload` usage, and the warning that embedding secrets in a shipped Flutter application exposes them. Change `pubspec.yaml` from `0.1.0` to `0.2.0` and add a `0.2.0` changelog section listing the signing fix, scope correction, multipart support, binary download, and deprecated callback credentials.

- [x] **Step 4: Run package and app verification**

Run:

```bash
cd vcloud_flutter_sdk && dart format lib test && dart analyze && dart test
cd ../v4_simple_testapp && flutter pub get && flutter analyze && flutter test
flutter build ios --simulator --debug
```

Expected: analysis is clean, tests pass, and the simulator build succeeds.

## Required independent verification after implementation

- Compare the Task 1 fixed test vectors against the Postman algorithm.
- Capture a live GET request and verify the signed path-plus-query equals the actual request target.
- Capture a live JSON POST request and verify the signed bytes equal the transmitted JSON body.
- Validate branding with a real file against the live API because the docs’ multipart example and its omitted `hash-signature` header conflict; the unit test proves SDK byte identity but not backend acceptance.
- Validate Organization project creation and each Project-scoped project operation with real, separate credential pairs.

## Plan self-review

- Signing properties a–e are covered by Tasks 1–2.
- Organization/Project correction is covered by Task 3.
- All 25 routes remain covered by the corrected endpoint test in Task 3.
- Multipart branding and octet-stream recording download are covered by Task 4.
- Typed fields are added only where the REST reference explicitly specifies them in Task 5.
- Dartdoc, changelog, semantic version bump, test app migration, full analysis/tests, and simulator build are covered by Task 6.
