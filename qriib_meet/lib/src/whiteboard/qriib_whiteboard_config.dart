import 'package:flutter/foundation.dart';

/// Configuration options for the embedded Qriib Whiteboard.
@immutable
class QriibWhiteboardConfig {
  const QriibWhiteboardConfig({
    this.url = defaultWhiteboardUrl,
    this.apiUrl = defaultWhiteboardApiUrl,
    this.apiKey = defaultWhiteboardApiKey,
    this.jwtSecret = defaultWhiteboardJwtSecret,
  });

  /// Default production whiteboard application base URL.
  static const String defaultWhiteboardUrl = 'https://whiteboard.qriib.live';

  /// Default production whiteboard REST API base URL.
  static const String defaultWhiteboardApiUrl = 'https://whiteboard.qriib.live';

  /// Default API key used for config update requests.
  static const String defaultWhiteboardApiKey =
      '328ad62c3c11e44a62bee8e93b08e0f71e23448f91401f4c3bc70ee47f02914b';

  /// Default shared secret used to sign HS256 JWT tokens.
  static const String defaultWhiteboardJwtSecret =
      '2af5e0089e150517587af15111c833c01ceb7411149fb48208b1d4704b71bcc6';

  /// Preconfigured development whiteboard configuration.
  static const QriibWhiteboardConfig development = QriibWhiteboardConfig(
    url: 'https://whiteboard.dragonteam.dev',
    apiUrl: 'https://whiteboard.dragonteam.dev',
    apiKey: defaultWhiteboardApiKey,
    jwtSecret: defaultWhiteboardJwtSecret,
  );

  /// Preconfigured staging whiteboard configuration.
  static const QriibWhiteboardConfig staging = QriibWhiteboardConfig(
    url: 'https://whiteboard-stage.dragonteam.dev',
    apiUrl: 'https://whiteboard-stage.dragonteam.dev',
    apiKey: defaultWhiteboardApiKey,
    jwtSecret: defaultWhiteboardJwtSecret,
  );

  /// Preconfigured production whiteboard configuration.
  static const QriibWhiteboardConfig production = QriibWhiteboardConfig();

  final String url;
  final String apiUrl;
  final String apiKey;
  final String jwtSecret;

  QriibWhiteboardConfig copyWith({
    String? url,
    String? apiUrl,
    String? apiKey,
    String? jwtSecret,
  }) {
    return QriibWhiteboardConfig(
      url: url ?? this.url,
      apiUrl: apiUrl ?? this.apiUrl,
      apiKey: apiKey ?? this.apiKey,
      jwtSecret: jwtSecret ?? this.jwtSecret,
    );
  }
}
