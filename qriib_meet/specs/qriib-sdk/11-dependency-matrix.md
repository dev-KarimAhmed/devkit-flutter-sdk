# Dependency Matrix — Qriib SDK Gateway

Directly from source blueprint §13, restructured as a matrix per the methodology's requirement that blocking vs. degrading dependencies be distinguished explicitly before build starts.

## This module's dependencies

| Dependency | Status | Blocks | If unavailable? |
|---|---|---|---|
| `D-01` devkit JWT signing key + `kid` | ❌ Not created | `F-02` | Cannot sign the meeting JWT at all — hard blocker |
| `D-02` Code storage with single-use semantics | ❌ Not built | `F-03` | Requires a table or cache with atomic redeem — see `05-data-schema-and-migrations.md` |
| `D-03` `RECORDER_URL` + `SERVICE_API_KEY` in devkit | ❌ Not configured (zero existing coupling — grep for `recorder` returns only `RECORDER_BOT` filters) | `F-10` | Cannot connect to the recorder at all |
| `D-04` Recorder service auth with on-behalf-of | ❌ Not built, different repo | `F-10` | **No workaround** — requires an identity live in the LiveKit room, which the recorder repo doesn't yet support |
| `D-05` `validate_room_for_project`, `check_credit_limit_for_room`, `ProjectLimits` | ✅ Available | All brokered billed operations | Without it, policy degrades to unsafe — **blocking**, not optional |
| `D-06` Room metadata as capability source (`Rooms.room_features`) | ✅ Available | `F-04` | No input to the resolver |
| `D-07` Chat protocol contract ("Chat App Integration Guide") | ❌ Not in any attached repo — only cited at `qriib-tool-frontend/src/types/chat.ts:3` | `F-12` | **Must not be estimated until obtained** |
| `D-08` Engine HTTP routes for participants | ❌ Not built — mute/remove/promote exist but are **WebSocket-only** | `F-13` | Most expensive dependency in the module |
| `D-09` Polls service surface | ⚠ Unverified | `F-11` | Verify first — it is otherwise the cheapest win |
| `D-10` Audit storage | ❌ Not built | `F-09` | See `05-data-schema-and-migrations.md` |
| `D-11` Web client tolerates a signed JWT | ⚠ Unverified — grep needed for `jwt.verify`, `jwtDecode`, `jose`, `jsonwebtoken` in the frontend | `F-02` | If a library rejects the `alg` change, `F-02` becomes breaking instead of additive |

## Consumers of this module

| Consumer | Depends on | If changed without versioning |
|---|---|---|
| Web client | Meeting JWT payload shape (`urlTokenDecode.ts:195-217`, decodes without verifying) | A payload key rename breaks every existing consumer — additive-only changes permitted |
| Flutter SDK / UI Kit | The published `Qriib-SDK-Contract-V1.0.md` surface, once it migrates off direct project credentials | Any breaking change here forces a new SDK release across every consuming app |
| LTI front end | Possibly decodes the meeting JWT — **unverified**, `Q-13`/`Q-14` in source blueprint | Assume yes until confirmed; treat as a consumer by default |

## Critical path

`D-01`, `D-02`, and `D-05` are hard blockers for the First-release feature set (`F-01`–`F-10`) with no workaround. `D-04`, `D-07`, `D-08` block the Next-release brokers (`F-10` partially, `F-12`, `F-13`) and should be worked in parallel by the owning teams so the gateway layer isn't left waiting once it's ready — mirroring the source blueprint's own instruction that these are separate-repo dependencies, not gateway engineering work.
