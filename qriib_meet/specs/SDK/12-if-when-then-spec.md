# Formal Specification (If · When · Then) — Ariif Add-ons Marketplace

This is the machine-verifiable layer the methodology requires for Level 3 modules: every behavior stated as `IF <precondition> WHEN <action> THEN <observable outcome>`, directly testable, no prose interpretation required. This is the document the test suite in `06-test-plan.md` is derived from — not the other way around.

---

## F-01 — Catalog listing

```
IF   the catalog contains N addons with status=active and M with status=deprecated
WHEN GET /addons/catalog is called
THEN the response contains exactly N items
AND  no item in the response has status=deprecated
```

---

## F-02 — Enablement

```
IF   workspace W has no entitlement for addon A
WHEN POST /workspaces/W/addons/A/enable is called
THEN a WorkspaceAddon row is created with status=enabled, enabled_at=now()
AND  a prorated charge is computed for the remainder of W's current billing cycle
AND  the addon.enabled event is published with W and A
```

```
IF   workspace W already has an entitlement for addon A with status=enabled
WHEN POST /workspaces/W/addons/A/enable is called again with the same idempotency_key
THEN no new WorkspaceAddon row is created
AND  no additional charge is computed
AND  the response returns the existing entitlement's state unchanged
```

```
IF   addon A has status=deprecated
WHEN POST /workspaces/W/addons/A/enable is called
THEN the request is rejected with 409 ADDON_DEPRECATED
AND  no WorkspaceAddon row is created
```

---

## F-03 — Disablement (next-cycle effective)

```
IF   workspace W has an entitlement for addon A with status=enabled
WHEN POST /workspaces/W/addons/A/disable is called at time T, where the current cycle ends at T_end
THEN the entitlement's status becomes pending_disable
AND  effective_at is set to T_end
AND  Entitlements.isEnabled(W, A) continues to return true for all times in [T, T_end)
AND  Entitlements.isEnabled(W, A) returns false for all times >= T_end
```

```
IF   workspace W has an entitlement for addon A with status=pending_disable and effective_at not yet reached
WHEN POST /workspaces/W/addons/A/enable is called
THEN the entitlement's status reverts to enabled
AND  effective_at is cleared
AND  Entitlements.isEnabled(W, A) continues returning true without interruption
```

```
IF   workspace W has no entitlement for addon A, or its entitlement has status=disabled
WHEN POST /workspaces/W/addons/A/disable is called
THEN the request is rejected with 409 ADDON_NOT_ENABLED
```

---

## F-04 — Entitlement resolution

```
IF   workspace W's entitlement for addon A is in a fixed, unchanging state
WHEN Entitlements.isEnabled(W, A) is called 100 times consecutively
THEN all 100 calls return the identical boolean value
```

```
IF   the entitlement service does not respond within the configured timeout
WHEN Entitlements.isEnabled(W, A) is called
THEN the call returns false
AND  no exception propagates to the caller
```

```
IF   Entitlements.isEnabled(W, A) is called immediately after enable(W, A) completes, within the same 60-second window
WHEN the underlying entitlement state has changed
THEN the returned value reflects the new state
AND  this holds even though the nominal cache TTL has not elapsed, because enable() explicitly invalidates the cache entry for (W, A) before returning
```

---

## F-05 — Usage metering

```
IF   workspace W is entitled to addon A at time T (per Entitlements.isEnabled(W, A) evaluated at T)
WHEN a usage event with occurred_at=T is submitted for (W, A)
THEN an AddonUsageEvent row is created with the given workspace_id, addon_id, quantity, occurred_at
AND  the response is 202 { recorded: true }
```

```
IF   workspace W's entitlement for addon A has effective_at <= T (i.e. disablement has taken effect by time T)
WHEN a usage event with occurred_at=T is submitted for (W, A)
THEN the request is rejected with 409 ADDON_NOT_ENTITLED
AND  no AddonUsageEvent row is created
```

---

## F-06 — Billing line-item generation

```
IF   workspace W's entitlement for addon A was active (status=enabled or pending_disable with effective_at after cycle start)
     for a fraction f of billing cycle C
WHEN cycle C closes and invoice generation runs for W
THEN exactly one LineItem is created on W's invoice for cycle C
AND  the LineItem's amount equals round(A.monthly_price_cents * f) using the platform's standard proration rounding rule
```

```
IF   line-item generation raises an error for one specific addon entitlement during cycle close
WHEN the invoice generation job processes workspace W's other billable items
THEN those other line items are still created and the invoice is still finalized
AND  the failed addon's line-item generation is logged and retried, not silently skipped
```

---

## F-07 — Admin dashboard

```
IF   workspace W has entitlements {A1: enabled, A2: pending_disable}
WHEN the admin dashboard is loaded for W
THEN the displayed list contains exactly A1 (labeled "Enabled") and A2 (labeled "Pending disable until {effective_at}")
AND  the displayed cost breakdown sums to the sum of A1's and A2's current monthly prices
```

---

## Cross-cutting invariant (applies to every rule above)

```
IF   an operation targets workspace W
WHEN the operation reads or writes any WorkspaceAddon, AddonUsageEvent, or LineItem row
THEN every row read or written has workspace_id = W
AND  no response ever includes a row where workspace_id != W
```

This invariant is the formal restatement of the tenant-isolation test in `06-test-plan.md`, and is the one rule that, if violated, escalates automatically per `08-rollback-plan.md`'s highest-severity rollback trigger.
