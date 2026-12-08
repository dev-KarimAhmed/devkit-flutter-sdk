# Ariif Add-ons Marketplace — Product Blueprint V1.2

**Template:** Qriib Product Blueprint Template V1.0 · annex to AI Engineering Methodology V2.0
**Status:** Draft — awaiting sign-off (§18)
**Note:** This is an illustrative example, unrelated to any real Ariif or Qriib product — generated to demonstrate the full Level 3 document package.

---

## Scope Classification

**Scope size: Module.** 7 features. A Module is 5–20; this sits comfortably inside that band.

**Rigor level: Third — Critical.**

| # | Question | Answer |
|---|---|---|
| 1 | Does it touch money or personal data? | **Yes** — enabling/disabling an add-on changes what is billed |
| 2 | Does it change a contract another module depends on? | **Yes** — introduces `Entitlements.isEnabled()`, a new contract other modules will gate features on |
| 3 | Is it hard to undo after release? | **Yes** — invoices generated against live entitlements cannot be silently rewritten |

**Declaration:** *"I have classified this as a Module at rigor level Third, because it changes billing state, introduces an entitlement contract other modules depend on, and is hard to reverse once invoices exist against it. Proceeding."*

---

# Part A — Identity & Problem

## 1. Identity Card

| Field | Value |
|---|---|
| **Module name** | Ariif Add-ons Marketplace |
| **Identifier** | `ARIIF-ADDONS` |
| **Version** | V1.2 |
| **Host product** | Ariif (illustrative host — workspace collaboration platform) |
| **Family** | Platform / Billing |
| **Decision owner** | *[unassigned — see Q-02]* |
| **Rigor level** | Third — Critical |
| **Rigor justification** | Touches billing · introduces a cross-module entitlement contract · hard to roll back once invoiced |

## 2. One-Line Idea

> **A workspace admin wants to enable or disable paid add-ons for their workspace on demand, so that their team's capabilities and their bill stay in sync without contacting support.**

## 3. Problem Statement

| # | Pain point | Who suffers | Cost today |
|---|---|---|---|
| 1 | Add-ons can only be granted by support manually editing a workspace's plan | Admin · support | Multi-day turnaround for a self-service action |
| 2 | No single source of truth for "does this workspace have add-on X" | Every module that wants to gate a feature | Each module invents its own flag, and they drift out of sync |
| 3 | Disabling an add-on has no defined billing behavior | Finance · admin | Refund disputes when an admin disables mid-cycle and still gets billed |
| 4 | No usage record per add-on | Finance | Cannot audit why an invoice line item exists |

## 4. Glossary

| Term | Precise definition | What it does NOT mean |
|---|---|---|
| **Add-on** | A catalog item representing one purchasable capability, keyed by a stable `addon_key` | Not a subscription plan · not a one-time purchase |
| **Entitlement** | The record that a given workspace has a given add-on enabled | Not a permission — a workspace-level fact, not a user-level one |
| **Enablement** | The act of turning an add-on on for a workspace, starting metering | Not billing itself — billing reads entitlement state, it doesn't create it |
| **Disablement** | The act of turning an add-on off; **takes effect at the next billing-cycle boundary**, not immediately | Not an immediate feature cutoff — see Rules §11 |
| **Effective date** | The timestamp at which a disablement actually stops metering | Not the timestamp the admin clicked disable |
| **Line item** | One row on an invoice attributable to a specific add-on | Not the invoice itself |

## 5. Personas

| Persona | Who they are | What they care about | Technical skill |
|---|---|---|---|
| **Workspace admin** | Manages billing and settings for their team | Self-service · predictable billing · no surprise charges | Low-medium |
| **Finance / compliance reviewer** | Audits invoices | Every charge traceable to a decision and a timestamp | Low, reads reports |
| **Platform engineer (consuming module)** | Builds a feature gated by an add-on | A single reliable call to check entitlement, no ambiguity on staleness | High |

## 6. Scope Boundaries

**What this module DOES do:**
- [x] Lets an admin enable/disable a catalog add-on for their workspace
- [x] Exposes `Entitlements.isEnabled(workspaceId, addonKey)` for other modules
- [x] Records usage events per add-on per workspace
- [x] Generates invoice line items for enabled add-ons
- [x] Shows admins an enablement history and cost breakdown

**What it does NOT do — explicitly:**
- [ ] Does not define add-on pricing strategy or discounts — owned by the pricing module
- [ ] Does not build the add-ons themselves — only manages their entitlement/billing lifecycle
- [ ] Does not support bulk multi-workspace enablement in V1.2
- [ ] Does not retroactively edit a sent invoice — see rollback plan
- [ ] Does not cache entitlement state longer than the stated TTL — staleness must stay boundable

---

# Part B — Discovery & Context

## 7. Reference Baseline

