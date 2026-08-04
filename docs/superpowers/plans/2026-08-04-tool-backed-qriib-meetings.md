# Tool-Backed Qriib Meetings Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace Qriib’s direct LiveKit meeting implementation with the embedded `vconnct-meeting-tool`.

**Architecture:** `QriibMeetings.join` will adapt a V.cloud `finalLink` into `meet_tool`’s `MeetingIntegrationDataModel` and navigate to `ConnectMeet`. A small internal parser owns link-query extraction and JWT payload decoding. The old Qriib-owned LiveKit engine, meeting view, session wrapper, configuration API, and their tests are removed from the active package so `qriib_meet` has no direct LiveKit dependency.

**Tech Stack:** Flutter, `meet_tool` path dependency, Dart `dart:convert`, `flutter_test`.

## Global Constraints

- Replace `livekit_client` in `qriib_meet/pubspec.yaml` with `meet_tool: path: ../vconnct-meeting-tool`.
- Keep `QriibMeetings.join(context: ..., finalLink: ...)` as the consuming app’s entry point.
- `finalLink` supplies `fullToken` through its required `token` query parameter.
- JWT decode failure maps `tool_token`, `livkit_token`, and `chat_token` to empty strings, matching the control-panel convention.
- `ConnectMeet` is pushed with `embedded: true`; the tool owns pre-join, permissions, media, participants, and meeting UI.
- Remove the `configuration` argument from `QriibMeetings.join`; do not leave an ignored configuration parameter.
- The local path dependency makes this form of `qriib_meet` non-publishable to pub.dev.

---

## File Structure

- Modify: `qriib_meet/pubspec.yaml` — replace direct LiveKit package with `meet_tool`.
- Modify: `qriib_meet/lib/qriib_meet.dart` — remove exports of Qriib-owned meeting view/configuration.
- Modify: `qriib_meet/lib/src/engine/final_link_parser.dart` — expose tool credentials parsed from a final link.
- Modify: `qriib_meet/lib/src/meetings/qriib_meetings.dart` — create `MeetingIntegrationDataModel` and push `ConnectMeet`.
- Delete: `qriib_meet/lib/src/engine/media_meeting_engine.dart` — direct LiveKit connection implementation.
- Delete: `qriib_meet/lib/src/engine/meeting_engine.dart` — direct LiveKit engine contract.
- Delete: `qriib_meet/lib/src/engine/meeting_screen.dart` — Qriib-owned premium meeting UI.
- Delete: `qriib_meet/lib/src/meetings/qriib_meeting_configuration.dart` — configuration for the removed UI.
- Delete: `qriib_meet/lib/src/meetings/qriib_meeting_session.dart` — adapter around the removed engine.
- Delete: `qriib_meet/test/engine/meeting_engine_contract_test.dart`
- Delete: `qriib_meet/test/engine/meeting_screen_test.dart`
- Delete: `qriib_meet/test/meetings/qriib_meeting_configuration_test.dart`
- Modify: `qriib_meet/test/meetings/qriib_meetings_test.dart` — test the public `join` signature and parser-facing behaviour without invoking platform plugins.
- Create: `qriib_meet/test/engine/final_link_parser_test.dart` — token extraction and invalid-JWT mapping.

### Task 1: Tool credential parser

**Files:**
- Modify: `qriib_meet/lib/src/engine/final_link_parser.dart`
- Create: `qriib_meet/test/engine/final_link_parser_test.dart`

**Interfaces:**
- Produces `ToolMeetingCredentials` with `fullToken`, `toolToken`, `liveKitToken`, and `chatToken` string fields.
- Produces `const FinalLinkParser().parseForTool(String finalLink) -> ToolMeetingCredentials`.

- [ ] **Step 1: Write the failing parser tests**

```dart
test('extracts full and nested tool credentials from a final link', () {
  final outer = _jwt({
    'tool_token': 'tool',
    'livkit_token': 'livekit',
    'chat_token': 'chat',
  });

  final result = const FinalLinkParser().parseForTool(
    'https://meet.example/join?token=$outer',
  );

  expect(result.fullToken, outer);
  expect(result.toolToken, 'tool');
  expect(result.liveKitToken, 'livekit');
  expect(result.chatToken, 'chat');
});

String _jwt(Map<String, Object> payload) {
  final encoded = base64Url
      .encode(utf8.encode(jsonEncode(payload)))
      .replaceAll('=', '');
  return 'header.$encoded.signature';
}

test('returns empty nested credentials for a malformed JWT token', () {
  final result = const FinalLinkParser().parseForTool(
    'https://meet.example/join?token=not-a-jwt',
  );

  expect(result.fullToken, 'not-a-jwt');
  expect(result.toolToken, isEmpty);
  expect(result.liveKitToken, isEmpty);
  expect(result.chatToken, isEmpty);
});
```

- [ ] **Step 2: Run the parser tests to verify they fail**

Run: `flutter test test/engine/final_link_parser_test.dart`

Expected: FAIL because `parseForTool` and `ToolMeetingCredentials` do not exist.

- [ ] **Step 3: Implement minimal parser behaviour**

Add `ToolMeetingCredentials`. `parseForTool` must parse the URL, throw `QriibMeetException.invalidMeetingLink()` when `token` is absent/empty, then base64url-decode payload segment two. Catch only nested-payload decode errors and return empty nested tokens while retaining `fullToken`.

```dart
return ToolMeetingCredentials(
  fullToken: fullToken,
  toolToken: payload['tool_token'] as String? ?? '',
  liveKitToken: payload['livkit_token'] as String? ?? '',
  chatToken: payload['chat_token'] as String? ?? '',
);
```

- [ ] **Step 4: Run parser tests to verify they pass**

