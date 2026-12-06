# Qriib SDK Glossary

**Status:** Draft  
**Language:** English canonical terminology

| Term | Definition |
|---|---|
| API Key | Public identifier paired with a Secret Key and sent in the `key` HTTP header. It identifies the selected Qriib credential scope. |
| API Version | The versioned HTTP API namespace. The current SDK evidence uses `/api/v4`. |
| Authentication Error | An SDK error category for failed or unauthorized credentials, commonly associated with HTTP 401 or 403. |
| Base URL | The root address used by the client before a resource path, for example `https://api.qriib.dev/api/v4`. |
| Browser-like Runtime | A runtime with browser characteristics such as a DOM/window environment. Secret Key-bearing TypeScript clients must reject initialization in this runtime. |
| Canonical Operation | A language-independent SDK operation name used to verify parity across Flutter, TypeScript, and Python. |
| Client | The configured SDK object that owns credential scopes, transport, resource groups, diagnostics, and error behavior. |
| Contract Parity | Equivalent public behavior, parameter semantics, credential scope, signing, error categories, and documentation across supported languages. |
| Credential Scope | The authorization context required by an operation: Project Scope or Organization Scope. |
| Diagnostics | Optional SDK output intended for troubleshooting. It must redact all sensitive values. |
| Edge Runtime | A server-side runtime executed close to users or at the network edge. It is an officially supported TypeScript runtime category, subject to deployment keeping Secret Keys private. |
| Endpoint | An HTTP method and path exposed by the Qriib Core API, such as `GET /rooms/room_status`. |
| Error Category | A stable SDK classification such as configuration, validation, authentication, not found, rate limit, network, server, or unknown. |
| Final Link | A raw meeting access string returned by some room-related API responses according to local evidence. It is sensitive and must not be logged. [BLOCKED - Pending backend confirmation: OQ-02] Its guaranteed availability and lifecycle are not finalized. |
| Flutter | The Dart/Flutter platform for one official Qriib SDK package. |
| HMAC-SHA256 | Hash-based Message Authentication Code using SHA-256. It is used to create the current evidence-based `hash-signature` value. |
| HTTP Status | The numeric response status returned by the API, such as 400, 401, 404, 422, 429, or 500. |
| Invitation Access Value | The shareable room invitation value returned by the invitation endpoint. [BLOCKED - Pending backend confirmation: OQ-02] Its authoritative field name is not finalized. |
| JSON Write | A POST, PUT, or PATCH request with a serialized JSON request body. Existing SDK evidence signs the exact transmitted JSON string. |
| Meeting Access Contract | The backend-defined contract for meeting-related access responses, including `final_link`, token lifecycle, permissions, and failure behavior. [BLOCKED - Pending backend confirmation: OQ-02] |
| Meeting Link | See Final Link. This phrase is used in developer-facing documentation as a security warning. |
| Meeting Token | Sensitive access material contained in or derived from a meeting link. It must never appear in SDK logs, diagnostics, or exception messages. |
| Node.js | A supported TypeScript server runtime for Secret Key-bearing clients. |
| Open Question | A documented requirement intentionally left unresolved rather than assumed. It blocks only the contracts explicitly marked with its identifier. |
| Organization Credentials | API Key and Secret Key associated with an organization. They are used for v1 project-management operations. |
| Organization Scope | The credential scope selected by v1 project-management methods. |
| Out of Scope | A known capability intentionally excluded from the stated release. Branding and Webhooks are out of scope for v1. |
| Project Credentials | API Key and Secret Key associated with a Qriib project. They are used for v1 room, analytics, and recording operations. |
| Project ID | Identifier that associates most resource operations with a Qriib project. |
| Project Scope | The credential scope selected by room, analytics, and recording methods. |
| Qriib Core API | The primary Qriib HTTP API used by the SDK for project, room, analytics, and recording operations. |
| Qriib SDK | The family of official Flutter, TypeScript, and Python client libraries governed by this specification. |
| Raw API Response | A JSON object preserved without inventing undocumented typed fields. It is used while an endpoint response schema remains incomplete. [BLOCKED - Pending backend confirmation: OQ-03] applies only to the unresolved typed field set. |
| Rate Limit Error | An SDK error category for HTTP 429. It may expose a parseable `Retry-After` value when the server supplies one. |
| Redaction | Removing or masking sensitive values before diagnostics, logs, exceptions, telemetry, or copied output are exposed. |
| Request Signing | Computing `hash-signature` from an evidence-based canonical request target or exact JSON body using the selected Secret Key. |
| Room | A Qriib audio or video meeting resource that may be quick, scheduled, active, past, or ended. |
| Room Metadata | Display/configuration information sent with room creation, including `room_title`, optional welcome message, and optional duration. |
| Secret Key | Sensitive signing material paired with an API Key. The SDK never persists it and TypeScript clients must use it only in supported server runtimes. |
| Semantic Versioning | Versioning policy using `MAJOR.MINOR.PATCH`: major for breaking changes, minor for compatible features, patch for compatible fixes. |
| Serverless Runtime | A server-executed function runtime. It is an officially supported TypeScript runtime category when Secret Keys remain private. |
| SSR | Server-side rendering. Its TypeScript runtime compatibility is not yet classified and requires a separate decision. |
| TypeScript | The JavaScript/TypeScript platform for one official Qriib SDK package. |
| Validation Error | An SDK error category for invalid request data, commonly associated with HTTP 400 or 422. |
| v1 | The first approved Qriib SDK release scope: Projects, Rooms, Analytics, and Recordings. |
| Web Worker | A browser worker runtime. It is prohibited for Secret Key-bearing TypeScript client initialization. |
