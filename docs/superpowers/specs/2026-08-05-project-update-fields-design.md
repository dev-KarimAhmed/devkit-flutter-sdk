# Project update fields design

## Goal

Make `QriibProjects.updateProject` send a valid update body instead of `{}` and
let the test app exercise every top-level field documented by the API.

## Public API

```dart
Future<Map<String, dynamic>> updateProject({
  required String projectId,
  bool? defaultProject,
  String? webhookUrl,
  String? logoutUrl,
  List<Map<String, dynamic>>? roomFeatures,
  Map<String, dynamic>? defaultLockSettings,
})
```

The method includes only non-null fields using the API's snake-case keys. It
throws `QriibMeetException` before making a request when every optional field
is null. It remains an organization-scoped, signed request.

`roomFeatures` and `defaultLockSettings` stay generic JSON collections because
the supplied API documentation exposes their container types but not their
inner schemas. The SDK will not invent nested fields.

## Test app

The Update Project page has optional controls for the boolean and both URLs,
plus editable JSON text areas for the two nested values. Blank optional fields
are omitted. JSON must decode to an array of objects for `room_features` and
an object for `default_lock_settings`; invalid JSON shows a local clear error.
At least one field is required before running the request.

## Verification

- Unit tests capture a `PUT` and assert every supported field serializes to
  the expected JSON key, and that an empty update is rejected locally.
- Widget tests verify the page exposes the five update controls.
- Run formatter, analyzer, and tests for `qriib_meet` and the test app.
