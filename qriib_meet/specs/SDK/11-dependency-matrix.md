# Dependency Matrix — Ariif Add-ons Marketplace

Who depends on what, in both directions, per the methodology's requirement that this be explicit before build starts — not discovered after launch from a broken caller.

## This module's dependencies (what must exist before we can build)

| Dependency | Status | If unavailable? |
|---|---|---|
| `D-01` Existing `LineItem` / `Invoice` pipeline | ✅ Available | `F-06` blocked entirely — no workaround, billing has no other path |
| `D-02` `Workspace.getCurrentBillingCycle()` | ✅ Available | `F-03` proration and effective-date math cannot be computed |
| `D-03` Workspace identity / auth (admin role check) | ✅ Available | `F-02`/`F-03` cannot verify the caller is an admin |
| `D-04` Idempotency-key infrastructure (shared middleware) | ✅ Available | Each endpoint would need to hand-roll idempotency — reuse, don't rebuild |
| `D-05` Cache layer for `Entitlements.isEnabled` (60s TTL) | 🔨 Not yet provisioned for this key space | `F-04` degrades to always-hit-database, correct but slower — acceptable temporary fallback |
| `D-06` Event bus for `addon.enabled` / `addon.disabled` | ✅ Available (existing platform event bus) | Notification/analytics consumers miss the event; entitlement itself still functions correctly since it doesn't depend on the event being consumed |

## Consumers of this module (what depends on us, and what breaks if we change)

| Consumer | Depends on | If we change it without versioning |
|---|---|---|
| Any feature-gating module (e.g., analytics dashboard, priority-support routing) | `Entitlements.isEnabled(workspaceId, addonKey)` signature | A signature change breaks every gated feature simultaneously — this is why the contract is versioned, never edited in place (`04-contracts.md`) |
| Billing reconciliation reports | `line_items.addon_id` column and `addon.*` events | Removing or renaming either silently breaks finance's monthly reconciliation |
| Admin dashboard frontend | REST endpoints in `04-contracts.md` §1 | A response-shape change requires a coordinated frontend release — flagged in `07-impact-analysis.md` |

## Cross-module impact if this module is disabled or rolled back

Per `08-rollback-plan.md`: if this module is fully rolled back, every consumer above must fail closed (treat as not-entitled) rather than fail open (treat as entitled) — this is enforced at the contract level in `04-contracts.md`, not left to each consumer's discretion.

## Critical path

`D-01`, `D-02`, and `D-03` are the hard blockers — none has a workaround. `D-05` (cache provisioning) can slip without blocking the first release, at the cost of extra database load until it lands. This mirrors the methodology's instruction to name which dependencies are truly blocking versus which merely degrade gracefully.