| Item | Answer |
|---|---|
| **Chosen reference** | Stripe Billing's metered add-ons / usage-based line items |
| **Why this one** | Solves the same shape: a resource is toggled on, usage accrues, an invoice line item results |
| **What we take** | The enable → meter → invoice pipeline shape; effective-dated disablement |
| **What we do not copy** | Stripe's full metering API surface — we only need per-workspace, per-add-on granularity, not per-seat |
| **Where their users complain** | Not verified — no first-hand research conducted (`Q-01`) |

**Reconnaissance card:** see `01-intent-card.md` — Phase 0 summary. Decision: **build**, composing on the existing invoice/line-item pipeline.

## 8. Competitive Position

| Item | We match | We exceed | We deliberately refuse |
|---|---|---|---|
| Self-service enable/disable | ✓ | — | — |
| Per-add-on entitlement contract for other modules | — | ✓ (many competitors bake gating into each feature separately) | — |
| Immediate hard cutoff on disable | — | — | **Refused — disable is next-cycle, to avoid mid-cycle billing disputes** |
| Bulk multi-workspace management | — | — | **Refused for V1.2 — single workspace only** |

---

# Part C — Solution

## 9. Feature Index (summary — full detail in `10-feature-index.md`)

| ID | Feature | Priority |
|---|---|---|
| `F-01` | Add-on catalog listing | First |
| `F-02` | Add-on enablement | First |
| `F-03` | Add-on disablement (next-cycle effective) | First |
| `F-04` | Entitlement resolution contract | First |
| `F-05` | Usage metering per add-on | First |
| `F-06` | Billing line-item generation | Next |
| `F-07` | Admin add-on dashboard | Next |

Full behavior, acceptance criteria, and error states for each: see `10-feature-index.md` and `12-if-when-then-spec.md`.

## 10. User Journeys

### Journey — Admin enables an add-on

| # | Step | What they see | What if it fails? |
|---|---|---|---|
| 1 | Opens the add-on catalog | List of add-ons with price and description | If a price is stale, the admin makes a decision on wrong information |
| 2 | Clicks "Enable" on an add-on | Confirmation showing prorated cost for the current cycle | If proration is wrong, finance disputes follow |
| 3 | Confirms | Add-on shows "Enabled" immediately; feature unlocks within the entitlement cache TTL | If the feature doesn't unlock promptly, the admin re-clicks, risking a duplicate enable |
| 4 | Next invoice arrives | A line item for the add-on, prorated correctly | An unexplained charge is a support ticket |

### Journey — Admin disables an add-on mid-cycle

| # | Step | What they see | What if it fails? |
|---|---|---|---|
| 1 | Clicks "Disable" | A notice: "This will remain active until `{cycle_end_date}`, then billing stops" | If the date shown is wrong, the admin is misled about when billing actually stops |
| 2 | Continues using the add-on until cycle end | No interruption | If access is cut immediately despite the notice, trust in the notice breaks |
| 3 | Cycle ends | Add-on stops working, no further line items | If it keeps billing, this is the exact dispute F-03 exists to prevent |

## 11. Rules & Edge Cases

| Case | Decision |
|---|---|
| Admin disables mid-cycle | Entitlement stays **active** until the cycle boundary; disablement effective date = next cycle start. This is the resolution to Gap Audit finding #1 |
| Two admins toggle the same add-on within the same second | Serialized by a unique constraint + optimistic version on `(workspace_id, addon_id)`; last write wins, both admins see the final state |
| Usage event arrives after the effective disable date | Rejected by the metering endpoint with `ADDON_NOT_ENTITLED`, not silently dropped |
| Add-on re-enabled before its pending disablement takes effect | The pending disablement is cancelled; entitlement never actually lapses |
| Workspace deleted while an add-on is enabled | Entitlement is closed at deletion time; any partial-period usage is billed on the final invoice |
| Catalog price changes while an add-on is already enabled | Existing entitlements keep their price until the next renewal; new enablements use the new price |

---

# Part D — Environment

## 12. Integration

See `04-contracts.md` for full contract definitions.

| Integration point | Direction | Contract | What must not break |
|---|---|---|---|
| Existing invoice/line-item pipeline | We consume | `LineItem` creation API | Existing line-item sources (subscription, usage overage) keep working unmodified |
| Feature-gating modules | We provide | `Entitlements.isEnabled(workspaceId, addonKey)` | Once published, this signature does not change without a versioned successor |
| Billing webhook consumers | We provide | `addon.enabled` / `addon.disabled` events | Event shape is additive-only |

### Three mandatory questions

| Question | Answer |
|---|---|
| Which existing contract changes? | None is broken. The invoice pipeline gains a new line-item source; no existing source is altered |
| What happens to the host if this module fails? | Existing plans/subscriptions billing is unaffected — this module is additive. Exception: if the entitlement service is down, gated features fail closed (treated as not-entitled), never fail open |
| What is the maximum load added? | Entitlement checks are cached (60s TTL); expected call volume is human-triggered feature checks, not a hot per-request path — no measured figure yet, logged as `Q-03` |

