import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/src/meetings/screen_share_capability.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('qriib_meet/media');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });
  test('Android capture and iOS embedded extension capabilities', () async {
    var probes = 0;
    var installed = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'hasBroadcastExtension');
      probes++;
      return installed;
    });
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(await supportsScreenShare(useIOSBroadcastExtension: false), isTrue);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(await supportsScreenShare(useIOSBroadcastExtension: false), isFalse);
    expect(probes, 0);
    expect(await supportsScreenShare(useIOSBroadcastExtension: true), isFalse);
    installed = true;
    expect(await supportsScreenShare(useIOSBroadcastExtension: true), isTrue);
    messenger.setMockMethodCallHandler(channel, null);
    expect(await supportsScreenShare(useIOSBroadcastExtension: true), isFalse);
  });
}
