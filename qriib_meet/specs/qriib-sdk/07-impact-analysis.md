# Impact Analysis — Qriib SDK Gateway

Per the methodology, this is the most important section for a brownfield module: what breaks in the existing product, not what's new. Directly answers the three mandatory integration questions from the source blueprint §12.

## 1. Which existing contract changes?

**None is broken.**

| Existing surface | Change |
|---|---|
| `/api/v4/*` (Rooms, Recordings, Analytics, Branding, Webhooks, Projects, LTI) | **None.** Same paths, methods, shapes, auth for every route — purely additive module |
| Meeting JWT (`final_link?token=` payload) | Gains a signature and the `qriib_session` claim — additive, because the web client currently decodes without verifying (`urlTokenDecode.ts:195-217`) |
| Engine `/auth/room/*` | Untouched — no new engine routes in this module |
| Recorder `/api/v1/recorder/*` | Gains a new auth path alongside the existing one — **the existing participant-JWT path (used by the web client) must keep working** |
| Chat service | Socket path untouched; only HTTP (history/upload) is brokered |
| Control panel | Unchanged — the gateway only reads `project.room_features`, `default_lock_settings`, branding that the panel already writes |

## 2. What happens to the host product if this module fails?

| Failure mode | Effect on host |
|---|---|
| The entire `/client` namespace is down | Control operations under `/client` fail. Existing `/api/v4/*`, meetings, LTI, billing, and analytics are unaffected — nothing calls the new namespace yet |
| `F-02` (signed JWT) ships malformed | **The one feature with product-wide blast radius.** A malformed meeting JWT means nobody joins any meeting, on any platform — this is why it ships behind `JWT_SIGNING_ENABLED`, default off, with per-project canary |
| A single broker (e.g. recorder) is unreachable | Only that capability degrades — `503 DOWNSTREAM_UNAVAILABLE` for that call only, per the uniform error envelope. A slow recorder must not hang a chat-history request |

## 3. What is the maximum load added?

One extra hop per control call, at human frequency; one outbound call per brokered operation. **No measured figure exists** — logged as `Q-08`. Interim rule: assume human frequency, forbid polling in the contract (`Qriib-SDK-Contract-V1.0.md` §8).

## Pre-existing defects found while inventorying (not caused by, not fixed by this module)

These were surfaced during reconnaissance and must not be folded into this module's scope — tracked as separate incidents:

| # | Defect | Location |
|---|---|---|
| 1 | `download_recording` auth decorator commented out — any recording downloadable by guessing an ID | `app/api/v4/routes/recording_routes.py:39` |
| 2 | `NEXT_PUBLIC_CHAT_HMAC_SECRET` ships in browser JavaScript — permits minting a chat token for any room/user/display name | `qriib-tool-frontend/src/services/chatAuthService.ts:7` |
| 3 | `Usage.recording_size` never populated — recording storage is not billed | `app/api/v4/utils/queries/querys.py:552-578` |
| 4 | `record_ready` webhook returns 400 on every completed recording | `app/api/v4/routes/webhook_route.py:23-25` |
| 5 | `end_recording` in `events_to_save` with no handler branch | `app/api/v4/services/webhook_service.py:147-151` |
| 6 | `update_server_credentials` reachable from an unauthenticated v3 route | `app/api/v3` project routes |
| 7 | No replay protection on inbound HMAC or outbound webhook signatures — no timestamp, no nonce | devkit HMAC layer |
| 8 | v3 and v4 are copy-paste forks — every fix must be applied twice, or v3 sunset | `app/api/v3`, `app/api/v4` |

**Items 1 and 2 are unauthenticated-access defects and should be treated as security incidents**, independent of this module's timeline.

## Data migration impact

None on existing tables — see `05-data-schema-and-migrations.md`. All new tables are greenfield additions with no backfill.

## Who must be told before this ships

| Stakeholder | Why |
|---|---|
| Web client team | Must confirm their JWT decoding tolerates a signature (`Q-13`) before `F-02` goes live |
| LTI team | Must confirm whether the LTI front end decodes the meeting JWT (`Q-14`) — a third consumer changes the blast-radius analysis for `F-02` |
| Recorder team (separate repo) | `D-04` (on-behalf-of auth) blocks `F-10` and is not gateway engineering work |
| Compliance | Audit row retention (`Q-09`) needs a decision before `F-09` ships |
