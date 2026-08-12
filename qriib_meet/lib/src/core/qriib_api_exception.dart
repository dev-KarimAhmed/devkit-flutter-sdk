/// A neutral API failure returned by the Qriib service.
class QriibApiException implements Exception {
  const QriibApiException(
    this.message, {
    this.statusCode,
    this.response,
  });

  final String message;
  final int? statusCode;
  final Object? response;

  @override
  String toString() => message;
}

/// The request body or query parameters were rejected by the API.
class QriibValidationException extends QriibApiException {
  const QriibValidationException(
    super.message, {
    super.statusCode,
    super.response,
  });
}

/// The supplied credentials were not authorized for the request.
class QriibAuthenticationException extends QriibApiException {
  const QriibAuthenticationException(
    super.message, {
    super.statusCode,
    super.response,
  });
}

/// The requested Qriib resource does not exist.
class QriibNotFoundException extends QriibApiException {
  const QriibNotFoundException(
    super.message, {
    super.statusCode,
    super.response,
  });
}

/// The API has throttled the caller.
class QriibRateLimitException extends QriibApiException {
  const QriibRateLimitException(
    super.message, {
    super.statusCode,
    super.response,
  });
}
