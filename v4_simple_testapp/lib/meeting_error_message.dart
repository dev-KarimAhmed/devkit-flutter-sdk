/// Returns the user-facing API message when one exists in [response].
String? messageFromResponseBody(Object? response) {
  if (response is! Map) return null;
  for (final key in <String>['message', 'error']) {
    final value = response[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  return null;
}

/// Returns the explicit rejection message from a room-create response.
String? messageFromRoomResponse(Map<String, dynamic> response) =>
    messageFromResponseBody(response);
