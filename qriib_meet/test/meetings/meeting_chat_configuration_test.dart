import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';
import 'package:qriib_wiisaal/src/engine/final_link_parser.dart';
import 'package:qriib_wiisaal/src/meetings/meeting_chat_configuration.dart';

String jwt(Map<String, Object?> payload) =>
    'e30.${base64Url.encode(utf8.encode(jsonEncode(payload))).replaceAll('=', '')}.signature';

EngineJoinCredentials credentials({Object? chatToken = 'chat-credential'}) {
  final token = jwt({
    'livkit_token': jwt({
      'exp':
          DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/
              1000
    }),
    'tool_token': 'tool-credential',
    'chat_token': chatToken,
    'chat_service_url': 'https://untrusted.example',
  });
  return FinalLinkParser().parse(
      Uri.https('meeting.example', '/join', {'token': token}).toString());
}

void main() {
  test('uses only the outer chat_token and an explicitly trusted endpoint',
      () async {
    final config = resolveMeetingChatConfiguration(
        QriibMeetingConfiguration(
            trustedChatServiceEndpoint: Uri.parse('https://chat.example')),
        credentials());
    expect(config!.serviceUrl, Uri.parse('https://chat.example'));
    expect(await config.tokenProvider(), 'chat-credential');
    expect(
        resolveMeetingChatConfiguration(
            const QriibMeetingConfiguration(), credentials()),
        isNull);
  });
  test('explicit chat provider takes precedence over link credentials',
      () async {
    final explicit = QriibServiceConfiguration(
        serviceUrl: Uri.parse('https://custom.example'),
        tokenProvider: () async => 'backend-credential');
    final resolved = resolveMeetingChatConfiguration(
        QriibMeetingConfiguration(
            chat: explicit,
            trustedChatServiceEndpoint: Uri.parse('https://chat.example')),
        credentials());
    expect(resolved, same(explicit));
    expect(await resolved!.tokenProvider(), 'backend-credential');
  });
  for (final value in [
    null,
    '',
    '  ',
    7,
    {'token': 'wrong-shape'}
  ]) {
    test(
        'optional invalid/missing chat token does not use media credentials: $value',
        () {
      expect(
          resolveMeetingChatConfiguration(
              QriibMeetingConfiguration(
                  trustedChatServiceEndpoint:
                      Uri.parse('https://chat.example')),
              credentials(chatToken: value)),
          isNull);
    });
  }
  test('rejects unsafe configured endpoints even without a chat token', () {
    for (final value in [
      'http://chat.example',
      'https://chat.example?token=secret',
      'https://user:pass@chat.example',
      'https://chat.example#fragment'
    ]) {
      expect(
          () => resolveMeetingChatConfiguration(
              QriibMeetingConfiguration(
                  trustedChatServiceEndpoint: Uri.parse(value)),
              credentials(chatToken: null)),
          throwsArgumentError);
    }
  });
}
