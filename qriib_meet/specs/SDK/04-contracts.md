# Contracts — Ariif Add-ons Marketplace

Per the "Contracts-First" technique: every interface between this module and the rest of the system is pinned here before generation begins. Every consuming module builds against these contracts, not against another module's output.

## 1. REST API (external-facing, admin-triggered)

### `GET /api/v1/workspaces/{workspaceId}/addons`
Returns the catalog merged with this workspace's entitlement state.

```json
{
  "addons": [
    {
      "addon_key": "advanced-analytics",
      "name": "Advanced Analytics",
      "monthly_price_cents": 4900,
      "status": "active",
      "entitlement": { "state": "enabled", "enabled_at": "2026-07-01T00:00:00Z" }
    },
    {
      "addon_key": "priority-support",
      "name": "Priority Support",
      "monthly_price_cents": 9900,
      "status": "active",
      "entitlement": { "state": "not_enabled" }
    }
  ]
}
```

### `POST /api/v1/workspaces/{workspaceId}/addons/{addonKey}/enable`
**Request:** `{ "idempotency_key": "uuid" }`
**Response `200`:** `{ "state": "enabled", "enabled_at": "...", "prorated_charge_cents": 2450 }`
**Errors:** `404 ADDON_NOT_FOUND` · `409 ADDON_DEPRECATED`

### `POST /api/v1/workspaces/{workspaceId}/addons/{addonKey}/disable`
**Request:** `{ "idempotency_key": "uuid" }`
**Response `200`:** `{ "state": "pending_disable", "effective_at": "2026-09-01T00:00:00Z" }`
**Errors:** `409 ADDON_NOT_ENABLED`

### `POST /api/v1/workspaces/{workspaceId}/addons/{addonKey}/usage`
**Request:** `{ "quantity": 1, "occurred_at": "2026-08-15T10:00:00Z" }`
**Response `202`:** `{ "recorded": true }`
**Errors:** `409 ADDON_NOT_ENTITLED`

**Uniform error envelope** (applies to every error above):
```json
{ "error": { "code": "ADDON_NOT_ENTITLED", "message": "Workspace is not entitled to this add-on at the given timestamp.", "status": 409 } }
```

## 2. Internal library contract — `Entitlements`

This is the contract every other module depends on. **Its signature does not change without a versioned successor** (per the methodology's "add a version, never edit in place" rule for contracts consumed elsewhere).

```
Entitlements.isEnabled(workspaceId: string, addonKey: string, opts?: { timeoutMs?: number }): Promise<boolean>
```

| Behavior | Guarantee |
|---|---|
| Cache | 60-second TTL, invalidated synchronously on every `enable`/`disable`/re-enable for that `(workspaceId, addonKey)` pair |
| Failure mode | On timeout or entitlement-service unavailability, **returns `false`** (fail closed) — never throws, never returns `true` on error |
| Consistency | A call immediately after an `enable` within the same process reflects the new state (cache is invalidated before the enable call returns) |

```
Entitlements.invalidate(workspaceId: string, addonKey?: string): void
```
Internal hook, called by this module only, exposed so integration tests can assert cache correctness without waiting out the TTL.

## 3. Events (published by this module, consumed by billing/notification modules)

| Event | Payload | When fired |
|---|---|---|
| `addon.enabled` | `{ workspace_id, addon_key, enabled_at, prorated_charge_cents }` | Immediately on successful enablement |
| `addon.disable_scheduled` | `{ workspace_id, addon_key, effective_at }` | Immediately on disable request |
| `addon.disabled` | `{ workspace_id, addon_key, disabled_at }` | At the effective date, when the scheduled disablement actually takes effect |

**Compatibility rule:** event payloads are additive-only. A new field may be added; no field is ever removed or renamed without a new event name.

## 4. Consumed contracts (this module as a client)

| Contract | Owner | Used for |
|---|---|---|
| `LineItem.create(invoiceId, { source, amount_cents, description, addon_id })` | Existing billing module | `F-06` — attaching a prorated charge to the current invoice |
| `Workspace.getCurrentBillingCycle(workspaceId)` | Existing billing module | Computing proration and `effective_at` for disablement |

Neither of these existing contracts is modified by this module — both are consumed as-is.
