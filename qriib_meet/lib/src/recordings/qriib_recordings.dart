import '../http/sdk_version.dart';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../core/qriib_api_exception.dart';

/// Layout name sent to the server-side recording renderer.
///
/// This setting is independent of the local meeting view mode.
enum QriibRecordingLayout {
  /// Requests the `speaker` layout.
  speaker,

  /// Requests the `gallery` layout.
  gallery
}

/// API client for the Qriib room-recording service (`/api/v5`).
///
/// Each request carries the supplied meeting `tool_token` in its body and
/// is signed with the project credentials using the `DK-HMAC-V5-1` scheme.
/// Responses are returned as maps without unwrapping envelopes; other response
/// values are wrapped under `data`. Dio failures become [QriibApiException].
/// This service sends commands; it does not observe ongoing recording status.
class QriibRecordings {
  /// Creates a signed recording client using project [apiKey] and [secretKey].
  ///
  /// [baseUrl] must be absolute. A trailing `/api/v4` is replaced by `/api/v5`;
  /// otherwise `/api/v5` is appended to its path, including an empty path.
  /// Pass the API host or V4 base URL, not an already-V5 URL.
  /// A supplied [dio] is also closed by [close].
  QriibRecordings({
    required String baseUrl,
    required String apiKey,
    required String secretKey,
    Dio? dio,
  })  : _dio = dio ?? Dio(),
        _apiKey = apiKey,
        _secretKey = secretKey,
        _baseUrl = _recordingBaseUrl(baseUrl);

  /// Version marker included in recording request headers and signed content.
  static const signatureVersion = 'DK-HMAC-V5-1';

  final Dio _dio;
  final String _apiKey;
  final String _secretKey;
  final String _baseUrl;

  /// Closes the HTTP client, including a client supplied to the constructor.
  ///
  /// This does not send a stop-recording request. Do not call [start] or [stop]
  /// on this service after closing it.
  void close() => _dio.close();

  /// Requests server-side recording for [roomId] using [toolToken].
  ///
  /// [layout] is sent by name and does not change the local meeting layout.
  /// Supply a non-empty room ID and the link's tool token, not its media
  /// connection token. These caller requirements are not validated locally.
  /// A successful response is returned as-is
  /// and is not proof that a recording file is already available.
  Future<Map<String, dynamic>> start({
    required String roomId,
    required String toolToken,
    QriibRecordingLayout layout = QriibRecordingLayout.speaker,
  }) =>
      _request('start', roomId: roomId, toolToken: toolToken, layout: layout);

  /// Requests that server-side recording stop for [roomId].
  ///
  /// Supply non-empty [roomId] and [toolToken] values; this service forwards
  /// them without validating that requirement. The response is returned
  /// without interpreting file readiness or waiting for processing to finish.
  /// The deprecated [layout] argument is ignored: stop sends only `tool_token`.
  Future<Map<String, dynamic>> stop({
    required String roomId,
    required String toolToken,
    @Deprecated('Stop requests do not use a layout.')
    QriibRecordingLayout layout = QriibRecordingLayout.speaker,
  }) =>
      _request('stop', roomId: roomId, toolToken: toolToken);

  Future<Map<String, dynamic>> _request(
    String operation, {
    required String roomId,
    required String toolToken,
    QriibRecordingLayout? layout,
  }) async {
    final url = Uri.parse(
      '$_baseUrl/rooms/${Uri.encodeComponent(roomId)}/recordings/$operation',
    );
    final body = jsonEncode(<String, dynamic>{
      'tool_token': toolToken,
      if (layout != null) 'layout': layout.name,
    });
    // A new key per command; the server deduplicates retries of the same key.
    final idempotencyKey = const Uuid().v4();
    final timestamp =
        '${DateTime.now().millisecondsSinceEpoch ~/ Duration.millisecondsPerSecond}';
    final signature = sign(
      secretKey: _secretKey,
      method: 'POST',
      target: url.hasQuery ? '${url.path}?${url.query}' : url.path,
      timestamp: timestamp,
      idempotencyKey: idempotencyKey,
      body: body,
    );
    try {
      final response = await _dio.postUri<dynamic>(
        url,
        // Sent as the exact string that was signed.
        data: body,
        options: Options(
          contentType: Headers.jsonContentType,
          headers: <String, String>{
            'X-Qriib-SDK': qriibSdkHeader,
            'key': _apiKey,
            'api-key': _apiKey,
            'timestamp': timestamp,
            'hash-signature': signature,
            'Idempotency-Key': idempotencyKey,
          },
        ),
      );
      return response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : <String, dynamic>{'data': response.data};
    } on DioException catch (error) {
      final response = error.response;
      final data = response?.data;
      final message = _message(data) ??
          error.message ??
          'The recording service could not complete the request.';
      throw QriibApiException(
        message,
        statusCode: response?.statusCode,
        response: data,
      );
    }
  }

  /// Computes a Base64 HMAC-SHA256 signature with [secretKey].
  ///
  /// Signs newline-separated [signatureVersion], uppercase [method], [target],
  /// [timestamp], [idempotencyKey], and [body]. A missing leading slash is added
  /// to [target]; its path and query are otherwise preserved. [body] must match
  /// the exact serialized request body. This helper neither sends a request
  /// nor generates or validates timestamps or idempotency keys.
  static String sign({
    required String secretKey,
    required String method,
    required String target,
    required String timestamp,
    required String idempotencyKey,
    required String body,
  }) {
    final canonical = [
      signatureVersion,
      method.toUpperCase(),
      target.startsWith('/') ? target : '/$target',
      timestamp,
      idempotencyKey,
      body,
    ].join('\n');
    final digest =
        Hmac(sha256, utf8.encode(secretKey)).convert(utf8.encode(canonical));
    return base64Encode(digest.bytes);
  }

  static String _recordingBaseUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw ArgumentError.value(value, 'baseUrl', 'Must be an absolute URL.');
    }
    final path = uri.path.replaceFirst(RegExp(r'/+$'), '');
    final v5Path = path.endsWith('/api/v4')
        ? '${path.substring(0, path.length - '/api/v4'.length)}/api/v5'
        : path.isEmpty
            ? '/api/v5'
            : '$path/api/v5';
    return uri.replace(path: v5Path, query: null, fragment: null).toString();
  }

  /// Reads the server's reason from a flat `{message}` / `{error}` body or the
  /// `{error: {code, message, status}}` envelope.
  static String? _message(Object? value) {
    if (value is String) return value.trim().isEmpty ? null : value.trim();
    if (value is! Map) return null;
    final error = value['error'];
    if (error is Map) {
      final message = _message(error['message']);
      final code = error['code'];
      if (message != null) {
        return code is String && code.isNotEmpty ? '$code: $message' : message;
      }
      if (code is String && code.isNotEmpty) return code;
    }
    return _message(value['message']) ??
        _message(value['detail']) ??
        (error is String ? _message(error) : null);
  }
}
