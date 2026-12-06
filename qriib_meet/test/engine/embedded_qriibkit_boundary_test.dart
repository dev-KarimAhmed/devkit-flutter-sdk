import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('embedded media engine remains private to qriib_meet', () {
    expect(File('lib/src/qriibkit/qriibkit_client.dart').existsSync(), isTrue);
    expect(
      File('lib/qriib_meet.dart').readAsStringSync(),
      isNot(contains('src/qriibkit')),
    );
  });

  test('manifest and native media plugins share the meet identity', () {
    final manifest = File('pubspec.yaml').readAsStringSync();
    expect(manifest, matches(RegExp(r'^name: qriib_meet$', multiLine: true)));
    expect(
      manifest,
      matches(RegExp(
        r'android:\s+package: dev\.qriib\.meet\.media\s+'
        r'pluginClass: QriibMeetMediaPlugin\s+'
        r'ios:\s+pluginClass: QriibMeetMediaPlugin',
      )),
    );
    final android = File(
      'android/src/main/kotlin/dev/qriib/meet/media/QriibMeetMediaPlugin.kt',
    ).readAsStringSync();
    expect(android, contains('package dev.qriib.meet.media'));
    expect(android, contains('class QriibMeetMediaPlugin : FlutterPlugin'));
    final gradle = File('android/build.gradle').readAsStringSync();
    expect(gradle, contains('group = "dev.qriib.meet.media"'));
    expect(gradle, contains('namespace = "dev.qriib.meet.media"'));
    final ios =
        File('ios/Classes/QriibMeetMediaPlugin.swift').readAsStringSync();
    expect(
        ios, contains('class QriibMeetMediaPlugin: NSObject, FlutterPlugin'));
    expect(File('ios/qriib_meet.podspec').readAsStringSync(),
        contains("spec.name = 'qriib_meet'"));
    expect(File('ios/qriib_devkit.podspec').existsSync(), isFalse);

    final dart =
        File('lib/src/qriibkit/support/native.dart').readAsStringSync();
    expect(dart, contains("MethodChannel('qriib_meet/media')"));
    expect(
        android,
        contains(
            'MethodChannel(flutterPluginBinding.binaryMessenger, "qriib_meet/media")'));
    expect(ios, contains('FlutterMethodChannel(name: "qriib_meet/media"'));
    for (final source in [manifest, android, gradle, ios, dart]) {
      expect(source, isNot(contains('qriib_devkit/media')));
      expect(source, isNot(contains('dev.qriib.devkit.media')));
      expect(source, isNot(contains('QriibDevkitMediaPlugin')));
    }
  });
}
