# Project update fields Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Support valid Project update bodies in `qriib_meet` and expose every documented top-level field in the test app.

**Architecture:** `QriibProjects` maps typed top-level optional fields to the exact API JSON keys. The app provides simple optional inputs and validates generic JSON containers locally before forwarding them to the SDK.

**Tech Stack:** Flutter/Dart, Dio, flutter_test.

## Global Constraints

- `updateProject` remains signed with organization credentials.
- Do not invent schemas inside `room_features` or `default_lock_settings`.
- Omit null fields and reject an all-null update locally.

---

### Task 1: Add typed SDK update fields

**Files:**
- Modify: `qriib_meet/lib/src/projects/qriib_projects.dart`
- Modify: `qriib_meet/test/projects/qriib_projects_test.dart`

**Interfaces:**
- Produces `updateProject({required String projectId, bool? defaultProject, String? webhookUrl, String? logoutUrl, List<Map<String, dynamic>>? roomFeatures, Map<String, dynamic>? defaultLockSettings})`.

- [ ] **Step 1: Write failing serialization tests**

```dart
await projects.updateProject(
  projectId: 'project-1',
  defaultProject: true,
  webhookUrl: 'https://example.test/webhook',
  roomFeatures: const [{'chat': true}],
  defaultLockSettings: const {'locked': true},
);
expect(jsonDecode(captured.data as String), {
  'default_project': true,
  'webhook_url': 'https://example.test/webhook',
  'room_features': [{'chat': true}],
  'default_lock_settings': {'locked': true},
});
```

Add a test expecting `QriibMeetException` before the transport runs when only `projectId` is supplied.

- [ ] **Step 2: Run the project tests to verify failure**

Run: `cd qriib_meet && flutter test test/projects/qriib_projects_test.dart`

Expected: FAIL because the new arguments do not exist and the old method sends `{}`.

- [ ] **Step 3: Implement field mapping and local empty-update validation**

Build the request body from non-null named arguments, throw `QriibMeetException('Provide at least one project update field.')` for an empty body, and send the body via the existing signed organization-scoped request.

- [ ] **Step 4: Run focused tests and analyzer**

Run: `cd qriib_meet && dart format lib test && flutter test test/projects/qriib_projects_test.dart && flutter analyze`

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add qriib_meet/lib/src/projects/qriib_projects.dart qriib_meet/test/projects/qriib_projects_test.dart
git commit -m "feat: support project update fields"
```

### Task 2: Add Update Project test-app controls

**Files:**
- Modify: `v4_simple_testapp/lib/features/projects/update_project_page.dart`
- Test: `v4_simple_testapp/test/widget_test.dart`

**Interfaces:**
- Consumes the expanded `QriibProjects.updateProject` method.
- Produces optional default-project, webhook URL, logout URL, room-features JSON, and default-lock-settings JSON inputs.

- [ ] **Step 1: Write a failing page widget assertion**

```dart
expect(find.text('Default project'), findsOneWidget);
expect(find.text('Webhook URL'), findsOneWidget);
expect(find.text('Logout URL'), findsOneWidget);
expect(find.text('Room features JSON'), findsOneWidget);
expect(find.text('Default lock settings JSON'), findsOneWidget);
```

- [ ] **Step 2: Run the widget test to verify failure**

Run: `cd v4_simple_testapp && flutter test test/widget_test.dart`

Expected: FAIL because the Update Project page currently exposes only Project ID.

- [ ] **Step 3: Implement optional controls and JSON validation**

Use a three-value selector for `defaultProject` (unset/true/false), text fields for the URLs, and multiline text fields for JSON. Decode JSON only when non-blank; require `List<Map>` for room features and `Map<String, dynamic>` for lock settings; throw a clear `QriibMeetException` otherwise.

- [ ] **Step 4: Run app verification**

Run: `cd v4_simple_testapp && dart format lib test && flutter analyze && flutter test`

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add v4_simple_testapp/lib/features/projects/update_project_page.dart v4_simple_testapp/test/widget_test.dart
git commit -m "feat: add project update controls"
```

## Plan self-review

- SDK mapping, local validation, test-app controls, JSON validation, and tests each have a dedicated task.
- Every type and API key matches the written design.
