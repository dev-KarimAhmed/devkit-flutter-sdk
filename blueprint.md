# Qriib SDK Product Blueprint

**Status:** Draft for product approval  
**Date:** 2026-08-17  
**Classification:** Critical

## 1. Identity and One-Line Concept

Qriib SDK is a contract-consistent, multi-language client library for external Qriib customers and internal teams to call the Qriib Core API and its meeting system safely from Flutter, TypeScript, and Python.

## 2. Problem Statement

Developers should not have to reproduce Qriib request signing, endpoint construction, request serialization, error parsing, and security protections in every application. The SDK provides a stable, documented integration boundary with equivalent capabilities across the three supported languages while keeping customer application UI and business rules outside the SDK.

## 3. Glossary

| Term | Meaning |
|---|---|
| Qriib Core API | The primary Qriib HTTP API used for project, room, analytics, and recording operations. |
| Qriib SDK | The family of official Flutter, TypeScript, and Python client libraries. |
| Project credentials | API key and secret key associated with a Qriib project; used for most resource operations. |
| Organization credentials | API key and secret key associated with an organization; used to create and manage projects. |
| Project ID | Identifier that scopes most project-level operations. |
| Meeting system | The approved internal Qriib service responsible for meeting access and meeting-related operations. |
| Meeting token | Sensitive credential contained in a meeting link or access response. It must never appear in SDK logs or error messages. |
| Resource | A Qriib API domain exposed by the SDK, such as projects, rooms, analytics, or recordings. |
| Contract parity | Equivalent public behavior, parameters, validation, and error semantics across supported languages. |

## 4. Personas

| Persona | Needs |
|---|---|
| External application developer | Install an official package, configure credentials, call Qriib APIs predictably, and receive actionable errors without exposing secrets. |
| Internal engineering team | Use the same supported contracts, validate integrations, and avoid maintaining language-specific HTTP/signing implementations. |
| Qriib SDK maintainer | Release compatible versions, preserve language parity, document changes, and investigate failures without access to sensitive tokens. |

## 5. Scope Boundaries

The SDK provides API-client capabilities only. It does **not** provide meeting UI, customer application user management, key/secret storage, or customer backend business logic. Applications own their UI, secure credential storage, authorization decisions, retry policy, and domain workflows.

The SDK may integrate with the Qriib meeting system only through approved Qriib API contracts. It must not require a consumer to use a particular UI toolkit, navigation pattern, or meeting screen.

**Branding and Webhooks are explicitly out of scope for v1.** They require a separate product approval before being added to a future SDK release or included in the cross-language parity contract.

**TypeScript Secret Key policy:** Any TypeScript client configured with a Secret Key is server-only. The supported runtime categories are Node.js, serverless, and edge runtimes. Browser and web-worker execution are prohibited. SSR and React Native require separate compatibility clarification before they are treated as supported runtimes.

## 6. Numbered Features

| ID | Feature | Description |
|---|---|---|
| SDK-F01 | Client configuration and authentication | Configure base URL and project or organization credentials; sign each request using the appropriate credential scope. |
| SDK-F02 | Project management — **approved v1 scope** | Create, retrieve, list, update, and change project status using organization-scoped credentials. |
| SDK-F03 | Room lifecycle and meeting access — **approved v1 scope** | Create quick and scheduled audio/video rooms, create invitation links, join, start, end, inspect status, list active rooms, and fetch past rooms. Meeting links and tokens are returned exactly as raw strings supplied by the API; callers are responsible for handling them securely. No meeting UI is included. |
| SDK-F04 | Analytics — **approved v1 scope** | Retrieve analytics payloads for a room through the Qriib API resource. |
| SDK-F05 | Recordings — **approved v1 scope** | Retrieve recording metadata and recording links through the Qriib API resource. |
| SDK-F06 | Unified error contract | Return language-native Qriib SDK exceptions/errors with HTTP status, safe server details, request context, and no automatic retries. |
| SDK-F07 | Diagnostics and privacy | Offer opt-in request diagnostics that redact API secrets, authorization material, meeting links, and meeting tokens completely. |
| SDK-F08 | Cross-language contract parity | Maintain matching supported resources, validation rules, authentication scope, error categories, and documentation across Flutter, TypeScript, and Python. |
| SDK-F09 | Distribution and release management | Publish official packages to pub.dev, npm, and PyPI using Semantic Versioning and coordinated version numbers when feature sets are equivalent. |

## 7. User Journeys

### External developer: project-scoped room operation

