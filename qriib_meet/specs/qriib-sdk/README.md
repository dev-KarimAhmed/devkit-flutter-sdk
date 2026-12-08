# Qriib SDK Gateway — Spec Package V1.0

**Source:** `Qriib-SDK-Gateway-Blueprint-V1.0.md` (Module, Rigor Level Third — Critical, Draft, awaiting sign-off)
**This folder decomposes that blueprint into stage-specific documents** per `00-methodology.md`, so an implementing agent (or engineer) can consume each concern separately instead of re-reading a 20-section document for every task.

## ⚠ Sign-off status: NOT cleared for build

Per the source blueprint's checklist, this package is blocked until the following are answered:

| ID | Question | Owner | Blocking |
|---|---|---|---|
| `Q-01` | Who is the named decision owner? | Product owner | Sign-off |
| `Q-07` | How many projects have `is_allow_cloud: false`? | Responsible engineer | First release |
| `Q-11` | Reference environment for every non-functional number | Responsible engineer | Build start |
| `Q-13` | Does the web client tolerate a signed JWT? | Responsible engineer | `F-02` |

No coding agent should be pointed at this folder to generate implementation until these four are resolved — per the methodology's rule that no agent acts on an incomplete checklist.

## File index

| File | Contents |
|---|---|
| [`00-methodology.md`](00-methodology.md) | Which rules from the AI Engineering Methodology V2.0 govern this package, and which methodology phase produced each file |
| [`01-intent-card.md`](01-intent-card.md) | The two-sentence intent, why it's Level 3, and the Phase 0 reconnaissance summary |
| [`03-acceptance-criteria.md`](03-acceptance-criteria.md) | One machine-testable Given/When/Then criterion per feature (`F-01`–`F-13`) |
| [`04-contracts.md`](04-contracts.md) | Full internal contract set: session token structure, capability object, error envelope, broker-to-downstream contracts |
| [`05-data-schema-and-migrations.md`](05-data-schema-and-migrations.md) | New tables only (codes, audit, idempotency locks) — no existing table is altered |
| [`06-test-plan.md`](06-test-plan.md) | Unit, integration, and security tests per feature, plus the tested-vs-live-verified evidence grid |
| [`07-impact-analysis.md`](07-impact-analysis.md) | What breaks in the existing `/api/v4/*` product (nothing, by design) — plus 8 pre-existing defects found during reconnaissance that are explicitly out of this module's scope |
| [`08-rollback-plan.md`](08-rollback-plan.md) | Monitoring signals, rollback thresholds, and the `JWT_SIGNING_ENABLED` kill switch for `F-02` |
| [`09-identity-and-glossary.md`](09-identity-and-glossary.md) | The 10-term glossary, personas, and axioms — canonical vocabulary for this module |
| [`10-feature-index.md`](10-feature-index.md) | All 13 features (`F-01`–`F-13`) with behavior, success condition, error state, and priority |
| [`11-dependency-matrix.md`](11-dependency-matrix.md) | 11 dependencies with status and blocking vs. degrading classification |
| [`12-if-when-then-spec.md`](12-if-when-then-spec.md) | Formal, machine-verifiable `IF/WHEN/THEN` rules per feature — the spec the test suite is derived from |
| [`Qriib-SDK-Contract-V1.0.md`](Qriib-SDK-Contract-V1.0.md) | **The published contract external SDKs actually pin to** — base address, auth, endpoints, error codes, and explicit compatibility promises |

## Reading order for a new implementer

1. `00-methodology.md` — the rules
2. `01-intent-card.md` + `09-identity-and-glossary.md` — the why and the vocabulary
3. `10-feature-index.md` + `03-acceptance-criteria.md` — what to build
4. `04-contracts.md` + `Qriib-SDK-Contract-V1.0.md` — the interfaces, fixed before any code
5. `05-data-schema-and-migrations.md` + `11-dependency-matrix.md` — what has to exist first
6. `12-if-when-then-spec.md` + `06-test-plan.md` — what "done" means, formally
7. `07-impact-analysis.md` + `08-rollback-plan.md` — what must not break, and how to recover if it does

## Release scope (from the source blueprint §18)

| First release | Next release | Deferred |
|---|---|---|
| `F-01`–`F-10` | `F-11`–`F-13` | Web client migration to `/client`, firewalling the recorder, realtime consolidation, AI capabilities |
