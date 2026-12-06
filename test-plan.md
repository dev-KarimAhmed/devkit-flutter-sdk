# Qriib SDK Test Plan

**Status:** Draft — test planning only  
**Scope:** Qriib SDK v1 across Flutter, TypeScript, and Python

## 1. Test Principles

- Each supported language must run the same logical contract cases.
- Unit and contract tests must use synthetic credentials and controlled HTTP adapters; no real Secret Key may appear in tests or fixtures.
- Live API tests are separate from deterministic SDK tests and require an approved non-production environment.
- Tests assert full redaction of sensitive values in diagnostic output and exception serialization.
- No SDK retries requests automatically; tests verify that retry decisions remain with the consumer.

## 2. Test Environments

| Environment | Purpose | Credentials | Network |
|---|---|---|---|
| Local unit test | Serialization, signing, scope selection, error mapping, redaction. | Synthetic only. | No real network. |
| Contract test | Assert the same canonical request and error behavior across languages. | Synthetic only. | Mock server or captured approved fixture. |
| Approved integration environment | Verify backend request/response behavior and endpoint compatibility. | Rotatable test credentials only. | Controlled. |
| Production | Not a test environment. | Never use for exploratory room creation or schema discovery. | N/A. |

## 3. SDK-F01 — Configuration, Scope, and Signing

| ID | Scenario | Expected assertion |
|---|---|---|
| F01-T01 | Configure only project credentials and call a project method. | The request uses project `key` and project Secret Key signature. |
| F01-T02 | Configure only organization credentials and call a project-management method. | The request uses organization `key` and organization Secret Key signature. |
| F01-T03 | Configure both credential scopes and call one method from each resource. | Each request selects the resource-required scope. |
| F01-T04 | Omit the required credential scope. | Local configuration error; mock transport receives zero requests. |
| F01-T05 | Sign a GET with encoded query values, including whitespace. | Signed input exactly equals transmitted `/api/v4` path plus encoded query. |
| F01-T06 | Sign a DELETE with query parameters. | Same request-target signing rule as GET. |
| F01-T07 | Sign JSON POST/PUT/PATCH with stable field insertion order. | Signed input exactly equals transmitted JSON string. |
| F01-T08 | Sign CRLF and surrounding-whitespace input. | Normalization produces the fixed HMAC vector. |
| F01-T09 | Initialize a Secret Key-bearing TypeScript client in a browser-like runtime. | Initialization fails before transport construction/request; no bypass is accepted. |
| F01-T10 | Initialize TypeScript client in Node.js, serverless, and supported edge test harnesses. | Initialization succeeds. |
| F01-T11 | Initialize TypeScript client in SSR or React Native harnesses. | Test cases will be finalized once the runtime support policy for SSR/React Native is separately confirmed. |

## 4. SDK-F02 — Project Management

| ID | Scenario | Expected assertion |
|---|---|---|
| F02-T01 | Create a project with organization ID and project name. | POST path, organization scope, JSON fields, and signature are correct. |
| F02-T02 | Get one project. | GET query is encoded and signed correctly. |
| F02-T03 | List projects for an organization. | GET organization query is encoded and signed correctly. |
| F02-T04 | Update exactly one permitted field. | PUT includes only the supplied field. |
| F02-T05 | Update multiple permitted fields, including `defaultProject = false`. | Boolean `false` is preserved and each supplied field is sent. |
| F02-T06 | Update with no permitted fields. | Local validation error; zero requests. |
| F02-T07 | Set status to `active` and `inactive`. | PUT path/query/body and organization scope are correct. |
| F02-T08 | Receive a project response with unknown fields. | Raw response preserves unknown fields. |
| F02-T09 | Parse a stable typed project response. | Test cases will be finalized once [BLOCKED - Pending backend confirmation: OQ-03] is resolved. |

## 5. SDK-F03 — Room Lifecycle

| ID | Scenario | Expected assertion |
|---|---|---|
| F03-T01 | Create quick audio room with confirmed common fields. | Project scope, JSON path, and field names are correct. |
| F03-T02 | Create quick video room with confirmed common fields. | Project scope, JSON path, and field names are correct. |
| F03-T03 | Create scheduled audio room with `start_at`. | Scheduled path and timestamp field name are correct. |
| F03-T04 | Create scheduled video room with `start_at`. | Scheduled path and timestamp field name are correct. |
| F03-T05 | Add supplied optional creation values. | Each supplied known field is serialized under its API field name. |
| F03-T06 | Validate omitted/invalid create-room values with disputed requiredness. | Test cases will be finalized once [BLOCKED - Pending backend confirmation: OQ-03] is resolved. |
| F03-T07 | Create invitation using each allowed role. | POST sends `room_id` and one of `host`, `moderator`, `attendee`. |
| F03-T08 | Parse an invitation access response. | Test cases will be finalized once [BLOCKED - Pending backend confirmation: OQ-02] is resolved. |
| F03-T09 | Join a room with name, role, admin, and hidden values. | Role serializes as `user_metadata.role`; supplied booleans are preserved. |
| F03-T10 | Join without optional role/admin/hidden values. | Omitted values are absent from request JSON. |
| F03-T11 | Parse a join `final_link` response. | Test cases will be finalized once [BLOCKED - Pending backend confirmation: OQ-02] is resolved. |
| F03-T12 | Start a scheduled room with and without a name. | `room_id` is always sent; name is conditional. |
| F03-T13 | Parse a start response containing `final_link`. | Test cases will be finalized once [BLOCKED - Pending backend confirmation: OQ-02] is resolved. |
| F03-T14 | End a room. | POST body contains `room_id`; raw response is preserved. |
| F03-T15 | Get active room info, all active rooms, and room status. | GET paths and query encoding are correct. |
| F03-T16 | Fetch past rooms with each pagination/sorting input. | Supplied `project_id`, room IDs, offset, limit, and sort order serialize correctly. |
| F03-T17 | Parse room lists and room response fields. | Test cases will be finalized once [BLOCKED - Pending backend confirmation: OQ-03] is resolved. |

