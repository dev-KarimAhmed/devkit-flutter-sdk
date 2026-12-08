# Identity & Glossary — Ariif Add-ons Marketplace

Per the methodology, this document is mandatory for Level 2 and Level 3 modules, written once per module and updated whenever a new entity or term is introduced. It is appended to the Context File so agents and humans read the same vocabulary.

## Domain Model — Entities and Ownership

```
Workspace ──1───* WorkspaceAddon (Entitlement) *───1── Addon (catalog)
                        │
                        │ 1
                        │
                        *
                  AddonUsageEvent

Workspace ──1───* Invoice ──1───* LineItem ───(optional FK)── Addon
```

| Entity | Owns / depends on |
|---|---|
| `Workspace` | Owned by the host platform's identity module. This module never creates or deletes workspaces. |
| `Addon` | Owned by this module's catalog. Read-only to every other module. |
| `WorkspaceAddon` (Entitlement) | Owned by this module. The single source of truth for "is X enabled for workspace Y." |
| `AddonUsageEvent` | Owned by this module. Append-only. |
| `LineItem` | Owned by the existing billing module. This module writes to it but does not own its lifecycle. |

## Glossary

One term per concept. No synonyms invented. Where "add-on" could be confused with existing platform vocabulary, the distinction is stated explicitly.

| Term (EN) | Precise definition | What it does NOT mean |
|---|---|---|
| **Add-on** | A catalog item representing one purchasable capability, keyed by a stable `addon_key` (e.g. `advanced-analytics`) | Not a subscription plan tier · not a one-time purchase · not a feature flag |
| **Entitlement** | The record (`WorkspaceAddon`) that a given workspace currently has a given add-on enabled or pending disablement | Not a user permission — this is workspace-scoped, not user-scoped |
| **Enablement** | The action and resulting state transition that turns an add-on on for a workspace | Not billing — billing is a downstream effect, not the enablement itself |
| **Disablement** | The action that schedules an add-on to stop being entitled, **effective at the next billing-cycle boundary** | Not an immediate cutoff |
| **Effective date** | The timestamp at which a scheduled disablement actually takes effect | Not the timestamp the admin clicked "Disable" |
| **Pending disablement** | An entitlement state where disablement has been requested but the effective date has not yet arrived | Not "disabled" — the add-on is still fully active until the effective date |
| **Usage event** | An append-only record of one unit of consumption of an add-on by a workspace | Not a log line — it is billing-relevant data with retention rules (see `05-data-schema-and-migrations.md`) |
| **Line item** | One row on an invoice attributable to a specific add-on's usage or subscription fee | Not the invoice itself, and not owned by this module |
| **Catalog** | The published, versioned list of all `Addon` records available for enablement | Not a per-workspace list — the catalog is global; entitlement is per-workspace |

## Axioms (invariants that must never be violated)

- Every `WorkspaceAddon` belongs to exactly one `Workspace` and references exactly one `Addon`.
- An entitlement is never hard-deleted; disablement is a state transition, not a row removal (audit requirement — see `07-impact-analysis.md`).
- A `LineItem` referencing an `Addon` always has a non-null, valid `addon_id` at the time it is created — no line item is ever attributed to a deleted add-on retroactively.
- No usage event exists without a corresponding entitlement that was active at `occurred_at`.

## Boundaries (what this module explicitly does not decide)

- Pricing values and discount rules — owned by the pricing/billing module; this module only reads the current price at enablement time.
- What an add-on *does* functionally — this module manages its lifecycle and billing hook, not its implementation.
- Multi-workspace bulk actions — out of scope for V1.2 (see `02-product-blueprint.md` §6).
