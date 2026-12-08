/// An API request failed, or credentials required for it were unavailable.
///
/// Room requests classify selected HTTP statuses into the subclasses below.
/// Recording requests report HTTP failures using this base type. Network
/// failures can have no [statusCode] or [response]. Callers can catch this base
/// type when status-specific handling is not needed.
class QriibApiException implements Exception {
  /// Creates an error with optional HTTP status and response payload.
  const QriibApiException(this.message, {this.statusCode, this.response});

  /// Server-provided reason or a transport/SDK fallback message.
  final String message;

  /// HTTP status, when a response was available.
  final int? statusCode;

  /// Response body retained for inspection, or null when unavailable.
  ///
  /// May contain sensitive service data; avoid logging it indiscriminately.
  final Object? response;

  /// Formats the message and available status without including the response.
  @override
  String toString() => 'QriibApiException: $message'
      '${statusCode == null ? '' : ' (Status: $statusCode)'}';
}

/// A room request rejected with HTTP 400 or 422 by the default transport.
class QriibValidationException extends QriibApiException {
  /// Creates a validation error preserving the optional response details.
  const QriibValidationException(super.message,
      {super.statusCode, super.response});
}

/// A room request rejected with HTTP 401 or 403 by the default transport.
class QriibAuthenticationException extends QriibApiException {
  /// Creates an authentication or authorization error.
  const QriibAuthenticationException(super.message,
      {super.statusCode, super.response});
}

/// A room request rejected with HTTP 404 by the default transport.
class QriibNotFoundException extends QriibApiException {
  /// Creates an error for a resource the server could not find.
  const QriibNotFoundException(super.message,
      {super.statusCode, super.response});
}

/// A room request rejected with HTTP 429 by the default transport.
///
/// The SDK does not automatically retry this request.
class QriibRateLimitException extends QriibApiException {
  /// Creates a rate-limit error preserving the optional response details.
  const QriibRateLimitException(super.message,
      {super.statusCode, super.response});
}
