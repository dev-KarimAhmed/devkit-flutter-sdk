import '../core/qriib_api_exception.dart';

QriibApiException qriibApiError({
  required String message,
  required int? statusCode,
  Object? response,
}) =>
    switch (statusCode) {
      400 || 422 => QriibValidationException(
          message,
          statusCode: statusCode,
          response: response,
        ),
      401 || 403 => QriibAuthenticationException(
          message,
          statusCode: statusCode,
          response: response,
        ),
      404 => QriibNotFoundException(
          message,
          statusCode: statusCode,
          response: response,
        ),
      429 => QriibRateLimitException(
          message,
          statusCode: statusCode,
          response: response,
        ),
      _ => QriibApiException(
          message,
          statusCode: statusCode,
          response: response,
        ),
    };
