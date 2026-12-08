# Rollback Plan — Ariif Add-ons Marketplace

Written **before** launch, per the methodology's rule that a rollback plan produced after an incident is not a plan — it's a postmortem.

## What we monitor

| Signal | Why |
|---|---|
| `Entitlements.isEnabled()` error rate | Any sustained error rate means consumers are failing closed and users are losing paid access — the single most user-visible failure |
| Enable/disable endpoint 5xx rate | Direct self-service breakage |
| Ratio of `addon.enabled` events to line items generated at next cycle close | A mismatch means billing and entitlement have drifted — the exact failure this module exists to prevent |
| Usage-event rejection rate (`ADDON_NOT_ENTITLED`) | A spike suggests either a real entitlement bug or a consuming module miscalculating timing |

## Rollback thresholds

| Condition | Action |
|---|---|
| Any confirmed case of a workspace billed for an add-on it was never entitled to | **Immediate rollback of `F-06`** (line-item generation) — entitlement and metering can keep running; only billing generation is paused |
| `Entitlements.isEnabled()` 5xx rate above 1% for 10 minutes | Roll back to previous revision; consumers already fail closed, so this is a safety net, not the primary defense |
| Enable/disable success rate drops below the pre-release baseline | Roll back the control-plane endpoints; existing entitlements and their billing continue unaffected (see `07-impact-analysis.md`) |

## How we roll back

| Component | Method | Redeploy needed? |
|---|---|---|
| Enable/disable/usage endpoints | Redeploy previous revision | Yes |
| `Entitlements.isEnabled()` client library | Feature-flag consumers back to their prior local logic, if one existed, or accept the fail-closed default | No — the fail-closed contract means "rollback" here is closer to "no worse than before this shipped" |
| Line-item generation (`F-06`) | Disable via a feature flag at the billing-cycle-close job, independent of the rest of the module | No redeploy — flag flip |

**No component requires a database rollback.** Because `workspace_addons` rows are never hard-deleted (only status-transitioned), a code rollback does not require an accompanying data rollback — the audit trail stays intact regardless of which code version is running.

## What happens to already-generated invoices

This is the finding from `00-gap-audit.md` #6, resolved here explicitly:

- **A sent invoice is never retroactively edited.** If a line item was wrong, the correction is a **credit note** referencing the original line item — never a silent mutation of a document that has already been sent to a customer.
- An invoice still in draft (not yet sent) at the time of rollback may be regenerated cleanly, since no external party has seen it yet.

## What is NOT lost in a rollback

- Existing entitlement state (`workspace_addons`) — preserved, since rows are never deleted.
- Usage history (`addon_usage_events`) — append-only, untouched by any rollback.
- Any unrelated billing (subscription fees, usage overage) — this module's rollback cannot touch line-item sources it doesn't own.

## Explicit non-goal

This plan does not attempt to make disablement "undo-able" after its effective date passes and billing has run — by design, per `02-product-blueprint.md` §11, a processed disablement is final. Reversing it means a **new enablement**, not a rollback of the old one.
