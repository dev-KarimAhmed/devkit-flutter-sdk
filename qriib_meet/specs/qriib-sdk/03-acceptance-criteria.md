# Acceptance Criteria — Qriib SDK Gateway

Each feature's criterion is written as a single machine-testable statement, derived from `10-feature-index.md`. A criterion that reads well but names no concrete input/output is treated as a gap, not filled in silently — per the methodology's Gap Audit rule.

| ID | Acceptance Criterion |
|---|---|
| `F-01` | `GIVEN` a valid session token, `WHEN` a request hits `/api/v4/client/*`, `THEN` it is served; `GIVEN` a valid HMAC signature but no session token, `WHEN` the same route is hit, `THEN` it returns `401 SESSION_INVALID`. |
| `F-02` | `GIVEN` a signed meeting JWT, `WHEN` verified with the devkit key, `THEN` verification succeeds; `WHEN` one payload byte is altered, `THEN` verification fails; `WHEN` decoded without a key, `THEN` `tool_token`, `livkit_token`, `chat_token`, `poll_token`, `branding`, `logout_url` are all present and unchanged. |
| `F-03` | `GIVEN` an unredeemed code, `WHEN` exchanged once, `THEN` it returns a valid session; `WHEN` the same code is exchanged again, `THEN` it returns `401 CODE_SPENT`, distinguishable from `401 CODE_EXPIRED`. |
| `F-04` | `GIVEN` a fixed role, lock settings, and room-features input, `WHEN` the resolver is called 100 times, `THEN` all 100 results are identical, and every entry with `allowed: false` has a non-null `reason`. |
| `F-05` | `GIVEN` a participant entitled to LiveKit, chat, and recorder but not polls, `WHEN` the session response is returned, `THEN` it contains reachable addresses for the first three and no polls entry. |
| `F-06` | `GIVEN` any failure from any `/client` endpoint, `WHEN` the error response is inspected, `THEN` it validates against `{ error: { code, message, status } }` with no exceptions. |
| `F-07` | `GIVEN` an active session, `WHEN` `POST /client/session/refresh` is called, `THEN` new service tokens are returned and `participant_id` equals the original session's `participant_id`. |
| `F-08` | `GIVEN` a participant who has exceeded their rate limit, `WHEN` they make another request, `THEN` they receive `429` with `Retry-After`; `GIVEN` a different participant in the same room, `WHEN` they make a request, `THEN` they are unaffected. |
| `F-09` | `GIVEN` any state-changing `/client` call, `WHEN` it completes, `THEN` exactly one audit row exists containing participant, project, operation, and outcome. |
| `F-10` | `GIVEN` each of the recorder's documented status codes (202, 401, 403, 404, 409, 422), `WHEN` brokered through the gateway, `THEN` each maps to exactly one, distinct envelope code. |
| `F-11` | `GIVEN` a poll created by participant A through the gateway, `WHEN` participant B in the same room reads it through the gateway, `THEN` the poll is visible and identical. |
| `F-12` | `GIVEN` chat history for a room, `WHEN` fetched through the gateway and compared to what the socket delivered for the same room, `THEN` every message matches, in order. |
| `F-13` | `GIVEN` the live LiveKit roster for a room, `WHEN` the participants broker is queried, `THEN` the returned list matches it exactly, excluding bot identities. |

## Cross-cutting acceptance criteria (apply to every feature)

| Criterion | Verifies |
|---|---|
| No response ever contains `apiKey`, `secretKey`, or the devkit signing key | Security requirement in the source blueprint §16 — verified by an automated redaction test |
| No response for one room/project ever contains data belonging to another | Tenant isolation, implicit in every brokered call |
| A downstream being unreachable degrades only the capability it serves — never the whole gateway | Per Rules & Edge Cases: "a slow recorder must not hang a chat-history request" |

## Non-testable-as-written criteria resolved before this document

`F-08`'s numeric limit and `F-10`'s per-broker timeout are not given concrete numbers here — inventing one would violate the methodology's "no invented number" rule. They are logged as `Q-05` and `Q-06` in `README.md`, with the interim rule "no polling, human-frequency assumed" standing in as the fallback until answered.
