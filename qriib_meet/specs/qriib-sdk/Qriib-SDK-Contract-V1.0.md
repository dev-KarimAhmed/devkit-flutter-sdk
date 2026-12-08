# Qriib SDK Contract — V1.0

**Audience:** SDK authors (internal and external), integrators. **This is the artifact SDKs pin to.** Per the source blueprint, once published, this contract cannot be withdrawn — only versioned forward. Anything not in this document (internal broker auth, downstream retry logic, etc.) is implementation detail covered in `04-contracts.md` and is not something an SDK should depend on.

## 1. Base address

One namespace for every control-plane operation:

```
/api/v4/client/*
```

Media (LiveKit/WebRTC) and realtime chat/engine events are **never** reached through this namespace — they remain direct connections using addresses and tokens this gateway publishes (see §4).

## 2. Authentication

A single credential type: the **session token**. No SDK ever holds a project `apiKey`/`secretKey`.

```
Authorization: Bearer <session_token>
```

## 3. Bootstrap flow

```
POST /api/v4/client/session
Body: { "code": "<single-use code from final_link>" }

→ 200 { session, services, capabilities, features, branding }
→ 401 { error: { code: "CODE_SPENT" | "CODE_EXPIRED", message, status: 401 } }
```

```
POST /api/v4/client/session/refresh
Authorization: Bearer <session_token>

→ 200 { session, services }   // participant_id unchanged from original session
→ 401 { error: { code: "SESSION_INVALID", message, status: 401 } }
```

## 4. Service directory (`services` in the session response)

```json
{
  "livekit": { "url": "wss://...", "token": "..." },
  "chat":    { "url": "https://...", "token": "...", "expires_in": 3600 },
  "recorder": { "available": true },
  "polls":    { "available": false }
}
```

**Rule:** a service the participant is not entitled to is **omitted entirely** — never returned as an empty string or null placeholder.

## 5. Capabilities (`capabilities` in the session response)

```json
{
  "start_recording": { "allowed": false, "reason": "recording_locked_by_host" },
  "mute_others":      { "allowed": true, "reason": null },
  "screen_share":     { "allowed": true, "reason": null }
}
```

**This is a rendering hint, not a security boundary.** An SDK may use it to enable/disable a button, but must handle the server refusing the actual call anyway — the server always re-checks at call time, and its answer wins.

## 6. Brokered control-plane endpoints

| Endpoint | Purpose | Availability |
|---|---|---|
| `POST /client/recording/start` | Start room recording | V1.0 first release |
| `POST /client/recording/stop` | Stop room recording | V1.0 first release |
| `GET /client/recording/status` | Poll recording status *(discouraged — consume events instead)* | V1.0 first release |
| `GET /client/participants` | List current participants, bots excluded | Next release |
| `POST /client/participants/{id}/mute` | Host-only mute | Next release |
| `POST /client/participants/{id}/remove` | Host-only remove | Next release |
| `GET /client/chat/history` | Chat history matching the socket's delivery | Next release |
| `GET /client/chat/upload-url` | Pre-signed upload URL for chat attachments | Next release |
| `GET/POST /client/polls/*` | Poll creation and reads | Next release |

## 7. Error contract

Every error, from every endpoint, without exception:

```json
{ "error": { "code": "DOWNSTREAM_UNAVAILABLE", "message": "human-readable, safe to log", "status": 503 } }
```

`code` is the only field an SDK should branch logic on. `message` is for logs/debugging, not for user-facing display without localization. `code` values are stable across versions; new codes may be added, existing ones are never repurposed.

## 8. Rate limiting

Exceeding your per-participant limit returns `429` with a `Retry-After` header. There is no documented support for polling any endpoint as a substitute for consuming realtime events — polling is rate-limited like any other call, not exempted.

## 9. What this contract explicitly promises will NOT change without a new version

- The shape of `services`, `capabilities`, and the error envelope.
- The meaning of `session.participant_id` staying stable across a `refresh` call.
- That a capability with `allowed: false` always carries a non-null `reason`.

## 10. What this contract explicitly does NOT promise

- That every listed endpoint is available today — see the Availability column; several are gated behind backend dependencies not yet built (`Q: see the module's dependency matrix`).
- Any particular latency — non-functional numbers are tracked separately and are non-binding until a reference environment is confirmed.
- That `capabilities` reflects role changes that happen mid-meeting after the session response was issued — the SDK must re-resolve locally from live metadata events using the same published capability specification (§5).

---

**Version:** V1.0 — Draft, not yet signed off. SDKs should not pin to this until the source blueprint's sign-off blockers (`Q-01`, `Q-07`, `Q-11`, `Q-13` — see `README.md`) are resolved.
