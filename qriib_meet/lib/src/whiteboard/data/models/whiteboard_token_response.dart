import '../../qriib_whiteboard_config.dart';

class WhiteboardTokenResponse {
  final String token;
  final String whiteboardUrl;

  WhiteboardTokenResponse({
    required this.token,
    required this.whiteboardUrl,
  });

  factory WhiteboardTokenResponse.fromJson(
    Map<String, dynamic> json, {
    String? baseUrl,
  }) {
    final token = json['token'] as String;
    final resolvedBaseUrl = baseUrl ?? QriibWhiteboardConfig.defaultWhiteboardUrl;
    final whiteboardUrl = json['whiteboardUrl'] as String? ??
        '$resolvedBaseUrl/#token=$token';

    return WhiteboardTokenResponse(
      token: token,
      whiteboardUrl: whiteboardUrl,
    );
  }
}
