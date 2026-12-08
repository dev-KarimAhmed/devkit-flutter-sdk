# Test Plan — Ariif Add-ons Marketplace

Per the methodology's "test-first" rule: this plan is written from the acceptance criteria in `03-acceptance-criteria.md`, **before** implementation — tests are what the code must pass, not a description of what the code happens to do.

## Unit tests (per feature)

| Feature | Test | Asserts |
|---|---|---|
| `F-02` | `enable_is_idempotent_test` | Calling `enable` twice creates exactly one `WorkspaceAddon` row and computes the prorated charge exactly once |
| `F-02` | `enable_rejects_deprecated_addon_test` | Enabling an add-on with `status = deprecated` returns `409 ADDON_DEPRECATED` and creates no row |
| `F-03` | `disable_is_effective_next_cycle_test` | After `disable`, `isEnabled()` returns `true` until `effective_at`, then `false` |
| `F-03` | `disable_then_reenable_cancels_pending_test` | Re-enabling before `effective_at` cancels the pending disablement; entitlement never lapses |
| `F-04` | `isEnabled_deterministic_test` | 100 consecutive calls against a fixed state return the identical boolean |
| `F-04` | `isEnabled_fails_closed_test` | Simulated entitlement-service timeout returns `false`, never throws, never returns `true` |
| `F-05` | `usage_rejected_after_effective_disable_test` | A usage event submitted with `occurred_at` after `effective_at` returns `409 ADDON_NOT_ENTITLED` and persists no row |
| `F-06` | `line_item_proration_test` | An add-on active for exactly half a cycle produces a line item at half its monthly price |
| `F-06` | `one_addon_failure_does_not_block_invoice_test` | Line-item generation failing for one add-on still produces line items for the workspace's other charges |

## Integration tests (cross-module, real dependencies)

| Test | Verifies |
|---|---|
| `entitlement_cache_invalidation_integration_test` | Calling `enable()` and immediately calling `isEnabled()` in a fresh process reflects the new state — the cache-invalidation half of the `F-04` contract, not just the in-process happy path |
| `concurrent_enable_disable_race_test` | Two concurrent requests toggling the same `(workspace_id, addon_id)` result in exactly one final consistent state, per the unique constraint + optimistic version in `05-data-schema-and-migrations.md` |
| `billing_cycle_close_end_to_end_test` | A workspace with one add-on enabled mid-cycle and one disabled mid-cycle, run through an actual cycle-close job, produces exactly the expected line items on the actual `Invoice` record |
| `tenant_isolation_test` | For two workspaces with entitlements to the same add-on, no API response for workspace A ever includes workspace B's entitlement, usage, or line-item data |

## Security tests

| Test | Verifies |
|---|---|
| `non_admin_cannot_enable_test` | A non-admin workspace member calling `enable`/`disable` receives `403`, not a silently-ignored success |
| `redaction_test` | No log line, error response, or crash report for this module ever contains another workspace's identifiers outside the request's own scope |

## Manual / exploratory checks (not automatable, tracked separately per Gap Audit rule)

| Check | Why not automated |
|---|---|
| Admin dashboard visually reflects "pending disable until {date}" clearly, not just correctly in data | UX clarity is a human judgment, not a boolean |
| Finance review of one full sample invoice containing a prorated add-on line item | Sanity check that proration reads correctly to a human before the first real customer sees it |

## Evidence grading

Per the methodology's distinction between "tested" and "live": each feature above is tracked with two evidence flags before it is considered sellable —

| Feature | Unit/Integration tested | Verified live on staging with real billing-cycle data |
|---|---|---|
| `F-01`–`F-05` | Required before merge | Required before first release |
| `F-06`, `F-07` | Required before merge | Required before "Next release" ships |

A feature passing its automated suite alone is **not** sufficient to mark it release-ready — this table is the record that both bars were cleared, not just the first.
