# Qriib Meet Bilingual Blueprint PDF Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Produce a bilingual Arabic/English Qriib Meet SDK blueprint PDF that accurately describes the implemented SDK using the established Qriib PDF visual system.

**Architecture:** Retain an editable, self-contained HTML source under `docs/` and render it to an A4 PDF beside the source. The document derives public API claims from `qriib_meet/` and its existing capability overview, with a static architecture diagram and two visual integration flows made from HTML/CSS rather than external design tooling.

**Tech Stack:** HTML, CSS print rules, inline SVG, system browser/PDF renderer, Flutter repository source and tests as evidence.

## Global Constraints

- Use only the implemented behavior and public API in `qriib_meet/` at document-generation time.
- Retain an editable HTML source and produce a PDF under `docs/`.
- Use English for identifiers, API names, and code; pair it with RTL Arabic explanation.
- Do not include API keys, secret keys, tokens, `final_link` values, production room IDs, or user data.
- Match the deep navy, geometric-circle, cyan/purple, yellow-accent Qriib blueprint visual system.
- Treat current exclusions as scope boundaries; do not describe them as implemented.

---

### Task 1: Assemble verified bilingual blueprint content

**Files:**
- Create: `docs/Qriib-Meet-SDK-Blueprint.html`
- Read: `qriib_meet/lib/qriib_meet.dart`
- Read: `qriib_meet/lib/src/qriib_meet_client.dart`
- Read: `qriib_meet/lib/src/rooms/qriib_rooms.dart`
- Read: `qriib_meet/lib/src/meetings/qriib_meetings.dart`
- Read: `qriib_meet/lib/src/meetings/qriib_meeting_ui.dart`
- Read: `qriib_meet/lib/src/http/qriib_api_transport.dart`
- Read: `qriib_meet/docs/qriib-meet-capability-overview.md` when present; otherwise read its active feature-worktree copy.

**Consumes:** Current public package source and the approved blueprint design.

**Produces:** A bilingual, content-complete HTML document with these fixed sections: Cover; Executive Context; Architecture Blueprint; Layer Responsibilities; Capability Blueprint; REST and meeting integration flows; Developer Integration Contract; UI Customization Blueprint; Quality and Release Evidence; Scope Boundaries; Closing Outcome.

- [ ] **Step 1: Capture public-surface evidence before authoring claims**

Run:

```bash
rg -n "class QriibMeetClient|final Qriib(Rooms|Meetings|Analytics|Projects|Recordings)" qriib_meet/lib/src/qriib_meet_client.dart
rg -n "Future<Map<String, dynamic>>" qriib_meet/lib/src/{rooms,analytics,projects,recordings}/*.dart
rg -n "Future<void> join|QriibMeetingUiConfig|audioOnly" qriib_meet/lib/src/meetings/*.dart
rg -n "Qriib(Validation|Authentication|NotFound|RateLimit|Api)Exception" qriib_meet/lib/src/http/qriib_api_transport.dart
```

Expected: output identifies the five resource properties, implemented methods, meeting entry point/configuration, and neutral exception mapping.

- [ ] **Step 2: Write the content in the fixed Blueprint order**

Author each section as a short English technical statement paired with Arabic explanation. Include the exact public names `QriibMeetClient`, `rooms`, `meetings`, `analytics`, `projects`, `recordings`, `QriibMeetingUiConfig`, and `finalLink`. Include only placeholder values such as `YOUR_PROJECT_API_KEY` in code snippets. State that Android and iOS are the current package targets and list non-delivered capabilities only in Scope Boundaries.

- [ ] **Step 3: Add source-safe API examples**

Include one initialization snippet, one room-to-meeting snippet, and one UI configuration snippet. Each example must use the public import `package:qriib_meet/qriib_meet.dart`, placeholder credentials, a non-production `clientRoomId`, and no raw media-engine imports.

- [ ] **Step 4: Verify content accuracy and sensitive-data absence**

Run:

```bash
rg -n "b3b1f86d|4a5ab640|eyJ|api\.qriib\.dev/api/v4/rooms/[0-9a-f]" docs/Qriib-Meet-SDK-Blueprint.html
rg -n "livekit_client|meet_tool|package:qriib_meet/src" docs/Qriib-Meet-SDK-Blueprint.html
```

Expected: no matches. Then manually compare every listed public method and scope-boundary claim against the files read in Step 1.

- [ ] **Step 5: Commit the verified document source**

```bash
git add docs/Qriib-Meet-SDK-Blueprint.html
git commit -m "docs: add bilingual qriib meet blueprint source"
```

