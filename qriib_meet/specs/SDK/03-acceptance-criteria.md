# Acceptance Criteria — Ariif Add-ons Marketplace

Each feature's criterion is written as a single machine-testable sentence, per the methodology's rule that a criterion not automatable is a gap, not a detail to fill in later (see `00-gap-audit.md` finding class #1).

| ID | Acceptance Criterion |
|---|---|
| `F-01` | `GIVEN` a catalog containing 5 active and 2 deprecated add-ons, `WHEN` `GET /addons/catalog` is called, `THEN` the response contains exactly 5 items and none has `status = deprecated`. |
| `F-02` | `GIVEN` an add-on not yet enabled for a workspace, `WHEN` `enable` is called twice in succession, `THEN` exactly one `WorkspaceAddon` row exists and exactly one prorated charge is computed. |
| `F-03` | `GIVEN` an add-on enabled for a workspace, `WHEN` `disable` is called mid-cycle, `THEN` `Entitlements.isEnabled()` still returns `true` until the stored `effective_at` timestamp, and `false` immediately after. |
| `F-04` | `GIVEN` a fixed entitlement state, `WHEN` `isEnabled()` is called 100 times consecutively, `THEN` all 100 calls return the identical boolean, and a state change is reflected within 60 seconds. |
| `F-05` | `GIVEN` a workspace with a pending-disable add-on past its effective date, `WHEN` a usage event is submitted, `THEN` the API returns `409 ADDON_NOT_ENTITLED` and no `AddonUsageEvent` row is created. |
| `F-06` | `GIVEN` an add-on enabled for exactly half of a billing cycle, `WHEN` the cycle closes, `THEN` the generated line item's amount equals the add-on's monthly price × 0.5 (± the platform's standard proration rounding rule). |
| `F-07` | `GIVEN` one enabled and one pending-disable add-on for a workspace, `WHEN` the dashboard is loaded, `THEN` both appear with their correct state labels and the cost breakdown sums to the workspace's current committed spend. |

## Cross-cutting acceptance criteria (apply to every feature)

| Criterion | Verifies |
|---|---|
| No response for workspace A ever contains an entitlement, usage event, or line item belonging to workspace B | Tenant isolation — see `06-test-plan.md` §Security |
| Every rejected write returns the uniform error envelope `{ error: { code, message, status } }` | Consistency with the host platform's existing error contract |
| Every state-changing endpoint (`enable`, `disable`, usage `record`) is idempotent under retry with the same idempotency key | Safe client retries under network failure |

## Non-testable-as-written criteria surfaced by Gap Audit (resolved)

The four-question Gap Audit (`00-gap-audit.md`) specifically checked for acceptance criteria that read well but cannot be automated. None survived into this document unresolved — each criterion above names a concrete input, action, and observable output. Where a number is still provisional (e.g., the 60-second cache TTL in `F-04`), it is flagged in `02-product-blueprint.md` §20 as `Q-04`, not silently treated as final.
