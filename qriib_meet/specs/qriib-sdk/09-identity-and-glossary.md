# Identity & Glossary — Qriib SDK Gateway

Extracted from the host (`devkit-backend`). No synonyms invented; where repos disagree, the canonical term is named. This document is mandatory for Level 3 modules and is appended to the Context File so agents and humans read the same vocabulary.

## Identity Card

| Field | Value |
|---|---|
| **Module name** | Qriib SDK Gateway |
| **Identifier** | `DEVKIT-SDK-GATEWAY` |
| **Version** | V1.0 |
| **Host product** | `devkit-backend` — Qriib DevKit V4 |
| **Family** | Platform |
| **Decision owner** | *[unassigned — blocking, see `README.md`]* |
| **Rigor level** | Third — Critical |

## Glossary

| Term | Precise definition | What it does NOT mean |
|---|---|---|
| **Gateway** | The `/api/v4/client/*` namespace plus the four internal layers serving it | Not a separate service · not a proxy for media or sockets |
| **Control plane** | Request/response operations: create, start, stop, list, fetch | Not media · not realtime events |
| **Data plane** | Persistent connections: WebRTC media, Socket.IO chat, engine WebSocket | Not HTTP · **cannot be proxied** |
| **Brokered** | devkit calls the downstream on the SDK's behalf; the SDK never sees that service | Not forwarding a client credential — devkit authenticates as itself |
| **Direct** | The SDK connects to a service itself, using a credential devkit issued and an address devkit published | Not unmanaged — devkit still governs access |
| **Session token** | devkit-signed JWT carrying `qriib_session { room_id, project_id, participant_id, exp }` | Not `tool_token` · not a LiveKit token · **carries no `role`** |
| **Code** | Single-use, short-lived value in `final_link`, exchanged for a session | Not a credential — worthless after one redemption |
| **Capability** | A resolved boolean plus reason: *may this participant do this, in this room, now* | **Not an authorization decision** — a rendering hint. The server enforces at call time |
| **Project credential** | `apiKey` + `secretKey`, HMAC-signed | Server-only. Extractable from any app binary |
| **`room_id`** | Qriib room identifier; also the LiveKit room name | Not the LiveKit `sid` — that is `internal_room_id`. The recorder calls this `meeting_id` |

## Personas

| Persona | Who they are | What they care about | Technical skill |
|---|---|---|---|
| **SDK author (internal)** | Qriib engineer maintaining the Flutter, TypeScript, or Python SDK | One contract to code against · downstream changes absorbed for them | High |
| **SDK author (external)** | A customer or partner building their own UI kit | Time to first working call · not learning Qriib's internals | High in their platform, none in Qriib's architecture |
| **Integrator** | Developer at an LMS or edtech vendor wiring an SDK into an existing app | Shipping in days · not shipping a secret by accident | Medium-high, low in WebRTC |
| **Customer backend developer** | Writes the server that creates rooms | Existing `/api/v4/*` continues to work untouched | Medium |
| **End participant** | Teacher or student in a meeting | Indirect — inherits correctness of capabilities and consent state | None |

## Axioms (invariants that must never be violated)

- A session token is scoped to exactly one room and one participant — it never grants access beyond that.
- A code redeems exactly once; a second redemption always fails.
- `apiKey`/`secretKey` never appear in any client-facing response, log, or crash report.
- A capability's `false` value always carries a non-null machine-readable `reason`.
- The gateway holds no LiveKit credentials — media stays governed by the engine alone.

## Boundaries (what this module explicitly does not decide)

- What a UI kit renders — that is each SDK/kit's own concern.
- The recorder's or engine's internal role/lock logic — the gateway brokers to it, never re-implements it.
- Whether `/api/v4/*` routes, payloads, or auth change — they do not, by design (see `07-impact-analysis.md`).
