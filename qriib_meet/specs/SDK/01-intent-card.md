# Intent Card — Ariif Add-ons Marketplace

**Status:** Draft — precedes Blueprint
**Rigor level:** Third — Critical (see `00-gap-audit.md` and `02-product-blueprint.md` for justification)

## Intent Statement

> **A workspace admin** wants to **enable or disable paid add-ons for their workspace on demand**, so that **their team gets exactly the capabilities they're paying for, with billing that reflects usage accurately from the moment an add-on is turned on or off.**

## Components

| Component | Value |
|---|---|
| **Who** | Workspace admin |
| **Wants to** | Turn individual paid add-ons on/off per workspace, self-service |
| **So that** | Billing matches actual entitlement · other modules can trust a single source of truth for "does this workspace have X" |

## Why this needs a full cycle, not a quick fix

Three questions, per the methodology's classification rule:

| # | Question | Answer |
|---|---|---|
| 1 | Does it touch money or personal data? | **Yes** — enabling/disabling an add-on directly changes what is billed |
| 2 | Does it change a contract another module depends on? | **Yes** — introduces `Entitlements.isEnabled(workspaceId, addonKey)`, which other modules will call to gate features |
| 3 | Is it hard to undo after release? | **Yes** — once modules start calling the entitlement contract, and invoices have been generated against it, withdrawing it means renegotiating both |

One "yes" is enough to raise rigor. Three yeses → **Level 3 — Critical.**

## Explicitly out of scope for this intent

- Pricing strategy or discount logic (owned by the billing/pricing module)
- Building new add-ons themselves (this module only manages entitlement + metering + billing hookup for add-ons that already exist as capabilities)
- Multi-workspace bulk enablement (single-workspace action only in v1.2)

## Reconnaissance summary (Phase 0)

| Question | Answer |
|---|---|
| Does an existing module do this? | No — subscription plans exist, but plans are all-or-nothing; there is no per-add-on entitlement today |
| Is anything reusable in the current codebase? | Yes — the existing `Invoice` / `LineItem` billing pipeline is reused; this module adds a new line-item source, not a new billing engine |
| Does an open-source or reference product solve this? | Stripe Billing's metered add-ons and usage-based line items are the closest reference; see `02-product-blueprint.md` §7 |
| Decision | **Build** — compose on top of existing billing, do not rebuild it |