## 13. Dependencies

See `11-dependency-matrix.md` for the full matrix.

## 14. Data

See `05-data-schema-and-migrations.md` for the full schema.

## 15. Shared Contracts

| Contract | How this module complies |
|---|---|
| Unified identity | Entitlements are keyed by workspace, which is already tied to the platform's single identity model — no second login |
| Unified balance | This module is itself a *source* of billable events; it does not bypass the existing balance/credit system |
| AI integration | Not applicable — this module exposes no AI capability |
| Sovereignty | No data leaves the existing database boundary; no third-party billing processor is introduced beyond what the host already uses |

---

# Part E — Quality

## 16. Non-Functional

| Dimension | Required limit |
|---|---|
| Performance | `Entitlements.isEnabled` responds within ⚠50ms p95 when cache-hit, ⚠200ms p95 on cache-miss — proposed, not confirmed (`Q-03`) |
| Security | Zero occurrences of another workspace's entitlement data in a response — verified by an automated cross-tenant isolation test |
| Privacy | No usage-event payload contains user-identifying content, only counts and timestamps |
| Consistency | Entitlement state changes are visible to all consuming modules within the cache TTL, never longer |

## 17. Risks & Rollback

See `08-rollback-plan.md` for the full plan.

| Risk | Likelihood | Impact | Treatment |
|---|---|---|---|
| `R-01` Entitlement cache serves stale "enabled" after a disable | Low | Medium — user gets a few extra minutes of access | Explicit `invalidate()` call fired synchronously on every disable, cache TTL is a ceiling not the only invalidation path |
| `R-02` Double-billing on rapid enable/disable/enable within one cycle | Medium | High — direct billing dispute | Proration logic keys off entitlement intervals, not toggle events; see `05-data-schema-and-migrations.md` |
| `R-03` A consuming module fails open when the entitlement service is unreachable | Low | High — free access to a paid feature | Contract explicitly mandates fail-closed; enforced via a required timeout parameter in the client library |

---

# Part F — Delivery & Metrics

## 18. Release Scope

| First release | Next release | Deferred |
|---|---|---|
| F-01, F-02, F-03, F-04, F-05 | F-06, F-07 | Bulk multi-workspace enablement, pricing tiers per add-on |

## 19. Pre-Delivery Checklist

| # | Item | Status |
|---|---|---|
| 1 | All required sections filled | ✅ |
| 2 | Idea written in one line | ✅ §2 |
| 3 | Glossary defined, each with "what it does not mean" | ✅ §4 — 6 terms |
| 4 | Personas defined before journeys | ✅ §5 before §10 |
| 5 | "What it does not do" — at least three items | ✅ §6 — 5 items |
| 6 | Reference studied before features written | ✅ §7 precedes §9 |
| 7 | "Deliberately refuse" column not empty | ✅ §8 |
| 8 | Every feature has an ID and testable acceptance criterion | ✅ — see `10-feature-index.md` |
| 9 | Every journey has a "what if it failed?" column | ✅ §10 |
| 10 | Three integration questions answered | ✅ §12 |
| 11 | Dependencies listed with status | ✅ — see `11-dependency-matrix.md` |
| 12 | Data table specifies retention and visibility | ✅ — see `05-data-schema-and-migrations.md` |
| 13 | All shared contracts addressed | ✅ §15 |
| 14 | Non-functional requirements are numbers | 🟡 proposed, pending `Q-03` |
| 15 | Rollback plan states the threshold that forces it | ✅ — see `08-rollback-plan.md` |
| 16 | Gap audit executed and recorded | ✅ — see `00-gap-audit.md` |
| 17 | Open questions declared | ✅ §20 |
| 18 | Blueprint approved and signed | ❌ blocked by `Q-02` (no decision owner) |

**Result: 16 pass · 1 partial · 1 fail.** Not signed off until `Q-02` is resolved.

## 20. Open Questions

| # | Question | Who decides | When | Fallback |
|---|---|---|---|---|
| `Q-01` | What do Stripe Billing users actually complain about? | Product owner | Before next release | Proceed on feature comparison only |
| `Q-02` | Who is the named decision owner? | Product owner | Before sign-off | Cannot sign off without it |
| `Q-03` | What is the real call volume for `Entitlements.isEnabled`? | Responsible engineer | Before F-04 build | Assume human-triggered frequency; no polling |
| `Q-04` | Is 60 seconds the right cache TTL? | Responsible engineer | Before F-04 build | Proceed with 60s as proposed |

**Blocking before build starts:** none. **Blocking before sign-off:** `Q-02`.
