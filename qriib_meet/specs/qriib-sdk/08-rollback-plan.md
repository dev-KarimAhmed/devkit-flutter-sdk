# Rollback Plan — Qriib SDK Gateway

Written before launch, directly from the source blueprint §17. A rollback plan produced after an incident is a postmortem, not a plan.

## What we monitor

| Signal | Why |
|---|---|
| **Meeting join success rate** (the `F-02` canary) | `R-01`'s failure mode is client-side — server health stays green while joins silently fail. This is monitored specifically **instead of** the error rate |
| `/client` 5xx rate | General control-plane health |
| Per-broker circuit-breaker trips | Signals a specific downstream (recorder/chat/polls/engine) degrading |
| Code redemption failure rate | Signals `F-03` exchange issues at scale |
| Capability-mismatch reports | Signals `R-04` — drift between the server resolver and SDK re-resolution |

## Rollback thresholds

| Condition | Action |
|---|---|
| Join success rate drops ≥2% | Roll back `F-02` immediately |
| Any `/client` 5xx rate above 1% | Roll back the offending broker or the whole namespace |
| **Any** confirmed capability granting an action the server then refuses | Immediate investigation and fix — this is the exact failure `F-04`'s "rendering hint, not authorization" design exists to make survivable, but a confirmed case still triggers rollback of the resolver change that caused it |

## How we roll back

| Component | Method | Redeploy needed? |
|---|---|---|
| `F-02` (signed JWT) | Set `JWT_SIGNING_ENABLED=false` | **No redeploy** — effective on next mint |
| Everything else (`F-01`, `F-03`–`F-13`) | Redeploy the previous revision | Yes — but the `/client` namespace simply disappears and nothing else called it, since it's purely additive |

## What happens to created data

| Data | Outcome on rollback |
|---|---|
| Rooms, recordings, chat, analytics, billing | Untouched — this module is additive and consumes existing services, it never owns their data |
| Unredeemed codes | Expire naturally, no cleanup obligation |
| Audit rows | Retained — never deleted as part of a rollback |

## Risk-specific treatments (from source blueprint §17)

| Risk | Likelihood | Impact | Treatment |
|---|---|---|---|
| `R-01` Malformed meeting JWT after `F-02` | Low | **Severe** — nobody joins any meeting, on any platform | Kill switch, default off, per-project canary. Monitor the join funnel, not the error rate |
| `R-02` A downstream change breaks the contract | Medium | Medium | The broker layer absorbs it in one place — this is the module's main purpose |
| `R-03` The gateway becomes a single point of failure for control | **High by design** | Medium | Per-broker timeouts and circuit breakers; keep direct paths alive during migration |
| `R-04` Capability drift between server resolver and SDK re-resolution | Medium | **High** — the UI shows the wrong permission | Publish the resolver as a specification with a shared test-vector set every SDK must pass (see `04-contracts.md` §3, `06-test-plan.md`) |
| `R-05` `is_allow_cloud` enforced for the first time breaks existing customers | Medium | Medium | Survey affected projects before enabling — blocking, `Q-07` |
| `R-06` Error envelope flattens downstream reasons | Medium | Medium — debugging harder than before | Broker tests assert the downstream reason survives translation |
| `R-07` An SDK polls instead of consuming events | Medium | Medium — load estimate invalidated | Per-participant rate limit; stated explicitly in `Qriib-SDK-Contract-V1.0.md` §8 |

## Explicit non-goal

This plan does not attempt to make a **published SDK contract** retroactively withdrawable — per the source blueprint's core premise, once SDKs pin to `/api/v4/client/*`, the contract can only be versioned forward, never pulled back. Rollback here means reverting the gateway's *implementation*, not un-publishing the contract itself.
