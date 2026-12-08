# Data Schema & Migrations — Ariif Add-ons Marketplace

Per the methodology: this module **extends** the host's existing data model — no parallel schema. Only `line_items` is altered (additively); everything else is new tables owned by this module.

## New tables

### `addons` (the catalog)

| Column | Type | Notes |
|---|---|---|
| `id` | uuid, PK | |
| `addon_key` | text, unique, not null | Stable external identifier, e.g. `advanced-analytics` |
| `name` | text, not null | |
| `description` | text | |
| `monthly_price_cents` | integer, not null | |
| `status` | enum(`active`, `deprecated`) | |
| `created_at` / `updated_at` | timestamptz | |

### `workspace_addons` (the entitlement — one row per workspace × add-on lifetime)

| Column | Type | Notes |
|---|---|---|
| `id` | uuid, PK | |
| `workspace_id` | uuid, FK → `workspaces.id`, not null | |
| `addon_id` | uuid, FK → `addons.id`, not null | |
| `status` | enum(`enabled`, `pending_disable`, `disabled`) | |
| `enabled_at` | timestamptz, not null | |
| `disable_requested_at` | timestamptz, nullable | |
| `effective_at` | timestamptz, nullable | Set when `status = pending_disable`; the moment `isEnabled()` flips to `false` |
| `disabled_at` | timestamptz, nullable | Set once `effective_at` has actually passed and been processed |
| `version` | integer, not null, default 1 | Optimistic concurrency token — resolves Gap Audit finding #2 |

**Constraints:**
- `UNIQUE (workspace_id, addon_id) WHERE status IN ('enabled', 'pending_disable')` — a workspace cannot have two live entitlements for the same add-on, which is the mechanism that serializes concurrent enable/disable races.
- Rows are **never hard-deleted** — disablement is a status transition (see `09-identity-and-glossary.md` axioms), preserving full audit history.

### `addon_usage_events` (append-only)

| Column | Type | Notes |
|---|---|---|
| `id` | uuid, PK | |
| `workspace_id` | uuid, FK, not null | |
| `addon_id` | uuid, FK, not null | |
| `quantity` | integer, not null, default 1 | |
| `occurred_at` | timestamptz, not null | |
| `recorded_at` | timestamptz, not null, default now() | |

No update or delete path exists on this table at the application layer — it is insert-only, matching its role as billing-relevant audit data.

## Altered table

### `line_items` — additive column only

| Column | Type | Notes |
|---|---|---|
| `addon_id` | uuid, FK → `addons.id`, **nullable** | Nullable because existing line-item sources (subscription fees, usage overage) are unrelated to add-ons and must not be forced to populate it |

## Migration plan

| Step | Migration | Reversible? |
|---|---|---|
| 1 | Create `addons`, `workspace_addons`, `addon_usage_events` | Yes — drop tables, no existing data affected |
| 2 | Add nullable `addon_id` to `line_items` | Yes — drop column; existing rows are untouched since the column is nullable and unindexed by default queries |
| 3 | Backfill: none required — this is a new capability with no historical data to migrate | N/A |

**Rule applied:** no existing column is renamed or made non-nullable, and no existing table's primary key or unique constraints are touched — matching the methodology's instruction to document existing contracts as-is before ever changing them, and to change nothing about them here.

## Retention

| Data | Retention | Who sees it |
|---|---|---|
| `addons` | Indefinite (catalog) | Everyone (public catalog read) |
| `workspace_addons` | Indefinite — never deleted, only status-transitioned | Workspace admins, finance |
| `addon_usage_events` | Indefinite, per the host's existing billing-audit retention policy | Finance / compliance only |
