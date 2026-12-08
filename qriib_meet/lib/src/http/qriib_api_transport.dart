import 'sdk_version.dart';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../core/qriib_api_exception.dart';
import '../core/qriib_credentials.dart';
import 'qriib_request_signer.dart';

enum QriibCredentialScope { organization, project }

/// Internal authenticated transport for Qriib V4 REST endpoints.
class QriibApiTransport {
  QriibApiTransport({
    required Dio dio,
    String? baseUrl,
    this.organization,
    this.project,
  }) : _dio = dio {
    _dio.options.baseUrl = _normalizeBaseUrl(
      baseUrl ?? 'https://api.qriib.dev/api/v4',
    );
  }

  final Dio _dio;
  final QriibOrganizationCredentials? organization;
  final QriibProjectCredentials? project;

  Future<Map<String, dynamic>> request({
    required QriibCredentialScope scope,
    required String method,
    required String path,
    Map<String, dynamic>? queryParameters,
    Object? data,
  }) async {
    final credentials = _credentialsFor(scope);
    final target = _target(path, queryParameters ?? const {});
    final rawBody = _isRead(method) ? null : jsonEncode(data ?? const {});
    final signature = QriibRequestSigner.sign(
      secretKey: credentials.secretKey,
      method: method,
      requestTarget: _signingTarget(target),
      rawBody: rawBody,
    );
    try {
      final response = await _dio.request<dynamic>(
        target.substring(1),
        data: rawBody,
        options: Options(
          method: method,
          contentType: Headers.jsonContentType,
          headers: {
            'X-Qriib-SDK': qriibSdkHeader,
            'key': credentials.apiKey,
            'hash-signature': signature
          },
        ),
      );
      if ((response.statusCode ?? 200) >= 400) {
        throw _apiError(
          message: _messageFrom(response.data) ?? 'The request was rejected.',
          statusCode: response.statusCode,
          response: response.data,
        );
      }
      return _asMap(response.data);
    } on QriibApiException {
      rethrow;
    } on DioException catch (error) {
      final response = error.response;
      throw _apiError(
        message: _messageFrom(response?.data) ?? _dioMessage(error),
        statusCode: response?.statusCode,
        response: response?.data,
      );
    }
  }

  void close() => _dio.close();

  _Credentials _credentialsFor(QriibCredentialScope scope) => switch (scope) {
        QriibCredentialScope.organization when organization != null =>
          _Credentials(organization!.apiKey, organization!.secretKey),
        QriibCredentialScope.project when project != null =>
          _Credentials(project!.apiKey, project!.secretKey),
        QriibCredentialScope.organization => throw const QriibApiException(
            'Organization credentials are required for this request.'),
        QriibCredentialScope.project => throw const QriibApiException(
            'Project credentials are required for this request.'),
      };

  String _signingTarget(String target) {
    final basePath = Uri.parse(_dio.options.baseUrl).path;
    final normalized = basePath.endsWith('/')
        ? basePath.substring(0, basePath.length - 1)
        : basePath;
    return '$normalized$target';
  }

  static String _normalizeBaseUrl(String value) {
    final normalized =
        value.endsWith('/') ? value.substring(0, value.length - 1) : value;
    final uri = Uri.parse(normalized);
    if (uri.path.isEmpty || uri.path == '/') return '$normalized/api/v4/';
    return '$normalized/';
  }

  static String _target(String path, Map<String, dynamic> queryParameters) {
    if (queryParameters.isEmpty) return path;
    final query = queryParameters.entries
        .map((entry) =>
            '${_encodeQuery(entry.key)}=${_encodeQuery(entry.value.toString())}')
        .join('&');
    return '$path?$query';
  }

  static String _encodeQuery(String value) =>
      Uri.encodeQueryComponent(value).replaceAll('%20', '+');
  static bool _isRead(String method) =>
      method.toUpperCase() == 'GET' || method.toUpperCase() == 'DELETE';
  static Map<String, dynamic> _asMap(Object? data) => data is Map
      ? Map<String, dynamic>.from(data)
      : <String, dynamic>{'data': data};
  static String? _messageFrom(Object? response) {
    if (response is! Map) return null;
    final message = response['message'];
    if (message is String && message.isNotEmpty) return message;
    final error = response['error'];
    return error is String && error.isNotEmpty ? error : null;
  }

  static String _dioMessage(DioException error) =>
      error.message?.isNotEmpty == true ? error.message! : error.type.name;
  static QriibApiException _apiError({
    required String message,
    required int? statusCode,
    required Object? response,
  }) =>
      switch (statusCode) {
        400 || 422 => QriibValidationException(message,
            statusCode: statusCode, response: response),
        401 || 403 => QriibAuthenticationException(message,
            statusCode: statusCode, response: response),
        404 => QriibNotFoundException(message,
            statusCode: statusCode, response: response),
        429 => QriibRateLimitException(message,
            statusCode: statusCode, response: response),
        _ => QriibApiException(message,
            statusCode: statusCode, response: response),
      };
}

class _Credentials {
  const _Credentials(this.apiKey, this.secretKey);
  final String apiKey;
  final String secretKey;
}