1. Install the official package for Flutter, TypeScript, or Python.
2. Obtain a project API key, secret key, and project ID from a secure application or server-side configuration source.
3. Create a Qriib client with the base URL and project credentials.
4. Call a room operation with the project ID and required request fields.
5. Receive a typed result or a safe, structured SDK error.
6. If access information contains a meeting link, treat the raw string as sensitive, keep it out of logs, and pass it only to the application's approved meeting flow.

### Internal or administrator developer: organization-scoped project operation

1. Install the language package and load organization credentials from a secure environment.
2. Create a Qriib client configured for organization operations.
3. Create, list, retrieve, update, or change a project's status.
4. Handle success and failure through the same safe error contract used by other resources.

## 8. Rules and Edge Cases

- Project-scoped methods require valid project credentials and, where applicable, a project ID.
- Organization-scoped project-management methods require valid organization credentials; project credentials must not silently substitute for them.
- A client may contain both project and organization credentials. Each method selects the credential scope required by its own public contract; it does not reject this combined configuration merely because both scopes are present.
- Meeting links and tokens are returned as raw API strings. The SDK documentation must warn callers not to log, persist insecurely, or expose these values to unauthorized users.
- A TypeScript client configured with a Secret Key must reject initialization before any request when it detects a browser-like runtime. This guard has no bypass flag or override option. It is a defense against accidental client-side usage and does not replace the requirement to keep Secret Keys out of browser bundles.
- The SDK must validate required client-side parameters before making a network request when validation is defined by the public contract.
- The SDK must not automatically retry authentication failures, rate limits, network failures, or 5xx responses. Consumers choose whether and how to retry.
- Errors must distinguish authentication/authorization, validation, rate-limit, network, server, and unknown failures where the server response permits it.
- Sensitive values, including API secrets, authorization signatures, meeting links, and meeting tokens, must be fully redacted from diagnostics and exceptions.
- An API response that lacks an expected field must produce a documented SDK-level failure or nullable result according to the individual method contract; it must not be silently treated as success.
- All three language packages must preserve the same logical behavior even when language idioms differ.

## 9. Integrations and Dependencies

| Integration | Direction | Boundary |
|---|---|---|
| Qriib Core API | SDK to Qriib | HTTPS API calls for projects, rooms, analytics, recordings, and other approved resources. |
| Qriib meeting system | Qriib Core API / SDK boundary | Meeting-related access data is obtained through approved API responses; the SDK does not own the user interface or media session. |
| Flutter ecosystem | Package consumer to pub.dev | Official Flutter distribution and Dart/Flutter-compatible public API. |
| JavaScript/TypeScript ecosystem | Package consumer to npm | Official TypeScript package with typed public contracts. |
| Python ecosystem | Package consumer to PyPI | Official Python package with equivalent resource and error contracts. |

## 10. Shared Contracts

- **Authentication contract:** Project credentials sign most requests; organization credentials sign project creation and management requests.
- **Evidence-based V4 signing contract:** The existing Flutter and TypeScript implementations agree on `key` and `hash-signature` headers. `hash-signature` is Base64-encoded HMAC-SHA256 using the selected credential scope's Secret Key as UTF-8 key material. Before HMAC calculation, the signing input replaces CRLF with LF and trims surrounding whitespace. For `GET` and `DELETE`, the signing input is the transmitted API path including `/api/v4` and its URL-encoded query string in emitted parameter order. For JSON `POST`, `PUT`, and `PATCH`, the signing input is the exact serialized JSON string sent as the request body; request-path query parameters on a JSON write are not included in the signing input. This is evidence from the current SDK implementations and fixed signing vectors. Multipart-body signing is deferred because it is relevant only to out-of-scope Branding endpoints.
- **Scope contract:** Each public method declares whether it requires project or organization credentials and selects that scope from the credentials available on the client. It rejects missing required credentials before sending a request; a client that contains both scopes is valid.
- **TypeScript runtime contract:** A Secret Key-bearing TypeScript client supports Node.js, serverless, and edge runtimes only. It rejects initialization in a browser-like runtime before sending a request, with no bypass. SSR and React Native remain explicitly unclassified until separately clarified.
- **Error contract:** Every failure surfaces as a Qriib SDK error with a stable category, safe message, HTTP status when available, and safe response details. Raw secrets and meeting tokens are never included.
- **Parity contract:** A capability is considered available only when its public behavior and documentation exist in Flutter, TypeScript, and Python, unless explicitly versioned as a temporary exception.
- **Compatibility contract:** Semantic Versioning governs public API changes. Breaking public-contract changes require a major version increment.

