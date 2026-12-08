# Methodology Summary — applied to this spec set

Condensed from *Qriib AI Engineering Methodology V2.0*. This file states which rules govern the documents in this folder, so anyone (human or agent) reading `01`–`12` knows the ground rules without reading the full 62-page methodology guide.

## Core principle

**The spec is the source of truth. Code is a generated, disposable artifact.** When behavior needs to change, the spec changes first, then the affected part "../qriib-sdk-gateway-v1.0"is regenerated — code is never hand-edited and left unreflected in its spec. An engineer does not write code here; they write the specification a coding agent generates against, and they judge the output.

## Rigor level applied: Third — Critical

Per the methodology's three-question test, this module is Level 3 because all three answers are yes:

| # | Question | Answer |
|---|---|---|
| 1 | Does it touch money or personal data? | Yes — gates billed recording, carries participant identity |
| 2 | Does it change a contract another unit depends on? | Yes — the meeting JWT is consumed by the web client, Flutter SDK, and possibly LTI |
| 3 | Is it hard to undo after release? | Yes — once SDKs pin to the contract, it cannot be withdrawn |

One "yes" raises rigor; three yeses mean the full document package applies — nothing in this folder is abbreviated for convenience.

## Which methodology stages produced which file

| Stage | Output in this folder |
|---|---|
| Phase 0 — Reconnaissance | Recorded in the source blueprint (`Qriib-SDK-Gateway-Blueprint-V1.0.md` §7) — not duplicated here |
| Phase 1 — Intent | `01-intent-card.md` |
| Phase 3 — Blueprint | The source blueprint itself (not re-decomposed into a `02-*` file in this set) |
| Phase 4 — Specifications | `03-acceptance-criteria.md`, `04-contracts.md`, `05-data-schema-and-migrations.md`, `09-identity-and-glossary.md`, `10-feature-index.md`, `11-dependency-matrix.md`, `12-if-when-then-spec.md` |
| Phase 7 — Verification | `06-test-plan.md` |
| Cross-cutting | `07-impact-analysis.md` (brownfield "what breaks in the existing product"), `08-rollback-plan.md` |
| Published contract | `Qriib-SDK-Contract-V1.0.md` — the artifact external SDK authors actually pin to |

## Rules that apply without exception in this folder

- **Contracts-first.** `04-contracts.md` and `Qriib-SDK-Contract-V1.0.md` are fixed before any implementation task starts, so every broker (recorder, chat, polls, participants) is built against a stable interface instead of waiting on each other's output.
- **No invented numbers.** Any ⚠-flagged figure in these documents (timeouts, rate limits, cache TTLs) is a proposal, not a binding requirement, until the corresponding open question in the source blueprint (`Q-05`, `Q-06`, `Q-11`) is answered.
- **Two-tier evidence.** A feature is not "done" on passing its automated test suite alone — `06-test-plan.md` tracks unit/integration coverage separately from live-on-real-environment verification, per the methodology's Phase 7 rule that "passed the test" is not "works live."
- **Existing contracts are read and pinned before being extended, never before being changed.** `07-impact-analysis.md` documents `/api/v4/*` exactly as it exists today; nothing in this folder alters an existing route, payload, or auth mechanism.
- **Sign-off blocks generation.** Per the source blueprint's own Pre-Delivery Checklist, this package is not cleared for a coding agent to start against until `Q-01`, `Q-07`, `Q-11`, and `Q-13` are answered (see `README.md`).

## Source document

All content in this folder is decomposed from `Qriib-SDK-Gateway-Blueprint-V1.0.md` (the full 20-section Product Blueprint, already reviewed and approved as Draft). Where this folder's files summarize or restructure that content, the blueprint remains the canonical source in case of any discrepancy — these files exist to make the blueprint's content consumable stage-by-stage, not to replace it.
