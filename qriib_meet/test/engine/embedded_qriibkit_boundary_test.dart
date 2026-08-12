import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('embedded media engine remains private to qriib_meet', () {
    expect(
      File('lib/src/qriibkit/qriibkit_client.dart').existsSync(),
      isTrue,
    );
    expect(
      File('lib/qriib_meet.dart').readAsStringSync(),
      isNot(contains('src/qriibkit')),
    );
  });

  test('native media plugins are owned by qriib_meet', () {
    expect(
      File(
        'android/src/main/kotlin/dev/qriib/meet/media/QriibMeetMediaPlugin.kt',
      ).existsSync(),
      isTrue,
    );
    expect(File('ios/qriib_meet.podspec').existsSync(), isTrue);
  });
}