## 11. Non-Functional Requirements

| Area | Requirement |
|---|---|
| Security | Never persist credentials; fully redact secrets and meeting tokens from errors and logs; use HTTPS endpoints. TypeScript Secret Keys are server-only and must never be shipped in a browser bundle. |
| Reliability | No hidden retries; deterministic parameter validation; clear classification of transport and HTTP failures. |
| Performance | Minimize SDK overhead beyond request signing, serialization, and response parsing; do not introduce UI or media runtime dependencies. |
| Documentation | Each language package documents installation, client setup, credential scopes, every public method, errors, and safe logging behavior. |
| Language support | Flutter, TypeScript, and Python receive the same approved feature set and contract semantics. |
| Testability | Shared behavior is verified through contract tests, resource tests, error/redaction tests, and request-signing tests in every language. |
| Observability | Opt-in diagnostics are useful for troubleshooting but contain no credentials, signatures, meeting links, or tokens. |
| TypeScript runtime safety | Reject Secret Key-bearing client initialization in browser-like runtimes; support Node.js, serverless, and edge runtimes only. SSR and React Native require a separate compatibility decision. |

## 12. Priorities and Success Metrics

### Priorities

1. **P0:** Secure authentication/signing, safe error handling, and complete sensitive-data redaction.
2. **P0:** Feature and contract parity across Flutter, TypeScript, and Python for the approved API surface.
3. **P1:** Clear developer documentation and runnable examples for each language.
4. **P1:** Reliable publication and Semantic Versioning across pub.dev, npm, and PyPI.
5. **P2:** Additional Qriib resources after their API contracts and parity requirements are approved.

### Success Metrics at Three Months

- Number of distinct external customers actively using at least one official Qriib SDK in production or validated integration environments.
- Number of internal teams using an official SDK instead of direct, duplicated HTTP/signing implementations.
- Percentage of approved capabilities that have verified parity across Flutter, TypeScript, and Python.
- Number and severity of support issues attributable to authentication, unclear errors, or missing documentation.

## 13. Impact Analysis

Because Qriib SDK is a public integration boundary that handles API secrets and meeting tokens, a defect can affect both external customers and internal Qriib services.

| Failure area | Impact on external developers | Impact on internal systems | Required protection |
|---|---|---|---|
| Request signing defect | Valid requests fail, customers cannot create or manage Qriib resources, and production applications may be interrupted. | Increased failed-request volume and support load; valid internal workflows may be blocked. | Contract tests for canonical signing, credential-scope validation, and controlled staged release. |
| Secret or token disclosure | Customer credentials or meeting access may be exposed through logs, exceptions, telemetry, copied diagnostics, or unsafe caller handling of raw meeting-link strings. | Unauthorized access risk, incident response, credential rotation, and trust damage. | Mandatory redaction tests, safe error serialization, no SDK credential persistence, and prominent caller documentation for raw meeting-link strings. |
| Public-contract regression | A package update breaks customer builds or changes request behavior unexpectedly. | Version fragmentation and support burden across internal teams. | Semantic Versioning, compatibility tests, deprecation policy, and release notes. |
| Incorrect endpoint or schema handling | Customer data may be rejected, misread, or sent with unintended values. | Invalid operations, inconsistent resource state, or increased API error rates. | Request/response contract tests and explicit handling of malformed responses. |
| Incorrect credential scope | Project operations may fail or organization management calls may be made with an invalid scope. | Unauthorized or failed administrative operations; audit and support impact. | Per-method scope declaration and preflight configuration validation. |
| Dependency or registry compromise | Consumers may install a broken or malicious package version. | Broader supply-chain and operational impact. | Locked dependencies, package provenance, security review, and emergency deprecation guidance. |

## 14. Rollback Plan

Published package versions on npm, pub.dev, and PyPI are treated as immutable. Rollback means stopping adoption of the faulty release, publishing a corrected version, and clearly directing consumers to a safe version; it does not mean rewriting a published package archive.