## 6. SDK-F04 — Analytics

| ID | Scenario | Expected assertion |
|---|---|---|
| F04-T01 | Retrieve analytics for a room. | Project scope and encoded `room_id` query are correct. |
| F04-T02 | Receive `{data, status}` outer envelope. | Outer fields are preserved. |
| F04-T03 | Parse analytics `data` into a stable model. | Test cases will be finalized once [BLOCKED - Pending backend confirmation: OQ-03] is resolved. |

## 7. SDK-F05 — Recordings

| ID | Scenario | Expected assertion |
|---|---|---|
| F05-T01 | Retrieve a recording for a room. | Project scope and encoded `room_id` query are correct. |
| F05-T02 | Retrieve recordings for a project. | Project scope and encoded `project_id` query are correct. |
| F05-T03 | Retrieve a recording link. | Path includes the supplied encoded `recording_id`. |
| F05-T04 | Parse `{data, status}` outer recording envelope. | Known outer fields are preserved. |
| F05-T05 | Parse recording-list count/items. | Known fields are preserved as raw item maps. |
| F05-T06 | Assert JSON-versus-binary behavior of recording-link endpoint. | Test cases will be finalized once [BLOCKED - Pending backend confirmation: OQ-03] is resolved. |

## 8. SDK-F06 — Errors

| ID | Scenario | Expected assertion |
|---|---|---|
| F06-T01 | 400 response. | Validation error category, exact status, safe payload. |
| F06-T02 | 401 response. | Authentication error category, exact status, safe payload. |
| F06-T03 | 403 response. | Authorization/authentication category, exact status, safe payload. |
| F06-T04 | 404 response. | Not-found category and exact status. |
| F06-T05 | 422 response. | Validation error category and exact status. |
| F06-T06 | 429 with and without `Retry-After`. | Rate-limit category; parse numeric retry value only when valid. |
| F06-T07 | 5xx, non-JSON response, network disconnect, timeout, and TLS/DNS failure. | Safe SDK error with no automatic retry. |
| F06-T08 | Backend-specific error-code mapping. | Test cases will be finalized once [BLOCKED - Pending backend confirmation: OQ-03] is resolved. |

## 9. SDK-F07 — Diagnostics and Privacy

| ID | Scenario | Expected assertion |
|---|---|---|
| F07-T01 | Diagnostics disabled. | No SDK diagnostic event is emitted. |
| F07-T02 | Diagnostics enabled for a successful request. | API key, Secret Key, signature, meeting link, and token are absent from output. |
| F07-T03 | Diagnostics enabled for an API failure. | Error details remain useful but contain no sensitive value. |
| F07-T04 | Exception serialization with sensitive request/response input. | String and structured representations are redacted. |
| F07-T05 | Return a raw meeting link to the caller. | Documentation warning exists; SDK does not emit the raw value in diagnostics. |

## 10. SDK-F08 — Cross-Language Parity

| ID | Scenario | Expected assertion |
|---|---|---|
| F08-T01 | Compare method inventories for v1 resources. | Flutter, TypeScript, and Python map to identical canonical operations. |
| F08-T02 | Compare request/signing vectors. | Equivalent canonical inputs produce equal signatures and wire shapes. |
| F08-T03 | Compare local validation and error categories. | Equivalent invalid inputs/failures map to the same canonical category. |
| F08-T04 | Compare meeting-link result behavior. | Test cases will be finalized once [BLOCKED - Pending backend confirmation: OQ-02] is resolved. |
| F08-T05 | Compare typed API response models. | Test cases will be finalized once [BLOCKED - Pending backend confirmation: OQ-03] is resolved. |

## 11. SDK-F09 — Distribution and Recovery

| ID | Scenario | Expected assertion |
|---|---|---|
| F09-T01 | Publish a patch/minor/major candidate. | Version classification follows Semantic Versioning policy. |
| F09-T02 | Build publishable Flutter, TypeScript, and Python artifacts. | Each registry validation command succeeds without secrets in artifacts. |
| F09-T03 | Release equivalent features in all languages. | Release metadata records coordinated versions. |
| F09-T04 | Simulate a defective published version. | Advisory, deprecation, corrected-release, and recovery checklist are executable without unpublishing the immutable artifact. |

## 12. Deferred Tests

- Branding multipart signing tests are deferred with `OQ-01` because Branding is out of scope for v1.
- Branding and Webhook endpoint tests are excluded from v1 test coverage.
