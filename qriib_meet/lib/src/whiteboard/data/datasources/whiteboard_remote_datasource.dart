import '../../../http/qriib_sdk_version.dart';
import 'package:dio/dio.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import '../../qriib_whiteboard_config.dart';
import '../models/whiteboard_config_update_request.dart';
import '../models/whiteboard_config_update_response.dart';
import '../models/whiteboard_token_request.dart';
import '../models/whiteboard_token_response.dart';
import '../utils/jwt_token_generator.dart';

class WhiteboardRemoteDataSource {
  final QriibWhiteboardConfig config;
  late final Dio _configDio;

  WhiteboardRemoteDataSource({
    this.config = const QriibWhiteboardConfig(),
    Dio? configDio,
  }) {
    _configDio = configDio ?? Dio();
    _configDio.options = BaseOptions(
      baseUrl: config.apiUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'X-Qriib-SDK': qriibSdkHeader,
        'Content-Type': 'application/json',
        'X-API-Key': config.apiKey,
      },
    );

    _configDio.interceptors.add(
      PrettyDioLogger(
        requestBody: true,
        requestHeader: true,
      ),
    );
  }

  /// Generate whiteboard JWT token locally
  WhiteboardTokenResponse generateToken(WhiteboardTokenRequest request) {
    final token = JwtTokenGenerator.generateToken(
      request,
      jwtSecret: config.jwtSecret,
    );
    final whiteboardUrl = '${config.url}/#token=$token';

    return WhiteboardTokenResponse(
      token: token,
      whiteboardUrl: whiteboardUrl,
    );
  }

  /// Update whiteboard configuration (lock/unlock, theme, etc.) via POST /api/config-update
  Future<WhiteboardConfigUpdateResponse> updateConfig(
    WhiteboardConfigUpdateRequest request,
  ) async {
    try {
      final response = await _configDio.post(
        '/api/config-update',
        data: request.toJson(),
      );

      if (response.statusCode == 200) {
        return WhiteboardConfigUpdateResponse.fromJson(response.data);
      } else {
        throw Exception('Failed to update config: ${response.statusMessage}');
      }
    } on DioException catch (e) {
      if (e.response != null) {
        final json = e.response?.data;
        final errorMessage =
            json is Map ? (json['error'] ?? json['message']) : null;
        throw Exception(errorMessage ?? e.type.toString());
      }
      throw Exception('Failed to update config: ${e.type}');
    } catch (e) {
      throw e is Exception
          ? e
          : Exception('Failed to update config: ${e.toString()}');
    }
  }
}