1. **Detect and classify:** Confirm the affected package, version, language, failure mode, data-exposure risk, and affected API operations.
2. **Contain:** Pause release automation and package promotion. If the issue exposes credentials or meeting tokens, rotate affected credentials and follow the Qriib security-incident process immediately.
3. **Communicate:** Publish an advisory and release note identifying the affected version, impact, safe version or temporary pin, and any required consumer action. Do not include sensitive data.
4. **Registry action:** Deprecate the affected npm version where supported; mark or document unsafe Flutter/Python versions through the official package and release channels. Never unpublish a version unless the registry policy and incident owner explicitly approve it.
5. **Correct:** Publish a patched version with the smallest safe change, a regression test, and verification in all three language packages when parity is affected.
6. **Recover:** Update installation guidance and example applications to the safe version; monitor error rates, adoption, and support reports until recovery criteria are met.
7. **Review:** Record the root cause, impact, timeline, corrective action, and any contract or test additions needed to prevent recurrence.

## 15. Dependency Matrix

| Dependency / consumer | Type | Relationship | Criticality | Owner / contract status |
|---|---|---|---|---|
| Qriib Core API | Internal system | Primary HTTPS API and authentication/signing target for all resource operations. | Critical | JSON/read signing behavior and known routes are evidenced locally; multipart signing and authoritative endpoint schemas still require formalization. |
| Qriib meeting system | Internal system | Provides meeting-related access information through approved Qriib API responses. The SDK does not own its UI or media session. | Critical | Local integration identifies raw `final_link` handling and nested token fields; guaranteed response fields, expiry, and permissions still require formalization. |
| Flutter / pub.dev | External ecosystem and registry | Distributes the official Flutter package to customer and internal applications. | Critical | Registry publishing, package provenance, and rollback guidance required. |
| TypeScript / npm | External ecosystem and registry | Distributes the official TypeScript package to customer and internal applications. | Critical | Registry publishing, package provenance, and deprecation policy required. |
| Python / PyPI | External ecosystem and registry | Distributes the official Python package to customer and internal applications. | Critical | Registry publishing, package provenance, and rollback guidance required. |
| External customer applications | External consumers | Use public package contracts to call Qriib APIs. | Critical | Backward compatibility, documentation, and error contracts are required. |
| Internal Qriib engineering teams | Internal consumers | Use official packages instead of duplicated HTTP/signing implementations. | Critical | Same parity and compatibility contract as external consumers. |

## 16. Evidence-Based V4 Endpoint Inventory

This inventory records routes and fields found in the current Flutter/TypeScript clients and the local V4 REST audit. It is **not** an authoritative OpenAPI schema: a response field is listed only when local evidence identifies it, and conflicts remain open in Section 17.

