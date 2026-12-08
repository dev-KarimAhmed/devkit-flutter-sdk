import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

void main() {
  test('pre-join screen is disabled unless a developer opts in', () {
    const configuration = QriibPreJoinConfiguration();

    expect(configuration.enabled, isFalse);
    expect(configuration.showDeviceSelector, isTrue);
  });

  test('meeting configuration exposes a disabled pre-join by default', () {
    const configuration = QriibMeetingConfiguration();

    expect(configuration.preJoin.enabled, isFalse);
  });
}
