import '../engine/final_link_parser.dart';
import '../services/qriib_service_connection.dart';
import 'qriib_meeting_configuration.dart';

/// Resolve only credentials from the link; the application owns service trust.
QriibServiceConfiguration? resolveMeetingChatConfiguration(
    QriibMeetingConfiguration configuration,
    EngineJoinCredentials credentials) {
  if (configuration.chat != null) {
    validateServiceConfiguration(configuration.chat!);
    return configuration.chat;
  }
  final endpoint = configuration.trustedChatServiceEndpoint;
  if (endpoint == null) return null;
  final token = credentials.chatToken;
  final chat = QriibServiceConfiguration(
    serviceUrl: endpoint,
    tokenProvider: () async => token ?? '',
  );
  validateServiceConfiguration(chat);
  return token == null || token.trim().isEmpty ? null : chat;
}
