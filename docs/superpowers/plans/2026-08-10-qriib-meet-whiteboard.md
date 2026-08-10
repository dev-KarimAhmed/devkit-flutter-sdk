# Qriib Meet Whiteboard Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a secure, backend-backed collaborative Whiteboard action to an active Qriib meeting without shipping privileged Whiteboard credentials in `qriib_meet`.

**Architecture:** `QriibMeetings.join` already has the decoded tool access token from the V.cloud final link. It will pass that token only to a private `QriibWhiteboardClient`, which requests a short-lived board session from the Whiteboard backend. A public Qriib session/view façade presents the returned URL in a private WebView route; the backend remains responsible for identity, permissions, persistence, and real-time synchronization.

**Tech Stack:** Flutter, Dio, `webview_flutter`, existing `QriibApiTransport`, existing final-link parser, `flutter_test`.

## Global Constraints

- The backend, not Flutter, owns board state, real-time synchronization, identity, edit/clear permissions, and token signing.
- Do not ship a Whiteboard JWT secret, Whiteboard API key, path dependency, or Git dependency in `qriib_meet`.
- Do not copy the existing tool's local HS256 JWT signing or privileged config-update client.
- Keep all public symbols Qriib-neutral; do not export WebView/Dio/vendor types.
- Initial functionality is: open/close, view, pen/colour/eraser/clear as the server-authorized embedded board supports them; shapes, text, images, laser, pages, and native bridge controls are out of scope.
- The backend session endpoint is a hard prerequisite. Do not substitute a local unsigned URL or local token generation if it is unavailable.
- Keep the package publishable: hosted dependencies only, and preserve the existing no-tool/no-engine-public-export checks.

---

## File structure

| File | Responsibility |
| --- | --- |
| `qriib_meet/lib/src/whiteboard/qriib_whiteboard_models.dart` | Public-neutral value types for display preferences, server capabilities, and opaque session data. |
| `qriib_meet/lib/src/whiteboard/qriib_whiteboard_exception.dart` | Whiteboard-specific Qriib exception. |
| `qriib_meet/lib/src/whiteboard/qriib_whiteboard_client.dart` | Private bearer-authenticated request to `POST /api/session` and safe response/error conversion. |
| `qriib_meet/lib/src/whiteboard/qriib_whiteboard_view.dart` | Full-screen WebView route, loading/retry/error UI, capability-driven presentation. |
| `qriib_meet/lib/src/meetings/qriib_meeting_session.dart` | Add `openWhiteboard` to the Qriib meeting session and retain required private meeting credentials. |
| `qriib_meet/lib/src/meetings/qriib_meetings.dart` | Construct the private Whiteboard client from final-link credentials and forward the room/user preferences. |
| `qriib_meet/lib/src/meetings/qriib_meeting_view.dart` | Add a Whiteboard control and route lifecycle behavior. |
| `qriib_meet/lib/qriib_meet.dart` | Export only Qriib Whiteboard options, session, view, and exceptions. |
| `qriib_meet/pubspec.yaml` | Add only hosted `webview_flutter`. |
| `qriib_meet/test/whiteboard/...` | Unit and widget coverage of request/auth/error/capability/navigation behavior. |
| `qriib_meet/README.md` | Document `roomId` requirement, backend behavior, permissions, and no-secret setup. |

## Task 1: Confirm the backend session contract before client work

**Files:**
- Modify: `docs/superpowers/specs/2026-08-10-qriib-meet-whiteboard-design.md` only if the backend supplies a materially different confirmed contract.
- Test: a staging/manual contract request against the Whiteboard backend.

**Consumes:** the approved secure Whiteboard design.

**Produces:** a confirmed staging endpoint compatible with this exact exchange:

```http
POST https://whiteboard.dragonteam.dev/api/session
Authorization: Bearer <tool-token>
Content-Type: application/json
```

```json
{
  "room_id": "room-1",
  "name": "Ada",
  "theme": "dark",
  "language": "en"
}
```

```json
{
  "whiteboard_url": "https://whiteboard.dragonteam.dev/#token=<token>",
  "expires_at": "2026-08-10T12:00:00Z",
  "can_edit": true,
  "can_clear": true
}
```

- [ ] **Step 1: Obtain a non-production meeting tool token and room ID from the existing room API.**

