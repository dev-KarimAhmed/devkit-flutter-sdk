/// An error from meeting-link validation, permissions, or media operations.
///
/// Catch this type around the join flow and session operations where exposed;
/// it does not replace REST request errors or every possible platform error.
class QriibMeetException implements Exception {
  /// Creates a meeting error with a caller-readable description.
  const QriibMeetException(this.message);

  /// Description of the failure, such as from link validation or the engine.
  final String message;

  /// Indicates that required meeting credentials or expiry could not be parsed.
  const QriibMeetException.invalidMeetingLink()
      : message = 'The meeting link is invalid.';

  /// Indicates that the parsed expiry is not later than the local clock.
  const QriibMeetException.expiredMeetingLink()
      : message = 'The meeting link has expired.';

  /// Returns [message] unchanged, without an exception-type prefix.
  @override
  String toString() => message;
}

/// Specialized meeting error for session failures.
///
/// Callers should still handle [QriibMeetException]; the default engine does
/// not classify every session failure into this subtype.
class QriibSessionException extends QriibMeetException {
  /// Creates a media-session or unsupported-operation error.
  const QriibSessionException(super.message);
}

/// Specialized meeting error for connection failures.
///
/// Not every network-related failure is emitted as this subtype; catch the
/// base [QriibMeetException] when handling the default meeting flow.
class QriibNetworkException extends QriibMeetException {
  /// Creates a meeting connectivity error with the supplied description.
  const QriibNetworkException(super.message);
}