Run: `flutter test test/engine/final_link_parser_test.dart`

Expected: PASS.

- [ ] **Step 5: Commit the parser**

```bash
git add qriib_meet/lib/src/engine/final_link_parser.dart qriib_meet/test/engine/final_link_parser_test.dart
git commit -m "feat: parse tool meeting credentials"
```

### Task 2: Replace the meeting route and dependency

**Files:**
- Modify: `qriib_meet/pubspec.yaml`
- Modify: `qriib_meet/lib/src/meetings/qriib_meetings.dart`
- Modify: `qriib_meet/test/meetings/qriib_meetings_test.dart`

**Interfaces:**
- Consumes `FinalLinkParser.parseForTool` and `ToolMeetingCredentials` from Task 1.
- `QriibMeetings.join` signature is exactly:

```dart
Future<void> join({
  required BuildContext context,
  required String finalLink,
  String? userName,
  String? userImage,
  VoidCallback? onDisconnected,
});
```

- [ ] **Step 1: Write the failing API-contract test**

```dart
test('join no longer accepts the retired Qriib meeting configuration', () {
  final Future<void> Function({
    required BuildContext context,
    required String finalLink,
    String? userName,
    String? userImage,
    VoidCallback? onDisconnected,
  }) join = QriibMeetings().join;

  expect(join, isNotNull);
});
```

- [ ] **Step 2: Run the contract test to verify it fails**

Run: `flutter test test/meetings/qriib_meetings_test.dart`

Expected: FAIL because the current method accepts `QriibMeetingConfiguration? configuration`.

- [ ] **Step 3: Implement the tool route**

In `pubspec.yaml`, remove `livekit_client` and add the local `meet_tool` dependency. In `join`, parse credentials then make this model and route:

```dart
final data = MeetingIntegrationDataModel(
  userName: userName,
  roomName: '',
  userImage: userImage,
  langCode: 'en',
  lkToken: credentials.liveKitToken,
  fullToken: credentials.fullToken,
  toolToken: credentials.toolToken,
  chatToken: credentials.chatToken,
  invitationLink: '',
  isProUser: true,
);
await Navigator.of(context).push<void>(
  MaterialPageRoute<void>(
    builder: (_) => ConnectMeet(
      embedded: true,
      meetingIntegrationDataModel: data,
    ),
  ),
);
onDisconnected?.call();
```

Remove Qriib-owned permission requests: the tool performs media permission and pre-join handling.

- [ ] **Step 4: Run dependency resolution and the contract test**

Run:

```bash
flutter pub get
flutter test test/meetings/qriib_meetings_test.dart
```

Expected: dependency resolution succeeds and the test passes.

- [ ] **Step 5: Commit the dependency and route**

```bash
git add qriib_meet/pubspec.yaml qriib_meet/pubspec.lock qriib_meet/lib/src/meetings/qriib_meetings.dart qriib_meet/test/meetings/qriib_meetings_test.dart
git commit -m "feat: use meeting tool for Qriib joins"
```

### Task 3: Remove retired Qriib-owned LiveKit surface

**Files:**
- Modify: `qriib_meet/lib/qriib_meet.dart`
- Delete: `qriib_meet/lib/src/engine/media_meeting_engine.dart`
- Delete: `qriib_meet/lib/src/engine/meeting_engine.dart`
- Delete: `qriib_meet/lib/src/engine/meeting_screen.dart`
- Delete: `qriib_meet/lib/src/meetings/qriib_meeting_configuration.dart`
- Delete: `qriib_meet/lib/src/meetings/qriib_meeting_session.dart`
- Delete: `qriib_meet/test/engine/meeting_engine_contract_test.dart`
- Delete: `qriib_meet/test/engine/meeting_screen_test.dart`
- Delete: `qriib_meet/test/meetings/qriib_meeting_configuration_test.dart`

**Interfaces:**
- `package:qriib_meet/qriib_meet.dart` exports room APIs, meetings APIs, exceptions, and `QriibMeetClient`; it does not export `QriibMeetingView` or `QriibMeetingConfiguration`.

- [ ] **Step 1: Remove old source and exports**

Use `apply_patch` to delete the listed files. Remove their exports from `lib/qriib_meet.dart`. Do not delete room APIs, `QriibMeetClient`, `QriibMeetException`, or `QriibMeetings`.

- [ ] **Step 2: Verify the clean package**

Run:

```bash
flutter test
flutter analyze
rg -n "package:livekit_client|livekit_client:" lib pubspec.yaml
```

Expected: tests/analyzer pass and the ripgrep command returns no matches.

- [ ] **Step 3: Commit retired-surface removal**

```bash
git add -A qriib_meet/lib qriib_meet/test
git commit -m "refactor: retire direct Qriib LiveKit meeting surface"
```

### Task 4: Verify consumer app integration

**Files:**
- Modify only generated lock files if `flutter pub get` changes them.
- Do not modify: `v4_simple_testapp/lib/features/rooms/create_quick_video_room_page.dart`.

**Interfaces:**
- The existing consumer call remains:

```dart
await widget.client.meetings.join(context: context, finalLink: finalLink);
```

- [ ] **Step 1: Resolve consumer dependencies**

Run: `flutter pub get`

Expected: the local `meet_tool` dependency resolves in the workspace.

- [ ] **Step 2: Run final consumer verification**

Run:

```bash
flutter test
flutter analyze
flutter build apk --debug
```

Expected: all commands finish successfully. The quick-video room page continues to compile without a call-site change.

- [ ] **Step 3: Commit consumer lockfile changes only if created**

```bash
git add v4_simple_testapp/pubspec.lock
git commit -m "chore: resolve tool-backed meeting dependency"
```