### Task 2: Apply the Blueprint visual system and diagrams

**Files:**
- Modify: `docs/Qriib-Meet-SDK-Blueprint.html`
- Read: `docs/Qriib-Meet-Engineering-Methodology.html`

**Consumes:** The content-complete HTML from Task 1 and the existing Qriib methodology HTML as a local visual reference.

**Produces:** Print-ready A4 pages with consistent bilingual typography, architecture diagram, visual flows, tables, and page footers.

- [ ] **Step 1: Define print-safe base layout**

Add `@page { size: A4; margin: 0; }`, a `.page` sized at `210mm × 297mm`, and page-break rules. Reuse the deep navy canvas, large background orbs, cyan outlined eyebrow, yellow section rule, white headings, and cyan/purple/coral emphasis palette from the methodology document.

- [ ] **Step 2: Define bilingual typography rules**

Set `lang="ar" dir="rtl"` at document level. Mark English identifiers, code blocks, resource names, and architecture flow labels with `dir="ltr"`, `text-align:left`, and a monospace-safe font where appropriate. Do not mirror technical paths or code.

- [ ] **Step 3: Add the architecture blueprint diagram**

Build an inline SVG or CSS diagram that conveys this verified flow:

```text
Flutter App
  → QriibMeetClient public facade
  → rooms | meetings | analytics | projects | recordings
  → signed Qriib REST API + embedded Qriib media engine
```

Add a bilingual caption that the public facade owns the consumer contract and the embedded engine is an implementation detail.

- [ ] **Step 4: Add the two numbered integration flow diagrams**

Render two visible flows with numbered cards and arrows:

```text
Room request → signed transport → Qriib API response → validate final_link → meetings.join
```

and

```text
fresh finalLink → internal parsing/session setup → QriibMeetingView route → connected media session → leave/disconnect returns to caller
```

Use only terms already verified in Task 1 and no private engine types.

- [ ] **Step 5: Perform visual and print validation**

Open the HTML in a browser or render a local preview. Check every page for: no clipped Arabic text; readable light-on-dark contrast; page footer and number; no table split in the middle of a critical row; and LTR code that remains readable inside RTL pages. Correct any layout defect in the HTML before conversion.

- [ ] **Step 6: Commit the visual system**

```bash
git add docs/Qriib-Meet-SDK-Blueprint.html
git commit -m "docs: style qriib meet blueprint PDF source"
```

### Task 3: Render, inspect, and deliver the PDF artifact

**Files:**
- Create: `docs/Qriib-Meet-SDK-Blueprint.pdf`
- Modify: `docs/Qriib-Meet-SDK-Blueprint.html` only if rendering inspection finds a defect

**Consumes:** Print-ready HTML from Task 2.

**Produces:** Final PDF and retained editable source, ready for leadership review.

- [ ] **Step 1: Render the HTML source to an A4 PDF**

Use an installed local HTML-to-PDF capability. Preserve background graphics, A4 page size, and zero browser-injected margins. Write the result exactly to:

```text
docs/Qriib-Meet-SDK-Blueprint.pdf
```

- [ ] **Step 2: Inspect the rendered pages**

Generate local page previews using the platform preview renderer, then inspect the cover, architecture page, one flow page, UI customization page, scope-boundary page, and final page. Confirm the visual design matches the Qriib reference style and Arabic/English directionality remains correct.

- [ ] **Step 3: Verify PDF metadata and artifact presence**

Run:

```bash
test -s docs/Qriib-Meet-SDK-Blueprint.pdf
test -s docs/Qriib-Meet-SDK-Blueprint.html
ls -lh docs/Qriib-Meet-SDK-Blueprint.html docs/Qriib-Meet-SDK-Blueprint.pdf
```

Expected: both non-empty files exist in `docs/`.

- [ ] **Step 4: Commit the final artifact**

```bash
git add docs/Qriib-Meet-SDK-Blueprint.html docs/Qriib-Meet-SDK-Blueprint.pdf
git commit -m "docs: publish qriib meet bilingual blueprint"
```

## Self-Review

- Spec coverage: Task 1 covers every required content section and accuracy rule; Task 2 covers the requested style, order, visual architecture, and bilingual layout; Task 3 produces and verifies both required deliverables.
- Placeholder scan: no task uses unresolved values or vague implementation language; all file paths, commands, diagrams, and output names are explicit.
- Consistency: the final artifact name is `Qriib-Meet-SDK-Blueprint.pdf` in every task; the HTML source remains at `docs/Qriib-Meet-SDK-Blueprint.html`.
