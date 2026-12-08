# Data Schema & Migrations — Qriib SDK Gateway

Per the methodology: this module **extends** devkit's existing data model — no parallel schema, and it adds **no new PII store**. Derived from the source blueprint §14 Data.

## New tables

### `sdk_gateway_codes` (single-use exchange codes — `F-03`)

| Column | Type | Notes |
|---|---|---|
| `id` | uuid, PK | |
| `code` | text, unique, not null | Opaque, single-use |
| `room_id` | uuid, FK → `rooms.id`, not null | |
| `participant_id` | uuid, FK, not null | |
| `redeemed_at` | timestamptz, nullable | Null = unredeemed |
| `expires_at` | timestamptz, not null | ⚠ TTL value pending `Q-03` |
| `created_at` | timestamptz, not null | |

**Constraint:** redemption is an atomic compare-and-set on `redeemed_at IS NULL` — this is the mechanism that guarantees exactly-once redemption for `F-03`.

### `sdk_gateway_audit` (audit log — `F-09`)

| Column | Type | Notes |
|---|---|---|
| `id` | uuid, PK | |
| `participant_id` | uuid, not null | |
| `project_id` | uuid, not null | |
| `room_id` | uuid, not null | |
| `operation` | text, not null | e.g. `recording.start` |
| `outcome` | text, not null | `success` / `failure` + error code if applicable |
| `request_id` | uuid, not null | Correlates to logs/tracing |
| `created_at` | timestamptz, not null | |

**Rule:** append-only. An audit write failure raises an alert but never fails the underlying operation (per `10-feature-index.md` F-09).
**Retention:** ⚠ undecided — logged as `Q-09` in the source blueprint; must not default silently.

### `sdk_gateway_rate_limits` (cache-backed, not a durable table)

Rate-limit counters live in the existing cache layer, keyed by `(participant_id, session_id)`, scoped to session lifetime. No new database table — this is stated explicitly so no agent invents one.

### `sdk_gateway_idempotency_locks`

| Column | Type | Notes |
|---|---|---|
| `key` | text, PK | Client-supplied idempotency key |
| `operation` | text, not null | |
| `locked_at` | timestamptz, not null | |
| `expires_at` | timestamptz, not null | Duration of one operation |

Prevents a retried brokered call (e.g. `recording/start` retried after a timeout) from double-triggering the downstream.

## Altered tables

**None.** Per the source blueprint §12: `/api/v4/*` and its backing tables (`Rooms`, `Recordings`, `Projects`, etc.) are read-only from this module's perspective. No column is added, renamed, or made non-nullable on any existing table.

## What is explicitly NOT stored (per source blueprint §14 rules)

| Data | Why not stored |
|---|---|
| Session token itself | Not stored — issued and verified by signature only, valid until `exp` |
| Capabilities | Computed per request, never cached server-side — roles and locks change mid-meeting |
| `apiKey` / `secretKey` | Never present in any client response or gateway-owned table |
| Chat messages | Read from the existing chat service, never duplicated into gateway storage |

## Migration plan

| Step | Migration | Reversible? |
|---|---|---|
| 1 | Create `sdk_gateway_codes`, `sdk_gateway_audit`, `sdk_gateway_idempotency_locks` | Yes — drop tables, no existing data affected |
| 2 | No changes to any existing table | N/A |
| 3 | Backfill | None required — greenfield tables, no historical data |

## Sovereignty

Audit rows stay in devkit's own database. No new third-party service is introduced and no data crosses an existing boundary (source blueprint §15).
