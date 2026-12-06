import 'qriib_sdk_version.dart';
import 'package:dio/dio.dart';

import '../core/qriib_api_exception.dart';
import 'qriib_api_error.dart';

/// Internal bearer-authenticated recorder connection, separate from V4 signing.
class QriibRecorderTransport {
  QriibRecorderTransport({required String baseUrl, Dio? dio})
      : _baseUrl = _validateBaseUrl(baseUrl),
        _dio = dio ??
            Dio(BaseOptions(connectTimeout: const Duration(seconds: 60)));

  final String _baseUrl;
  final Dio _dio;

  Future<void> startRecording({
    required String meetingId,
    required String toolToken,
  }) =>
      _command('start', meetingId: meetingId, toolToken: toolToken);

  Future<void> stopRecording({
    required String meetingId,
    required String toolToken,
  }) =>
      _command('stop', meetingId: meetingId, toolToken: toolToken);

  Future<void> _command(
    String action, {
    required String meetingId,
    required String toolToken,
  }) async {
    if (meetingId.trim().isEmpty) {
      throw const QriibValidationException('A meeting ID is required.');
    }
    if (!isValidToolToken(toolToken)) {
      throw const QriibValidationException(
        'A valid meeting tool token is required.',
      );
    }

    // Tokens stay request-local and are never placed in URLs or logs.
    try {
      final response = await _dio.post<dynamic>(
        '$_baseUrl/recorder/$action',
        data: <String, dynamic>{
          'meetingId': meetingId,
          if (action == 'start') 'layout': 'speaker',
        },
        options: Options(
          headers: <String, dynamic>{
            'X-Qriib-SDK': qriibSdkHeader,
            'accept': 'application/json',
            'Authorization': 'Bearer $toolToken',
          },
          contentType: Headers.jsonContentType,
          // Bodies are unused; malformed JSON must not override HTTP status.
          responseType: ResponseType.plain,
          followRedirects: false,
          sendTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 60),
          // Inspect every HTTP status ourselves, including unexpected 2xx.
          validateStatus: (_) => true,
        ),
      );
      if (response.statusCode != 202) {
        throw qriibApiError(
          message: _failureMessage(action, response.statusCode),
          statusCode: response.statusCode,
        );
      }
    } on DioException catch (error) {
      // Neither server bodies nor Dio messages are safe to echo: they may
      // contain the Authorization header or other sensitive request data.
      throw qriibApiError(
        message: _failureMessage(action, error.response?.statusCode),
        statusCode: error.response?.statusCode,
      );
    }
  }

  static String _failureMessage(String action, int? statusCode) {
    final status = statusCode != null && statusCode >= 100 && statusCode <= 599
        ? ' (HTTP $statusCode)'
        : '';
    return 'The recording $action request failed$status.';
  }

  static bool isValidToolToken(String token) =>
      RegExp(r'^[A-Za-z0-9\-._~+/]+=*$').stringMatch(token) == token;

  void close() => _dio.close(force: true);

  static String _validateBaseUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw ArgumentError(
          'recorderBaseUrl must be an absolute HTTPS API root.');
    }
    return uri.toString().replaceFirst(RegExp(r'/+$'), '');
  }
}
