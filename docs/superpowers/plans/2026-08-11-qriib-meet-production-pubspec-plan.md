# Qriib Meet Production Pubspec Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Prepare `qriib_meet` version `1.0.0` metadata for a stable pub.dev release without publishing it.

**Architecture:** This is a metadata-only release-preparation change. `pubspec.yaml` remains the authoritative source for package identity, SDK floors, repository metadata, supported plugin platforms, and hosted dependency resolution; README and CHANGELOG communicate the identical release contract to developers.

**Tech Stack:** Dart Pub, Flutter, Markdown, existing Android/iOS Flutter plugin package.

## Global Constraints

- Set package version to `1.0.0`.
- Preserve `sdk: '>=3.6.0 <4.0.0'` and set `flutter: '>=3.27.0'`.
- Support Android and iOS only; do not claim web or desktop support.
- Do not modify runtime code, native plugin code, dependency constraints, license, or NOTICE.
- Do not run `dart pub publish`; validation is limited to `dart pub publish --dry-run`.

---

### Task 1: Set stable hosted-package metadata

**Files:**
- Modify: `qriib_meet/pubspec.yaml`

**Interfaces:**
- Consumes: pub.dev metadata fields and the existing Android/iOS plugin declaration.
- Produces: a `qriib_meet` 1.0.0 manifest with compatible SDK floors and discoverable repository metadata.

- [ ] **Step 1: Update the package identity and SDK floors**

Replace the top-level identity and environment fields with the following values while leaving all dependency entries unchanged:

```yaml
name: qriib_meet
description: Qriib Flutter SDK for room management and embedded video meetings.
version: 1.0.0
homepage: https://qriib.dev
repository: https://github.com/dev-KarimAhmed/devkit-flutter-sdk
issue_tracker: https://github.com/dev-KarimAhmed/devkit-flutter-sdk/issues
topics:
  - video
  - meetings
  - webrtc
  - flutter

environment:
  sdk: '>=3.6.0 <4.0.0'
  flutter: '>=3.27.0'
```

- [ ] **Step 2: Inspect the resolved manifest**

Run:

```bash
cd qriib_meet && dart pub get
```

Expected: dependency resolution succeeds with no path or git dependency errors.

- [ ] **Step 3: Commit the manifest update**

```bash
git add qriib_meet/pubspec.yaml
git commit -m "chore: prepare qriib meet 1.0.0 metadata"
```

### Task 2: Align hosted-package documentation with the stable release

**Files:**
- Modify: `qriib_meet/README.md`
- Modify: `qriib_meet/CHANGELOG.md`

**Interfaces:**
- Consumes: the `1.0.0` version and Android/iOS-only platform scope from Task 1.
- Produces: developer-facing installation and release notes matching the pubspec.

- [ ] **Step 1: Change the installation constraint in README**

Replace the installation example’s hosted dependency line with:

```yaml
qriib_meet: ^1.0.0
```

Retain the existing single-import integration guidance and the Android/iOS statement.

- [ ] **Step 2: Replace the changelog release heading and entries**

Use this release section at the top of `CHANGELOG.md`:

```markdown
## 1.0.0

- First stable hosted release of the Qriib Flutter SDK.
- Provides signed room-management APIs and an embedded Android/iOS meeting experience.
- Includes camera, microphone, participant, leave, and authorized end-for-everyone controls.
```

- [ ] **Step 3: Commit the documentation update**

```bash
git add qriib_meet/README.md qriib_meet/CHANGELOG.md
git commit -m "docs: prepare qriib meet 1.0.0 release notes"
```

### Task 3: Validate the hosted archive without publishing

**Files:**
- Verify: `qriib_meet/pubspec.yaml`
- Verify: `qriib_meet/README.md`
- Verify: `qriib_meet/CHANGELOG.md`

**Interfaces:**
- Consumes: the release metadata from Tasks 1 and 2.
- Produces: evidence that pub.dev accepts the package archive and that static analysis remains clean.

- [ ] **Step 1: Run hosted-package validation**

Run:

```bash
cd qriib_meet && dart pub publish --dry-run
```

Expected: output ends with `Package has 0 warnings.` and no publish transaction occurs.

- [ ] **Step 2: Run static analysis**

Run:

```bash
cd qriib_meet && flutter analyze
```

Expected: output reports `No issues found!`.

- [ ] **Step 3: Run the full package test suite**

Run:

```bash
cd qriib_meet && flutter test
```

Expected: all existing package tests pass.

- [ ] **Step 4: Confirm no unintended release files changed**

Run:

```bash
git status --short
```

Expected: only the intended package metadata/documentation files are part of the release-preparation commits; preserve unrelated user-owned files.
