# Impact Analysis — Ariif Add-ons Marketplace

Per the methodology, this is the most important section in any Brownfield module: **what breaks in the existing product**, not what's new. Answered against the three mandatory integration questions from `02-product-blueprint.md` §12, expanded here in full.

## 1. Which existing contract changes?

**None is altered.** This module is purely additive:

| Existing surface | Change |
|---|---|
| `line_items` table | One new **nullable** column (`addon_id`) — existing rows, existing queries that don't reference it, are untouched |
| `Invoice` generation logic | Gains a new line-item *source*; existing sources (subscription fee, usage overage) run exactly as before |
| Workspace identity / auth | Read-only consumer — no change |
| Any existing feature-gating code | Unaffected until a module opts in to calling `Entitlements.isEnabled()` — nothing is forced to migrate |

## 2. What happens to the host product if this module fails?

| Failure mode | Effect on host |
|---|---|
| Entitlement service is down | Every `isEnabled()` call fails closed (`false`). Gated features become temporarily unavailable rather than free — a revenue-safe failure direction, not a correctness-safe one for the *user experience*, which is the accepted tradeoff (see `08-rollback-plan.md`) |
| Enable/disable endpoints are down | Admins cannot change their add-on selection; existing entitlements and billing continue unaffected — this is a control-plane outage, not a data-plane one |
| Usage metering endpoint is down | Usage events are lost for that window (no local buffering in V1.2) — logged as an accepted gap, not silently glossed over. Consuming modules should locally queue and retry, but this module does not mandate it in V1.2 |
| Billing line-item generation fails for one add-on | Does not block invoice generation for the workspace's other charges (`F-06` error state) — a single broken add-on cannot hold an entire invoice hostage |

**The one feature with host-wide blast radius:** none. Unlike the Qriib SDK Gateway example's meeting-JWT signing, no single feature here can break the *entire* host product — the worst case is scoped to add-on functionality and its billing, by design (§6 boundaries: "does not change the control panel," analogously here "does not touch subscription billing logic").

## 3. What is the maximum load added?

| Path | Expected frequency | Measured? |
|---|---|---|
| Catalog listing (`F-01`) | Human-triggered, on settings-page load | Not measured — logged as `Q-03` |
| Enable/disable (`F-02`/`F-03`) | Human-triggered, rare (a handful per workspace per month) | Not a concern at any plausible scale |
| `Entitlements.isEnabled()` (`F-04`) | Called by every consuming module on their own feature-check path — potentially per-request if a consumer doesn't cache | **This is the load risk.** Mitigated by the 60s cache in the contract itself, but a misbehaving consumer bypassing the client library could still hammer the database. Not fully closed — flagged for the responsible engineer before more than one consumer integrates |
| Usage metering (`F-05`) | Depends entirely on the add-on's own usage pattern — could range from rare to per-request | No single number applies across all add-ons; each integrating add-on must state its own expected rate before going live |

## Data migration impact

None. Per `05-data-schema-and-migrations.md`, this is a greenfield schema addition with no backfill — no existing data is transformed, reinterpreted, or at risk during migration.

## Who must be told before this ships

| Stakeholder | Why |
|---|---|
| Finance / billing team | New line-item source appears on invoices — reconciliation reports must recognize `addon_id` |
| Any team planning to gate a feature behind an add-on | Must integrate against `Entitlements.isEnabled()` rather than inventing a local flag (this is the drift the module exists to prevent) |
| Support team | New self-service action means new failure modes to recognize (`ADDON_NOT_ENTITLED`, `ADDON_DEPRECATED`) in ticket triage |
