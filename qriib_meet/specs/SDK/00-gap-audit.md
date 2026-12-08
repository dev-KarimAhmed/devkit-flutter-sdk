# Gap Audit — Ariif Add-ons Marketplace v1.2

**Purpose:** Per the methodology, no agent begins generation on a Blueprint whose gaps have not been surfaced and closed. This document is produced by reading the completed Blueprint (`02-product-blueprint.md`) back — asking four fixed questions — **without writing any code.**

## The four required questions

1. Which feature's acceptance criterion is not machine-testable?
2. Which plausible edge case is left undecided?
3. Which contract or integration is mentioned without being pinned down?
4. Which assumption would we be forced to make if we started building right now?

## Findings, ordered by severity

| # | Finding | Severity | Resolution |
|---|---|---|---|
| 1 | **Disable timing is ambiguous.** Does disabling an add-on take effect immediately (mid-cycle) or at the next billing-cycle boundary? This changes both the entitlement contract's behavior and the billing math. | **High** | Resolved in `02-product-blueprint.md` §11 Rules & Edge Cases: disable is **effective at next cycle boundary**, not immediate — see `F-03`. Logged as a firm decision, not deferred. |
| 2 | **Concurrent enable/disable race.** What happens if two admins toggle the same add-on within the same second? | **High** | Resolved: entitlement writes are serialized per `(workspace_id, addon_id)` via a unique constraint + optimistic version check — see `05-data-schema-and-migrations.md`. Last write wins; both admins see the final state via the dashboard. |
| 3 | **`Entitlements.isEnabled` contract has no caching semantics stated.** Consuming modules will call this on the hot path (e.g., every request that gates a feature). Undefined caching invites each consumer to invent its own — exactly the drift the methodology warns against. | **High** | Resolved in `04-contracts.md`: contract specifies a 60-second cache TTL owned by the entitlement service itself, with a `Entitlements.invalidate(workspaceId)` hook fired on every enable/disable. |
| 4 | **What happens to in-flight usage events for an add-on disabled mid-cycle?** | Medium | Resolved in `07-impact-analysis.md`: usage recorded before the disable's effective timestamp is billed; usage after is rejected by the metering endpoint with a distinguishable error, not silently dropped. |
| 5 | **No number for the entitlement cache TTL was validated against real traffic before being proposed.** | Medium | Logged as `Q-04` in the Open Questions section of `02-product-blueprint.md` — proposed number (60s), not binding until confirmed against measured call volume. |
| 6 | **Rollback plan does not state what happens to add-ons already billed in an invoice that has been sent.** | Medium | Resolved in `08-rollback-plan.md`: sent invoices are never retroactively edited; a rollback issues a **credit note**, never a silent invoice mutation. |
| 7 | **Reference baseline (Stripe Billing) comparison is documentation-only** — no first-hand user complaints researched. | Low | Logged as `Q-01` — proceed on feature-inventory comparison alone; do not claim UX superiority. |

## Instruction

All High-severity findings are resolved inline in the documents below before this package is considered ready for sign-off. Medium findings are either resolved or explicitly logged as open questions with an owner and a fallback — none are silently dropped.

**This package's checklist result:** see `02-product-blueprint.md` §19 Pre-Delivery Checklist for the full 19-item pass/partial/fail tally.