- [ ] **Step 2: Send the session request without any API key or signing secret.**

  Run:

  ```bash
  curl --fail-with-body -X POST 'https://whiteboard.dragonteam.dev/api/session' \
    -H 'Authorization: Bearer <tool-token>' \
    -H 'Content-Type: application/json' \
    --data '{"room_id":"<room-id>","name":"Whiteboard QA","theme":"dark","language":"en"}'
  ```

  Expected: HTTP `200`; the response contains a non-empty `whiteboard_url`,
  ISO-8601 `expires_at`, and boolean `can_edit`/`can_clear` values.

- [ ] **Step 3: Validate security behavior with the backend.**

  Expected: missing/invalid bearer tokens return `401` or `403`; a view-only
  participant receives `can_edit: false`; the returned URL works only until
  its expiry; the backend ignores any client attempt to claim an editor or
  another user identity.

- [ ] **Step 4: Record only a contract change, not secrets, if the confirmed API differs.**

  Update the design specification with exact request/response field names and
  status codes. Never commit a token, URL fragment token, API key, or secret.

- [ ] **Step 5: Commit the contract confirmation document if it changed.**

  ```bash
  git add docs/superpowers/specs/2026-08-10-qriib-meet-whiteboard-design.md
  git commit -m "docs: confirm whiteboard session contract"
  ```

## Task 2: Add neutral Whiteboard domain types and exception

**Files:**
- Create: `qriib_meet/lib/src/whiteboard/qriib_whiteboard_models.dart`
- Create: `qriib_meet/lib/src/whiteboard/qriib_whiteboard_exception.dart`
- Modify: `qriib_meet/lib/qriib_meet.dart`
- Test: `qriib_meet/test/whiteboard/qriib_whiteboard_models_test.dart`

**Consumes:** the confirmed session response from Task 1.

**Produces:**

```dart
enum QriibWhiteboardTheme { system, light, dark }

class QriibWhiteboardOptions {
  const QriibWhiteboardOptions({
    this.theme = QriibWhiteboardTheme.system,
    this.languageCode,
  });
  final QriibWhiteboardTheme theme;
  final String? languageCode;
}

class QriibWhiteboardSession {
  const QriibWhiteboardSession({
    required Uri url,
    required DateTime expiresAt,
    required bool canEdit,
    required bool canClear,
  });
}

class QriibWhiteboardException extends QriibMeetException {
  const QriibWhiteboardException(super.message);
}
```

- [ ] **Step 1: Write failing model tests.**

  ```dart
  test('keeps server capabilities and expiry in an immutable session', () {
    final session = QriibWhiteboardSession(
      url: Uri.parse('https://whiteboard.example/#token=test'),
      expiresAt: DateTime.utc(2026, 8, 10, 12),
      canEdit: false,
      canClear: false,
    );

    expect(session.canEdit, isFalse);
    expect(session.canClear, isFalse);
    expect(session.expiresAt, DateTime.utc(2026, 8, 10, 12));
  });
  ```

- [ ] **Step 2: Run the test and confirm it fails because the public types do not exist.**

  Run: `flutter test test/whiteboard/qriib_whiteboard_models_test.dart`

  Expected: compilation failure naming `QriibWhiteboardSession`.

- [ ] **Step 3: Create the immutable types and neutral exception.**

  Implement `QriibWhiteboardSession` with `url`, `expiresAt`, `canEdit`, and
  `canClear` getters. Do not include bearer tokens, API keys, or raw backend
  response maps in public fields. Export these files from `lib/qriib_meet.dart`.

- [ ] **Step 4: Run the focused test and public boundary test.**

  Run:

  ```bash
  dart format lib/src/whiteboard test/whiteboard
  flutter test test/whiteboard/qriib_whiteboard_models_test.dart test/public_api_boundary_test.dart
  ```

  Expected: PASS.

- [ ] **Step 5: Commit the public-neutral model layer.**

  ```bash
  git add qriib_meet/lib/qriib_meet.dart qriib_meet/lib/src/whiteboard qriib_meet/test/whiteboard/qriib_whiteboard_models_test.dart
  git commit -m "feat: add qriib whiteboard models"
  ```

## Task 3: Implement the private, bearer-authenticated session client

**Files:**
- Create: `qriib_meet/lib/src/whiteboard/qriib_whiteboard_client.dart`
- Test: `qriib_meet/test/whiteboard/qriib_whiteboard_client_test.dart`

**Consumes:** `QriibWhiteboardOptions`, `QriibWhiteboardSession`,
`QriibWhiteboardException`, and the Task 1 session contract.

**Produces:** private interface:

```dart
abstract interface class QriibWhiteboardSessionRequester {
  Future<QriibWhiteboardSession> createSession({
    required String meetingAccessToken,
    required String roomId,
    required String name,
    required QriibWhiteboardOptions options,
  });
}
```

