# Feature Index — Qriib SDK Gateway

Format per the methodology: `F-NN` · name · behavior · succeeds if (one machine-testable condition) · error state · priority. Numbers marked ⚠ are proposed, not binding until confirmed (see `README.md` open questions).

| ID | Feature | Succeeds if | Priority |
|---|---|---|---|
| `F-01` | Client namespace and session verifier | A request to `/api/v4/client/*` with a valid session token is served; with an HMAC signature and no session token it returns 401 | First |
| `F-02` | Signed meeting JWT with `qriib_session` | The token verifies with the devkit key; one altered payload byte fails verification; a keyless base64 decode still yields all four inner tokens unchanged | First |
| `F-03` | Single-use code issuance and exchange | A code redeems exactly once; a second redemption of the same code returns 401 | First |
| `F-04` | Capability resolver | For a fixed input of role, lock settings, and room features, the resolver returns the identical result in 100 consecutive calls, and each `false` carries a non-null `reason` | First |
| `F-05` | Service directory | The session response contains a reachable address for every service the participant is entitled to use, and none for those they are not | First |
| `F-06` | Uniform error envelope | Every error response from every endpoint validates against `{ error: { code, message, status } }` | First |
| `F-07` | Session refresh | A refresh call returns new service tokens, and the returned `participant_id` equals the one in the original session | First |
| `F-08` | Per-participant rate limiting | A participant exceeding the limit receives 429; a different participant in the same room is unaffected | First |
| `F-09` | Audit log | Every state-changing `/client` call writes one audit row containing participant, project, operation, and outcome | First |
| `F-10` | Recorder broker | Every recorder status (202, 401, 403, 404, 409, 422) maps to exactly one envelope code, asserted per status | First |
| `F-11` | Polls broker | A poll created through the gateway is readable through the gateway by another participant in the same room | Next |
| `F-12` | Chat history broker | History returned through the gateway matches what the socket delivers for the same room, message for message | Next |
| `F-13` | Participants broker | The participant list returned matches the live LiveKit roster, excluding bot identities | Next |

## Feature detail (constraints not obvious from the table)

**`F-01`** — Blocks everything else. Session claims resolve room and project; no request body field may override them. Error: `401 SESSION_INVALID`.

**`F-02`** — `role` must **not** be in the claim (it changes mid-meeting via `alterRole`). `exp` is recorded, **not enforced**, in V1.0. Gated by `JWT_SIGNING_ENABLED`, default off, evaluable per project — this is the one feature with product-wide blast radius (see `08-rollback-plan.md`).

**`F-03`** — `final_link` carries `?code=` instead of `?token=`; both are accepted during a declared compatibility window. Error states `CODE_SPENT` and `CODE_EXPIRED` must be distinguishable.

**`F-04`** — This is a rendering hint, not an authorization decision. Enforcement for role-dependent operations stays downstream, where live metadata is visible. Unknown capability keys return `{ allowed: false, reason: "unknown_capability" }`, never an exception.

**`F-05`** — An unconfigured downstream is omitted with a warning logged, never returned as an empty string. `chat.expires_in` must actually reach the client (currently discarded at `sdk/vconnct.py:113-117` — see `07-impact-analysis.md`).

**`F-06`** — The broker layer translates downstream errors while **preserving the downstream reason**, explicitly avoiding the engine's existing mistake of one generic message for every failure.

**`F-07`** — This is what makes chat survive backgrounding without breaking message attribution.

**`F-08`** — Limit value is `Q-05` (unset). No number is invented; the limit is enforced structurally with no default assumed until answered.

**`F-09`** — Audit write failure never fails the underlying operation, but raises an alert.

**`F-10`** — Sends `X-Service-Key` and `X-On-Behalf-Of` from the verified session claim. Blocked by recorder service auth not yet existing (`D-04` in `11-dependency-matrix.md`). Unreachable → 503 `DOWNSTREAM_UNAVAILABLE`, never a bare 500.

**`F-11`** — Cheapest downstream win once `D-09` (polls surface) is verified.

**`F-12`** — Blocked by the chat protocol contract not existing anywhere in an attached repo (`D-07`).

**`F-13`** — Blocked by the engine's participant management being WebSocket-only today; no HTTP routes exist (`D-08`) — the most expensive dependency in the module.
