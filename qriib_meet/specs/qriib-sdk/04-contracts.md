# Contracts — Qriib SDK Gateway (internal)

Per the "Contracts-First" technique: every interface between the gateway and (a) the SDKs and (b) the downstream services is pinned here before broker implementation begins. The externally-published version of the session/service-directory contract lives in `Qriib-SDK-Contract-V1.0.md` — this file covers the full internal surface, including downstream-facing contracts SDKs never see directly.

## 1. Client-facing namespace — `/api/v4/client/*`

Full endpoint list, request/response shapes, and error codes: see `Qriib-SDK-Contract-V1.0.md`. This section covers what is **not** published externally.

## 2. Session token (internal structure)

```
qriib_session {
  room_id: string
  project_id: string
  participant_id: string
  exp: number         // recorded, NOT enforced in V1.0 — see F-02
}
```

**Signing:** HS256 with the devkit signing key, `kid` header present. Gated by `JWT_SIGNING_ENABLED` (default off, per-project evaluable).
**Constraint:** `role` is never included — it changes mid-meeting via `alterRole` and would go stale immediately.

## 3. Capability object (published as a specification — F-04)

```json
{ "allowed": false, "reason": "recording_locked_by_host" }
```

Every capability key returns this shape. An unknown key returns `{ "allowed": false, "reason": "unknown_capability" }`, never an exception. **This is a rendering hint, not an authorization decision** — enforcement happens downstream, at call time, where live LiveKit metadata is visible.

**Compatibility rule:** this specification is versioned. SDKs re-apply it locally on metadata-change events (e.g. `alterRole`), so the resolver's logic and every SDK's local re-resolution must produce identical results for the same input — enforced via a shared test-vector set (see `06-test-plan.md`, resolving source blueprint risk `R-04`).

## 4. Uniform error envelope (F-06)

```json
{ "error": { "code": "DOWNSTREAM_UNAVAILABLE", "message": "The recorder service did not respond in time.", "status": 503 } }
```

**Rule:** the broker layer translates every downstream error into this shape while **preserving the downstream's specific reason** — never flattening every failure into one generic message (the mistake this module explicitly does not repeat from the engine's existing behavior).

## 5. Broker contracts (gateway → downstream)

| Broker | Downstream | Auth sent | Maps to |
|---|---|---|---|
| Recorder (`F-10`) | `RECORDER_URL` | `X-Service-Key` + `X-On-Behalf-Of` (from verified session claim) | `sdk/recorder_api_transport.py`, following the existing `analytics_api_transport.py` pattern |
| Polls (`F-11`) | Polls service | TBD — surface unverified (`D-09`) | New transport, cheapest to build once verified |
| Chat history (`F-12`) | Chat service HTTP | Existing chat auth | Blocked until the Chat App Integration Guide (`D-07`) is obtained |
| Participants (`F-13`) | Engine | TBD — requires new HTTP routes (`D-08`) | Engine currently exposes mute/remove/promote over WebSocket only |

**Rule applied to every broker:** a per-broker timeout followed by a circuit-break; an unreachable downstream returns `503 DOWNSTREAM_UNAVAILABLE` for that capability only — a slow recorder must never hang a chat-history request.

## 6. Consumed contracts (this module as a client — unchanged)

| Contract | Owner | Used for |
|---|---|---|
| `validate_room_for_project`, `check_credit_limit_for_room`, `ProjectLimits` | Existing devkit policy layer | Enforcing credit limits before brokering a billed operation — stricter than today's uncheck behavior |
| `Rooms.room_features`, `default_lock_settings` | Existing room metadata | Sole input to the capability resolver (`F-04`) |
| Engine `/auth/room/*` | Engine | `API-KEY` + `HASH-SIGNATURE` — untouched, no new engine routes in this module |

None of these existing contracts is modified by this module — all are consumed as-is, per `07-impact-analysis.md`.