| Resource | Method and path | Known request shape | Known response evidence |
|---|---|---|---|
| Analytics | `GET /analytics/get_analytics` | Query: `room_id`. | `{data, status}` is documented in the local V4 audit. |
| Projects | `POST /projects/create_project` | Body: `organization_id`, `project_name`; historical Flutter V4 code also supports optional `limits`. | Example fields: `message`, `status`; errors may include `errors`. |
| Projects | `GET /projects/get_project` | Query: `project_id`. | Example field: `project`. |
| Projects | `GET /projects/get_projects` | Query: `organization_id`. | Example fields: `organization`, `projects`. |
| Projects | `PUT /projects/update_project/{projectId}` | Body has at least one of `default_project`, `webhook_url`, `logout_url`, `room_features`, `default_lock_settings`. | Example field: `message`. |
| Projects | `PUT /projects/update_project_status` | Query: `project_id`; body: `status` of `active` or `inactive`. | Example fields: `message`, `status`. |
| Rooms | `POST /rooms/create_quick_audio_room` | `project_id`, `client_room_id`, `metadata.room_title`; current clients may also send `name`, `moderator_id`, `max_participants`, `empty_timeout`, `metadata.welcome_message`, `metadata.room_features.room_duration`. | `room_id` is expected; local client types may also accept `status`, `message`, and optional `final_link`. |
| Rooms | `POST /rooms/create_quick_video_room` | Same known request shape as quick audio. | Same known response evidence as quick audio. |
| Rooms | `POST /rooms/create_schedule_audio_room` | Quick-room fields plus `start_at`. | `room_id` is expected; full response shape is not stable. |
| Rooms | `POST /rooms/create_schedule_video_room` | Quick-room fields plus `start_at`. | `room_id` is expected; full response shape is not stable. |
| Rooms | `POST /rooms/start_schedule_room` | Body: required `room_id`; optional `name`. | Local V4 reference documents `room_id` and `started`; current meeting integration also supports an optional `final_link`. |
| Rooms | `POST /rooms/create_invitation_link` | Body: `room_id`, `role` of `host`, `moderator`, or `attendee`. | Local client evidence accepts `invitation_link` or `invitation_url`; stable response shape is not formalized. |
| Rooms | `POST /rooms/join_room` | Body: `room_id`, `user_info.name`, optional `is_admin`/`is_hidden`; role is sent as `user_info.user_metadata.role`. | Local V4 reference documents `joined`; current meeting integration also supports an optional participant-specific `final_link`. |
| Rooms | `POST /rooms/end_room` | Body: `room_id`. | Documented field: `ended`. |
| Rooms | `POST /rooms/fetch_past_rooms` | Current TypeScript client requires `project_id`; optional `room_ids`, `from`, `limit`, `order_by` of `ASC`/`DESC`. | Local client evidence accepts `rooms` or `result`; stable item schema is not formalized. |
| Rooms | `GET /rooms/get_active_room_info` | Query: `room_id`. | Local V4 audit identifies `room` with at least `room_id`, `status`. |
| Rooms | `GET /rooms/get_active_rooms_info` | No request parameters. | Local V4 audit identifies `rooms`, with at least `room_id`, `status` per item. |
| Rooms | `GET /rooms/room_status` | Query: `room_id`. | Local V4 audit identifies `status` and optional `room_id`. |
| Recordings | `GET /recordings/get_record` | Query: `room_id`. | `{data, status}`; data is known to include `room_id` and `url` in local V4 reference evidence. |
| Recordings | `GET /recordings/get_recording_link/{recording_id}` | Path: `recording_id`. | Existing clients disagree whether this is JSON or a binary download; no stable response schema is available. |
| Recordings | `GET /recordings/get_records` | Query: `project_id`. | Local V4 audit identifies `count` and `items`; items include at least `id`, `created_at`, `url`. |
| Branding — **out of scope for v1** | `POST /branding` | Multipart `project_id`; optional `fav_icon`, `logo`, `dark_logo`, `mobile_logo`, `mobile_dark_logo`. | Existing TypeScript type expects `message`, `branding`; not part of the v1 SDK contract. |
| Branding — **out of scope for v1** | `PATCH /branding` | Same known multipart fields as create branding. | Existing TypeScript type expects `message`, `branding`; not part of the v1 SDK contract. |
| Webhooks — **out of scope for v1** | `GET /webhook/get_room_events/{room_id}` | Path: `room_id`. | Local V4 audit identifies `events` with `event`, `user_id` examples; not part of the v1 SDK contract. |
| Webhooks — **out of scope for v1** | `POST /webhook/get_room_events/{room_id}` | Path and body: `room_id`, `user_info`. | Local V4 audit reports inconsistent path/body documentation; not part of the v1 SDK contract. |

Branding and Webhooks are retained in this inventory only as reference evidence. They are excluded from v1 and from the v1 cross-language parity contract.

## 17. Open and Deferred Questions

The following items are intentionally unresolved. They must be formalized before implementation contracts, generated code, or automated conformance tests are approved.

| ID | Disposition | Open question | Information required | Risk if unresolved |
|---|---|---|---|
| OQ-01 | **Deferred — future Branding release; not a v1 blocker** | How are multipart V4 requests canonically signed? | Resolve the conflict between the TypeScript implementation, which signs `project_id`, and the historical Flutter V4 implementation, which signs exact multipart bytes. Confirm whether multipart boundaries and file bytes are part of the signed input. | Future Branding requests can be rejected or signed incorrectly; v1 has no multipart endpoints. |
| OQ-02 | **Open — v1 blocker** | What is the authoritative meeting-access response contract? | Confirm which room operations guarantee `final_link`, its exact URL/query format, whether the nested token is always a JWT, expiry/refresh behavior, role/permission semantics, and server failure responses. Current evidence only proves that the Flutter meeting integration reads `token` from a raw `final_link` and decodes `tool_token`, `livkit_token`, and `chat_token` from its JWT payload. | Broken meeting integrations or inadvertent exposure of sensitive access data. |
| OQ-03 | **Open — v1 blocker** | Which evidence-based endpoint fields are authoritative and which are legacy/client assumptions? | Resolve known response conflicts (`final_link` versus documented room-operation examples, `invitation_link` versus `invitation_url`, recording-link JSON versus binary), confirm mandatory/optional create-room fields, and define pagination/idempotency/error schemas. | Cross-language drift, incompatible SDK behavior, and incorrect customer requests. |

## Approval Boundary

This blueprint defines product scope and constraints only. No implementation code, public method signatures, or test suites may be created until the gap audit is reviewed and the blueprint is approved.
