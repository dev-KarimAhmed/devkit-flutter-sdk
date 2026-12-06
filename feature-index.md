# Qriib SDK Feature Index

**Status:** Draft — planning baseline  
**Scope:** v1

| Feature ID | Feature | v1 Scope | Status | Completion | Notes |
|---|---|---|---|---:|---|
| SDK-F01 | Client Configuration and Authentication | Yes | Ready for implementation | 85% | Credential scopes and JSON/read signing are evidenced. Multipart signing is deferred because Branding is outside v1. TypeScript server-only policy is decided. |
| SDK-F02 | Project Management | Yes | Ready for implementation with raw responses | 70% | Five operations and organization scope are defined. Stable typed response schemas are [BLOCKED - Pending backend confirmation: OQ-03]. |
| SDK-F03 | Room Lifecycle and Meeting Access | Yes | [BLOCKED - Pending backend confirmation: OQ-02] and [BLOCKED - Pending backend confirmation: OQ-03] | 55% | Request routes and common fields are known. `final_link` guarantees, invitation response naming, response field requirements, and stable room models remain blocked. |
| SDK-F04 | Analytics | Yes | Ready for implementation with raw inner data | 75% | Route and outer `{data, status}` envelope are evidenced. Typed `data` schema is [BLOCKED - Pending backend confirmation: OQ-03]. |
| SDK-F05 | Recordings | Yes | [BLOCKED - Pending backend confirmation: OQ-03] | 60% | Record and list routes are known. Recording-link JSON-versus-binary contract and stable item schemas remain blocked. |
| SDK-F06 | Unified Error Contract | Yes | Ready for baseline implementation | 75% | Local configuration and HTTP category mapping are [BLOCKED - Pending backend confirmation: OQ-03] for backend-specific stable error-code schemas. |
| SDK-F07 | Diagnostics and Privacy | Yes | Ready for implementation | 80% | Redaction and opt-in diagnostics are defined. This feature must be validated with sensitive-data test vectors. |
| SDK-F08 | Cross-Language Contract Parity | Yes | [BLOCKED - Pending backend confirmation: OQ-02] and [BLOCKED - Pending backend confirmation: OQ-03] | 50% | Method inventory, signing, and baseline error parity can proceed. Meeting and typed-response parity cannot finalize. |
| SDK-F09 | Distribution and Release Management | Yes | Ready for implementation | 70% | Registry targets, Semantic Versioning, and rollback policy are defined; registry ownership/provenance execution details require operational confirmation. |

## Deferred Capabilities

| Capability | Status | Reason |
|---|---|---|
| Branding | Deferred after v1 | Explicitly out of v1 scope. Multipart signing conflict is recorded as deferred `OQ-01`. |
| Webhooks | Deferred after v1 | Explicitly out of v1 scope and excluded from v1 parity. |

## Completion Interpretation

- Completion percentages represent specification readiness, not implementation progress.
- “Ready for implementation with raw responses” means request behavior is specified but unknown response fields must remain untyped and preserved.
- “Blocked” means implementation must not finalize the indicated public contract until its Open Question is confirmed.
