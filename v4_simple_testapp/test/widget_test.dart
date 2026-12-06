import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wesal/qriib_wesal.dart';
import 'package:v4_simple_testapp/main.dart';
import 'package:v4_simple_testapp/meeting_configuration.dart';

void main() {
  test('meeting service endpoints can be overridden or disabled', () {
    expect(
      meetingConfiguration().ui.primaryControls,
      contains(QriibMeetingControl.chat),
    );
    expect(
      meetingConfiguration().ui.primaryControls,
      contains(QriibMeetingControl.raiseHand),
    );
    expect(meetingServiceEndpoint('', scheme: 'wss'), isNull);
    expect(
      meetingServiceEndpoint('wss://trusted.example/ws', scheme: 'wss'),
      Uri.parse('wss://trusted.example/ws'),
    );
    expect(
      meetingConfiguration().trustedChatServiceEndpoint,
      Uri.parse('https://api-chat.qriib.live'),
    );
    expect(
      meetingConfiguration().trustedToolTokenRenewalEndpoint,
      Uri.parse('wss://api.qriib.live/ws'),
    );
    expect(meetingConfiguration(audioOnly: true).videoAvailable, isFalse);
    expect(
      meetingConfiguration(chatServiceUrl: '').trustedChatServiceEndpoint,
      isNull,
    );
    expect(
      () =>
          meetingConfiguration(toolServiceUrl: 'https://untrusted.example/ws'),
      throwsArgumentError,
    );
    expect(
      () => meetingConfiguration(
        toolServiceUrl: 'wss://trusted.example/ws?token=secret',
      ),
      throwsArgumentError,
    );
  });

  testWidgets('shows standalone room examples', (tester) async {
    await tester.pumpWidget(const QriibTestApp());
    expect(find.text('Qriib room examples'), findsOneWidget);
    expect(find.text('Create quick video room'), findsOneWidget);
    expect(find.text('Create quick audio room'), findsOneWidget);
  });
}
