import 'package:flutter/foundation.dart';
import 'package:qriib_wesal/qriib_wesal.dart';

// Explicit test-app deployment endpoints, matching vconnct-meeting-tool's
// production configuration. Empty defines opt out of the optional services.
const _chatUrl = String.fromEnvironment(
  'QRIIB_CHAT_SERVICE_URL',
  defaultValue: 'https://api-chat.qriib.live',
);
const _toolUrl = String.fromEnvironment(
  'QRIIB_TOOL_RENEWAL_WS_URL',
  defaultValue: 'wss://api.qriib.live/ws',
);

Uri? meetingServiceEndpoint(String value, {required String scheme}) {
  if (value.trim().isEmpty) return null;
  final uri = Uri.tryParse(value.trim());
  if (uri == null ||
      uri.scheme != scheme ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment) {
    throw ArgumentError(
      'Expected a trusted $scheme endpoint without credentials, query or fragment.',
    );
  }
  return uri;
}

QriibMeetingConfiguration meetingConfiguration({
  bool audioOnly = false,
  String chatServiceUrl = _chatUrl,
  String toolServiceUrl = _toolUrl,
}) => QriibMeetingConfiguration(
  videoAvailable: !audioOnly,
  features:QriibMeetingFeatures(
    livestreamEndpoint:Uri.parse('https://api-recorder.qriib.live/api/v1'),
    useIOSBroadcastExtension:true,
  ),
  trustedChatServiceEndpoint: meetingServiceEndpoint(
    chatServiceUrl,
    scheme: 'https',
  ),
  trustedToolTokenRenewalEndpoint: meetingServiceEndpoint(
    toolServiceUrl,
    scheme: 'wss',
  ),
  // The SDK decodes chat_token/tool_token from final_link. Never log payloads.
  onEvent: (event) =>
      debugPrint('Meeting ${event.channel.name}: ${event.name}'),
);
