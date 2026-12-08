import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

Future<bool> supportsScreenShare(
    {required bool useIOSBroadcastExtension}) async {
  if (kIsWeb) return false;
  if (defaultTargetPlatform == TargetPlatform.android) return true;
  if (defaultTargetPlatform != TargetPlatform.iOS ||
      !useIOSBroadcastExtension) {
    return false;
  }
  try {
    return await const MethodChannel('qriib_meet/media').invokeMethod<bool>(
            'hasBroadcastExtension', const <String, Object?>{}) ??
        false;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  }
}
