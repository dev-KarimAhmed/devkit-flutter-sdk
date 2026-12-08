# Intent Card — Qriib SDK Gateway

**Status:** Approved intent, underlying a Draft blueprint awaiting sign-off.
**Rigor level:** Third — Critical (see `00-methodology.md`)

## Intent Statement

> **A developer building any UI kit** wants to **reach every Qriib capability through one address with one credential**, so that **they never learn five services, six auth schemes, or where anything is deployed.**

## Components

| Component | Value |
|---|---|
| **Who** | SDK author (internal or external), integrator wiring a UI kit into an existing app |
| **Wants to** | Call one namespace (`/api/v4/client/*`) with one session token, instead of five services with six auth mechanisms |
| **So that** | Integration time drops from weeks to a single working call, and downstream service changes are absorbed by the gateway instead of breaking every SDK |

## Why this is Level 3, not a quick fix

| # | Question | Answer |
|---|---|---|
| 1 | Does it touch money or personal data? | Yes — gates a billed operation (recording) and carries participant identity in the session token |
| 2 | Does it change a contract another unit depends on? | Yes — the meeting JWT gains a signature and new claims, consumed by the web client, Flutter SDK, and possibly LTI |
| 3 | Is it hard to undo after release? | Yes — once SDKs pin to `/api/v4/client/*`, it becomes a published contract that cannot be withdrawn |

## Explicitly out of scope for this intent

- Moving room creation to the client — a session token is scoped to an existing room; creation stays project-credential-authenticated
- Proxying media (WebRTC) or realtime chat/engine events through HTTP — both stay direct, per the glossary's "data plane" boundary
- Re-implementing the recorder's role/lock check — requires live LiveKit metadata the gateway cannot see
- Holding LiveKit credentials — avoids a fourth copy of that secret

## Reconnaissance summary (Phase 0)

| Question | Answer |
|---|---|
| Does an existing client-facing namespace exist in devkit? | No — `/api/v4/*` is uniformly HMAC/project-scoped; no session-token surface exists today |
| Is anything reusable? | Yes — the broker/transport pattern already exists (`sdk/chat_api_transport.py`, `analytics_api_transport.py`, `vconnct.py`); brokers for this module follow that pattern rather than inventing a new one |
| Does a reference product solve this shape? | Daily.co's server/client credential split, and Stripe's secret/publishable key pattern — see the source blueprint §7 |
| Decision | **Build** — compose on top of existing downstream services (recorder, chat, engine, polls); none needs rebuilding, only fronting |
