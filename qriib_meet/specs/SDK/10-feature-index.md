# Feature Index — Ariif Add-ons Marketplace

Mandatory format per feature: `F-NN` · name · behavior · succeeds if (one machine-testable condition) · error state · priority.

| ID | Feature | Succeeds if | Priority |
|---|---|---|---|
| `F-01` | Add-on catalog listing | `GET /addons/catalog` returns every non-deprecated add-on with a non-null price | First |
| `F-02` | Add-on enablement | Enabling an add-on creates exactly one active `WorkspaceAddon` row; a second enable call on an already-enabled add-on is idempotent (no duplicate row, no duplicate charge) | First |
| `F-03` | Add-on disablement (next-cycle effective) | Disabling sets `status=pending_disable` and `effective_at` = next cycle boundary; the entitlement remains `isEnabled() == true` until that timestamp | First |
| `F-04` | Entitlement resolution contract | `Entitlements.isEnabled(workspaceId, addonKey)` returns the correct boolean in 100 consecutive calls for a fixed entitlement state, and reflects a change within the cache TTL | First |
| `F-05` | Usage metering per add-on | A usage event recorded while entitled is persisted with workspace, add-on, quantity, and timestamp; one recorded while not entitled is rejected with `ADDON_NOT_ENTITLED` | First |
| `F-06` | Billing line-item generation | Every enabled add-on active during a billing cycle produces exactly one prorated line item on that cycle's invoice | Next |
| `F-07` | Admin add-on dashboard | The dashboard's enabled-add-ons list matches the set of `WorkspaceAddon` rows with `status IN (enabled, pending_disable)` for that workspace, at all times | Next |

## Feature detail

### `F-01` · Add-on catalog listing
**Behavior:** Returns all add-ons with `status = active`, including price, description, and `addon_key`.
**Succeeds if:** response excludes any add-on with `status = deprecated`; every returned add-on has a non-null `monthly_price_cents`.
**Error state:** an empty catalog returns `200` with an empty array, never a `404`.
**Priority:** First.

### `F-02` · Add-on enablement
**Behavior:** `POST /workspaces/{id}/addons/{key}/enable` creates a `WorkspaceAddon` with `status = enabled`, `enabled_at = now()`, and computes a prorated charge for the remainder of the current cycle.
**Succeeds if:** a repeat call while already enabled returns the existing entitlement unchanged (idempotent) — see `12-if-when-then-spec.md` §F-02.
**Error state:** enabling an add-on with `status = deprecated` returns `409 ADDON_DEPRECATED`.
**Priority:** First. Blocks `F-04`, `F-05`, `F-06`.

### `F-03` · Add-on disablement
**Behavior:** `POST /workspaces/{id}/addons/{key}/disable` sets `status = pending_disable` and computes `effective_at` as the start of the next billing cycle. If already `pending_disable`, the call is idempotent.
**Succeeds if:** `Entitlements.isEnabled()` still returns `true` for this workspace/add-on until `effective_at` passes, per Gap Audit finding #1.
**Error state:** disabling an add-on that is not currently enabled returns `409 ADDON_NOT_ENABLED`.
**Priority:** First.

### `F-04` · Entitlement resolution contract
**Behavior:** `Entitlements.isEnabled(workspaceId, addonKey)` — the sole way any other module checks entitlement. Backed by a 60-second cache, explicitly invalidated on every enable/disable/re-enable.
**Succeeds if:** deterministic for a fixed state across 100 consecutive calls; reflects a state change within the cache TTL at the latest.
**Error state:** on entitlement-service unavailability, the client library **fails closed** (`false`), never fails open. See `04-contracts.md`.
**Priority:** First. This is the highest-priority item — every other module's gating depends on it.

### `F-05` · Usage metering per add-on
**Behavior:** `POST /workspaces/{id}/addons/{key}/usage` records one `AddonUsageEvent`. Rejects if the workspace is not currently entitled at `occurred_at`.
**Succeeds if:** an event recorded while entitled persists with correct `workspace_id`, `addon_id`, `quantity`, `occurred_at`; one recorded after the effective disablement date is rejected, not silently dropped (Gap Audit finding #4).
**Error state:** `409 ADDON_NOT_ENTITLED`, distinguishable from a generic validation error.
**Priority:** First.

### `F-06` · Billing line-item generation
**Behavior:** At cycle close, for every `WorkspaceAddon` active at any point during the cycle, one `LineItem` is created on that cycle's `Invoice`, prorated to the entitlement's active interval within the cycle.
**Succeeds if:** the sum of an add-on's line items across its lifetime equals its price × the number of full or partial cycles it was actually entitled.
**Error state:** if line-item generation fails for one add-on, it does not block invoice generation for the rest of the workspace's charges — logged and retried, not silently omitted.
**Priority:** Next. Depends on `F-02`, `F-03`.

### `F-07` · Admin add-on dashboard
**Behavior:** Lists enabled and pending-disable add-ons per workspace with cost breakdown and an enablement/disablement history.
**Succeeds if:** displayed count and states match the underlying `WorkspaceAddon` rows at all times — no client-side caching of state beyond the entitlement TTL.
**Error state:** if history fails to load, the current-state list still renders — a broken history tab must not block the primary enable/disable actions.
**Priority:** Next.