- [ ] **Step 1: Write failing HTTP contract tests using an intercepted `Dio`.**

  ```dart
  test('posts the session request with a bearer token and no privileged key', () async {
    final captured = await captureWhiteboardRequest((client) => client.createSession(
      meetingAccessToken: 'tool-token',
      roomId: 'room-1',
      name: 'Ada',
      options: const QriibWhiteboardOptions(
        theme: QriibWhiteboardTheme.dark,
        languageCode: 'ar',
      ),
    ));

    expect(captured.method, 'POST');
    expect(captured.uri.path, '/api/session');
    expect(captured.headers['authorization'], 'Bearer tool-token');
    expect(captured.headers.containsKey('x-api-key'), isFalse);
    expect(captured.data, {
      'room_id': 'room-1', 'name': 'Ada', 'theme': 'dark', 'language': 'ar',
    });
  });
  ```

  Add tests that parse a valid response, reject missing/invalid URL, reject
  missing/invalid expiry/capability fields, and translate a `403` response
  message to `QriibWhiteboardException` without retaining headers in its text.

- [ ] **Step 2: Run the client tests and confirm they fail because the client is absent.**

  Run: `flutter test test/whiteboard/qriib_whiteboard_client_test.dart`

  Expected: compilation failure naming `QriibWhiteboardSessionRequester`.

- [ ] **Step 3: Implement the smallest private Dio client.**

  Use `Dio(BaseOptions(baseUrl: whiteboardBaseUrl))` and call:

  ```dart
  dio.post<Map<String, dynamic>>(
    '/api/session',
    data: <String, dynamic>{
      'room_id': roomId,
      'name': name,
      'theme': _themeValue(options.theme),
      'language': options.languageCode ?? 'en',
    },
    options: Options(headers: {'Authorization': 'Bearer $meetingAccessToken'}),
  );
  ```

  Validate `whiteboard_url` with `Uri.tryParse`, parse `expires_at` with
  `DateTime.tryParse`, and require both boolean capability fields. Convert
  all malformed responses and `DioException`s to `QriibWhiteboardException`.
  Do not attach a logging interceptor and never include the token in an error.

- [ ] **Step 4: Run the client test suite.**

  Run:

  ```bash
  dart format lib/src/whiteboard/qriib_whiteboard_client.dart test/whiteboard/qriib_whiteboard_client_test.dart
  flutter test test/whiteboard/qriib_whiteboard_client_test.dart
  ```

  Expected: PASS.

- [ ] **Step 5: Commit the private session client.**

  ```bash
  git add qriib_meet/lib/src/whiteboard/qriib_whiteboard_client.dart qriib_meet/test/whiteboard/qriib_whiteboard_client_test.dart
  git commit -m "feat: request secure whiteboard sessions"
  ```

## Task 4: Integrate Whiteboard opening with the Qriib meeting session

**Files:**
- Modify: `qriib_meet/lib/src/meetings/qriib_meeting_session.dart`
- Modify: `qriib_meet/lib/src/meetings/qriib_meetings.dart`
- Test: `qriib_meet/test/meetings/qriib_meetings_test.dart`
- Test: `qriib_meet/test/whiteboard/qriib_meeting_whiteboard_test.dart`

**Consumes:** Task 2 public types and Task 3 private requester.

**Produces:** expanded session interface:

```dart
abstract class QriibMeetingSession {
  Future<QriibWhiteboardSession> openWhiteboard({
    required String roomId,
    required String userName,
    QriibWhiteboardOptions options = const QriibWhiteboardOptions(),
  });
}
```

- [ ] **Step 1: Write failing session tests.**

  ```dart
  test('uses the decoded tool token only inside the whiteboard requester', () async {
    final requester = FakeWhiteboardRequester();
    final session = createFakeMeetingSession(
      whiteboardRequester: requester,
      meetingAccessToken: 'tool-token',
    );

    await session.openWhiteboard(roomId: 'room-1', userName: 'Ada');

    expect(requester.lastMeetingAccessToken, 'tool-token');
    expect(requester.lastRoomId, 'room-1');
  });

  test('rejects a Whiteboard open when roomId is empty', () async {
    await expectLater(
      session.openWhiteboard(roomId: '', userName: 'Ada'),
      throwsA(isA<QriibWhiteboardException>()),
    );
  });
  ```

  Add a signature test confirming `QriibMeetings.join` still accepts existing
  arguments and adds only an optional `whiteboardOptions` parameter.

