# Qriib Meet Capability Overview Design

**Date:** 2026-08-11  
**Status:** Approved for planning

## Goal

Create an English leadership-facing overview of the delivered `qriib_meet`
Flutter SDK. The document must explain its real capabilities, delivery
boundaries, and production-readiness evidence without marketing claims that
the source does not support.

## Audience and Tone

- Primary reader: engineering lead or technical stakeholder.
- Secondary reader: Flutter developer evaluating integration scope.
- Tone: factual, concise, and technically clear.

## Document Structure

1. Executive summary of the SDK and its single-package integration model.
2. Delivered capabilities: signed REST resources, rooms, meetings, analytics,
   projects, recordings, and the embedded meeting experience.
3. Public architecture: `QriibMeetClient`, resource-oriented APIs, and the
   private QriibKit media implementation boundary.
4. Meeting experience: joining from `final_link`, video/audio controls,
   audio-only meetings, participants, leave/end-for-all, and default UI.
5. UI customization: style overrides and builder-based safe Qriib contexts.
6. Reliability and security: credential scopes, request signing, Qriib
   exceptions, logging guidance, and route cleanup.
7. Platform and native scope: Android and iOS only, permissions, and native
   plugin inclusion.
8. Verification and release readiness: tests, analysis, pub.dev dry run, and
   the release metadata status.
9. Explicit current scope boundaries and limitations.

## Constraints

- Ground all capability claims in public exports, implementation files, README,
  or tests present in the repository.
- Do not expose private engine credentials, tracks, rooms, or network clients
  as public SDK APIs.
- Do not claim web, desktop, recording control, screen sharing, in-call chat,
  or whiteboard support unless a public implementation is present.
- Place the finished document at `qriib_meet/docs/qriib-meet-capability-overview.md`.
