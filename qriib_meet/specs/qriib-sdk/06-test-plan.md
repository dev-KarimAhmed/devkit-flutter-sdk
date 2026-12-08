# Test Plan — Qriib SDK Gateway

Written from `03-acceptance-criteria.md` and `12-if-when-then-spec.md` **before** implementation, per the methodology's test-first rule: these are what the code must pass, not a description of what it happens to do.

## Unit tests (per feature)

| Feature | Test | Asserts |
|---|---|---|
| `F-01` | `session_token_required_test` | Valid HMAC + no session token → `401 SESSION_INVALID` on any `/client/*` route |
| `F-02` | `jwt_tamper_detection_test` | Altering one payload byte fails verification |
| `F-02` | `jwt_keyless_decode_preserves_inner_tokens_test` | Base64 decode without the key still yields `tool_token`, `livkit_token`, `chat_token`, `poll_token`, `branding`, `logout_url` unchanged |
| `F-02` | `jwt_excludes_role_claim_test` | `role` never appears in `qriib_session` |
| `F-03` | `code_single_use_test` | Second redemption of the same code returns `401 CODE_SPENT` |
| `F-03` | `code_expiry_distinguishable_test` | An expired, unredeemed code returns `401 CODE_EXPIRED`, distinct from `CODE_SPENT` |
| `F-04` | `capability_resolver_deterministic_test` | 100 consecutive calls with fixed input return identical output |
| `F-04` | `capability_unknown_key_test` | An unrecognized capability key returns `{ allowed: false, reason: "unknown_capability" }`, never throws |
| `F-05` | `service_directory_omits_unentitled_test` | A service the participant isn't entitled to is absent from the response, never an empty string |
| `F-06` | `error_envelope_schema_test` | Every error response from every `/client` route validates against the envelope schema |
| `F-07` | `refresh_preserves_participant_id_test` | `participant_id` is identical before and after refresh |
| `F-08` | `rate_limit_isolated_per_participant_test` | Participant A over limit gets 429; participant B in the same room is unaffected |
| `F-09` | `audit_row_written_per_state_change_test` | Exactly one row per state-changing call, and a write failure does not fail the operation |
| `F-10` | `recorder_status_mapping_test` | Each of 202/401/403/404/409/422 maps to exactly one, distinct envelope code |

## Integration tests (cross-service, real dependencies)

| Test | Verifies |
|---|---|
| `capability_resolver_shared_vector_test` | The published capability specification (`04-contracts.md` §3) and at least one real SDK's local re-resolution produce identical results across the shared test-vector set — the concrete mechanism resolving source blueprint risk `R-04` |
| `broker_isolation_test` | A simulated recorder outage returns `503 DOWNSTREAM_UNAVAILABLE` for recording calls only; a concurrent chat-history request in the same room succeeds normally |
| `jwt_signing_kill_switch_test` | Toggling `JWT_SIGNING_ENABLED` off takes effect on the **next mint** without a redeploy |
| `existing_v4_routes_unaffected_test` | Every existing `/api/v4/*` route's request/response shape and auth behavior is unchanged after this module is deployed — regression guard for `07-impact-analysis.md` §1 |

## Security tests

| Test | Verifies |
|---|---|
| `redaction_test` | No log, error response, or crash report ever contains `apiKey`, `secretKey`, or the devkit signing key |
| `session_scope_test` | A session token for room A never grants access to room B's data through any brokered endpoint |
| `hmac_only_rejected_test` | A request with a valid HMAC signature but no session token is rejected on every `/client/*` route |

## Manual / exploratory checks (not automatable)

| Check | Why not automated |
|---|---|
| Web client's actual JWT library behavior against a signed token (`Q-13`) | Requires reading/running the frontend's specific JWT library configuration, not a gateway-side test |
| LTI front end's handling of the meeting JWT (`Q-14`) | Same — depends on a separate codebase's actual behavior |

## Evidence grading

Per the methodology's distinction between "tested" and "live," each First-release feature (`F-01`–`F-10`) requires both:

| Feature set | Unit/Integration tested | Verified live with real join traffic |
|---|---|---|
| `F-01`, `F-03`–`F-09` | Required before merge | Required before `JWT_SIGNING_ENABLED` flips on for any project |
| `F-02` | Required before merge | Required via per-project canary, monitored on the join funnel specifically (see `08-rollback-plan.md`) |
| `F-10` | Required before merge | Required once `D-04` (recorder auth) lands — cannot verify live before then |
| `F-11`–`F-13` (Next release) | Required before merge | Required before each ships, once its blocking dependency (`D-09`, `D-07`, `D-08`) is resolved |