- [ ] **Step 2: Run the focused tests and confirm the API is absent.**

  Run:

  ```bash
  flutter test test/whiteboard/qriib_meeting_whiteboard_test.dart test/meetings/qriib_meetings_test.dart
  ```

  Expected: compilation failure naming `openWhiteboard`.

- [ ] **Step 3: Wire the private client through the meeting lifecycle.**

  In `QriibMeetings.join`, retain the parser's `toolToken` privately and
  construct a `QriibWhiteboardSessionRequester` with the configured
  Whiteboard base URL. Pass the requester, `toolToken`, supplied `userName`
  (fallback `'Guest'` only for display), and default `whiteboardOptions` into
  the private meeting session. `openWhiteboard` must reject an empty `roomId`
  or token before issuing a request. It must never expose `toolToken` through
  `QriibMeetingSession` state or public models.

- [ ] **Step 4: Run the focused integration tests.**

  Run:

  ```bash
  dart format lib/src/meetings test/meetings/qriib_meetings_test.dart test/whiteboard/qriib_meeting_whiteboard_test.dart
  flutter test test/whiteboard/qriib_meeting_whiteboard_test.dart test/meetings/qriib_meetings_test.dart
  ```

  Expected: PASS.

- [ ] **Step 5: Commit the meeting-session integration.**

  ```bash
  git add qriib_meet/lib/src/meetings/qriib_meeting_session.dart qriib_meet/lib/src/meetings/qriib_meetings.dart qriib_meet/test/meetings/qriib_meetings_test.dart qriib_meet/test/whiteboard/qriib_meeting_whiteboard_test.dart
  git commit -m "feat: connect meetings to whiteboard sessions"
  ```

## Task 5: Add the private WebView route and meeting toolbar action

**Files:**
- Modify: `qriib_meet/pubspec.yaml`
- Create: `qriib_meet/lib/src/whiteboard/qriib_whiteboard_view.dart`
- Modify: `qriib_meet/lib/src/meetings/qriib_meeting_view.dart`
- Modify: `qriib_meet/lib/qriib_meet.dart`
- Test: `qriib_meet/test/whiteboard/qriib_whiteboard_view_test.dart`
- Test: `qriib_meet/test/meetings/qriib_meeting_view_test.dart`

**Consumes:** `QriibMeetingSession.openWhiteboard` and
`QriibWhiteboardSession` from Task 4.

**Produces:** a public `QriibWhiteboardView` with a Qriib-only constructor and
a visible Whiteboard action in `QriibMeetingView` whenever `roomId` is present.

- [ ] **Step 1: Add failing widget tests using a fake session.**

  ```dart
  testWidgets('opens the whiteboard route and returns to the connected meeting',
      (tester) async {
    final session = FakeMeetingSession.withWhiteboard();
    await tester.pumpWidget(MaterialApp(
      home: QriibMeetingView(session: session, roomId: 'room-1'),
    ));

    await tester.tap(find.byTooltip('Open whiteboard'));
    await tester.pumpAndSettle();
    expect(find.byType(QriibWhiteboardView), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(QriibMeetingView), findsOneWidget);
    expect(session.leaveCalls, 0);
  });
  ```

  Add tests that hide the action when `roomId` is absent, show a retryable
  `QriibWhiteboardException` message, and render a read-only status when
  `canEdit` is false. The WebView itself is not pumped in widget tests; inject
  a package-private child builder for the test seam.

- [ ] **Step 2: Run the widget tests and confirm they fail because the route/action do not exist.**

  Run:

  ```bash
  flutter test test/whiteboard/qriib_whiteboard_view_test.dart test/meetings/qriib_meeting_view_test.dart
  ```

  Expected: compilation failure naming `QriibWhiteboardView` or no matching
  Whiteboard tooltip.

- [ ] **Step 3: Add `webview_flutter` and implement the route.**

  Add the hosted dependency:

  ```yaml
  webview_flutter: ^4.10.0
  ```

  `QriibWhiteboardView` must:

  - create a `WebViewController` with unrestricted JavaScript;
  - load only the server-returned HTTPS `session.url`;
  - show a loading indicator until `onPageFinished`;
  - show a safe retry screen on main-frame load errors or expired sessions;
  - expose Back/AppBar behavior that only pops the board route;
  - display a read-only Qriib label when `session.canEdit` is false.

  Add the `Icons.draw_outlined` toolbar action with tooltip `Open whiteboard`
  before the leave control. While a session request is pending, disable only
  that action. On a `QriibWhiteboardException`, show a Material snackbar with
  its message and keep the meeting connected.

