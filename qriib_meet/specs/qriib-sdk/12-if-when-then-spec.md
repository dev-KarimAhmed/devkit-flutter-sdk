# Formal Specification (If · When · Then) — Qriib SDK Gateway

The machine-verifiable layer the methodology requires for Level 3 modules. Every behavior stated as `IF <precondition> WHEN <action> THEN <observable outcome>` — the document `06-test-plan.md`'s tests are derived from, not the other way around.

---

## F-01 — Client namespace and session verifier

```
IF   a request carries a valid, unexpired session token
WHEN it hits any /api/v4/client/* route
THEN the request is served
```

```
IF   a request carries a valid HMAC signature but no session token
WHEN it hits any /api/v4/client/* route
THEN it is rejected with 401 SESSION_INVALID
```

---

## F-02 — Signed meeting JWT

```
IF   a meeting JWT is minted with JWT_SIGNING_ENABLED=true for the project
WHEN it is verified against the devkit signing key
THEN verification succeeds
AND  the qriib_session claim contains room_id, project_id, participant_id, exp
AND  the claim does NOT contain a role field
```

```
IF   a signed meeting JWT has exactly one byte of its payload altered
WHEN verification is attempted
THEN verification fails
```

```
IF   a signed meeting JWT is decoded without the signing key (base64 decode only)
WHEN the inner payload is inspected
THEN tool_token, livkit_token, chat_token, poll_token, branding, logout_url are all present, unchanged from the pre-signing payload
```

---

## F-03 — Single-use code

```
IF   a code has never been redeemed and has not expired
WHEN POST /client/session is called with that code
THEN a valid session is returned
AND  the code's redeemed_at is set atomically
```

```
IF   a code's redeemed_at is already set
WHEN POST /client/session is called with that code again
THEN the request is rejected with 401 CODE_SPENT
```

```
IF   a code has expired and was never redeemed
WHEN POST /client/session is called with that code
THEN the request is rejected with 401 CODE_EXPIRED, distinguishable from CODE_SPENT
```

---

## F-04 — Capability resolver

```
IF   role R, lock settings L, and room features F are fixed
WHEN the resolver is invoked 100 times with (R, L, F)
THEN all 100 results are byte-identical
AND  every entry with allowed=false has a non-null reason
```

```
IF   a requested capability key is not recognized by the resolver
WHEN it is evaluated
THEN the result is { allowed: false, reason: "unknown_capability" }
AND  no exception is raised
```

---

## F-05 — Service directory

```
IF   participant P is entitled to LiveKit and chat but not the recorder or polls
WHEN the session response is constructed for P
THEN it contains a livekit entry and a chat entry with expires_in
AND  it contains no recorder or polls entry (not an empty string, entirely absent)
```

```
IF   a configured downstream is unreachable during session construction
WHEN the service directory is built
THEN that service is omitted from the response
AND  a warning is logged
AND  the response is still returned successfully for the entitled services
```

---

## F-06 — Uniform error envelope

```
IF   any /client endpoint produces an error, from any cause
WHEN the response is serialized
THEN it matches { error: { code: string, message: string, status: number } }
AND  the downstream's original reason (if any) is preserved in message, not replaced with a generic string
```

---

## F-07 — Session refresh

```
IF   a session with participant_id=P is active
WHEN POST /client/session/refresh is called with a valid session token
THEN new service tokens are returned
AND  the returned participant_id equals P
```

```
IF   a session token has expired
WHEN POST /client/session/refresh is called
THEN the request is rejected with 401 SESSION_INVALID
```

---

## F-08 — Per-participant rate limiting

```
IF   participant P has exceeded their configured limit within the current session
WHEN P makes another request
THEN the response is 429 with a Retry-After header
```

```
IF   participant P is over their limit
WHEN a different participant Q in the same room makes a request
THEN Q's request is processed normally, unaffected by P's limit state
```

---

## F-09 — Audit log

```
IF   a state-changing /client call completes, successfully or not
WHEN the response is returned
THEN exactly one audit row exists with participant_id, project_id, room_id, operation, outcome, request_id
```

```
IF   the audit write itself fails
WHEN the underlying operation has already succeeded
THEN the operation's success response is still returned to the caller
AND  an alert is raised for the audit-write failure
```

---

## F-10 — Recorder broker

```
IF   the recorder returns any of {202, 401, 403, 404, 409, 422} for a brokered call
WHEN the gateway translates the response
THEN each distinct recorder status maps to exactly one, distinct envelope error code
```

```
IF   the recorder does not respond within the configured per-broker timeout
WHEN the circuit breaker for the recorder is in the open state
THEN the gateway returns 503 DOWNSTREAM_UNAVAILABLE for that call
AND  concurrent calls to other brokers (chat, polls) in the same room are unaffected
```

---

## Cross-cutting invariant (applies to every rule above)

```
IF   a request is authenticated with a session token scoped to room R
WHEN any /client/* endpoint reads or writes data
THEN every row read or written belongs to room R
AND  no response ever includes data belonging to a different room
```

This is the formal restatement of the tenant/session-scope isolation requirement in `06-test-plan.md`, and its violation is the one condition in `08-rollback-plan.md` that triggers immediate rollback regardless of measured error rates.