- [ ] **Step 4: Run widget and public-boundary tests.**

  Run:

  ```bash
  flutter pub get
  dart format lib/src/whiteboard/qriib_whiteboard_view.dart lib/src/meetings/qriib_meeting_view.dart test/whiteboard test/meetings/qriib_meeting_view_test.dart
  flutter test test/whiteboard/qriib_whiteboard_view_test.dart test/meetings/qriib_meeting_view_test.dart test/public_api_boundary_test.dart
  ```

  Expected: PASS and no test exposes a WebView/Dio/vendor type through
  `package:qriib_meet/qriib_meet.dart`.

- [ ] **Step 5: Commit the route and toolbar action.**

  ```bash
  git add qriib_meet/pubspec.yaml qriib_meet/pubspec.lock qriib_meet/lib/qriib_meet.dart qriib_meet/lib/src/whiteboard/qriib_whiteboard_view.dart qriib_meet/lib/src/meetings/qriib_meeting_view.dart qriib_meet/test/whiteboard qriib_meet/test/meetings/qriib_meeting_view_test.dart
  git commit -m "feat: add meeting whiteboard view"
  ```

## Task 6: Document, verify publishing boundaries, and run device checks

**Files:**
- Modify: `qriib_meet/README.md`
- Modify: `qriib_meet/test/public_api_boundary_test.dart`
- Test: `qriib_meet/test/public_api_boundary_test.dart`

**Consumes:** the completed Whiteboard client, session, and view.

**Produces:** a developer-readable integration guide and verified hosted
package boundary.

- [ ] **Step 1: Write failing package-boundary assertions.**

  ```dart
  test('whiteboard implementation ships no privileged secret literals', () {
    for (final file in dartFilesUnderLib()) {
      final source = file.readAsStringSync();
      expect(source, isNot(contains('whiteboardJwtSecret')), reason: file.path);
      expect(source, isNot(contains('whiteboardApiKey')), reason: file.path);
      expect(source, isNot(contains('package:meet_tool')), reason: file.path);
    }
  });
  ```

  Extend the public-library assertion to confirm no `webview_flutter` or Dio
  import is exported by `lib/qriib_meet.dart`.

- [ ] **Step 2: Run the boundary test and confirm it fails before the new assertions are satisfied.**

  Run: `flutter test test/public_api_boundary_test.dart`

  Expected: failure until the test helper and public exports are corrected.

- [ ] **Step 3: Update README with the exact meeting invocation and requirement.**

  Add this example and accompanying text:

  ```dart
  await client.meetings.join(
    context: context,
    finalLink: response['final_link'] as String,
    roomId: response['room_id'] as String,
    userName: 'Ada',
  );
  ```

  State explicitly that the Whiteboard button requires `roomId`, the backend
  issues the short-lived board session, view-only/edit access is backend
  controlled, no Whiteboard secret belongs in the mobile app, and closing the
  board returns to the meeting.

- [ ] **Step 4: Run full package verification.**

  Run:

  ```bash
  dart format lib test
  flutter analyze
  flutter test
  flutter pub publish --dry-run
  ```

  Expected: all checks succeed; publish dry-run reports no path/Git dependency
  or secret-related packaging blocker.

- [ ] **Step 5: Run device-level verification against staging.**

  On both Android and iOS, join the same room as editor and viewer. Verify
  synchronized pen/colour/eraser behavior, denied viewer mutations, authorized
  clear behavior, session-expiry retry, and back navigation to an active
  camera/microphone meeting.

- [ ] **Step 6: Commit documentation and validation.**

  ```bash
  git add qriib_meet/README.md qriib_meet/test/public_api_boundary_test.dart qriib_meet/pubspec.lock
  git commit -m "docs: document secure meeting whiteboard"
  ```

## Self-review

- **Spec coverage:** Task 1 implements the required backend gate; Tasks 2–5
  implement neutral public Qriib types, server-session creation, active-meeting
  navigation, view-only/edit capability treatment, and safe error handling;
  Task 6 covers docs, publishing, and Android/iOS validation.
- **No frontend-only behavior:** every client action starts with a server-issued
  session; no task draws or syncs canvas data in Flutter.
- **No secret leakage:** Task 3 sends only the existing short-lived meeting
  access token and Task 6 scans for the old secret/key identifiers.
- **Type consistency:** `QriibWhiteboardOptions`, `QriibWhiteboardSession`,
  `QriibWhiteboardException`, and `openWhiteboard` are defined in Task 2/4 and
  used consistently by later tasks.
- **Scope boundary:** no task adds Whiteboard V2 advanced-editor controls or
  copies the tool's signing/config client.
