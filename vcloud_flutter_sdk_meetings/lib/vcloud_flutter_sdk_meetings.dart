library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:meet_tool/features/common/data_models/meeting_integration_data_model.dart';
import 'package:meet_tool/main.dart';

/// Launches the V.cloud meeting experience from a REST-provided meeting link.
///
/// This package complements the lightweight `vcloud` REST SDK: use that SDK
/// to obtain a `finalLink`, then use this launcher to show the camera,
/// microphone, and participant experience supplied by `meet_tool` and
/// LiveKit.
///
/// The [finalLink] must contain a `token` query parameter. If callers need
/// user-profile fallbacks such as values stored in preferences, they must
/// resolve and supply [userName] and [userImage] themselves.
abstract final class VCloudMeetings {
  /// Pushes [ConnectMeet] for the meeting encoded by [finalLink].
  ///
  /// Token parsing follows the reference app: invalid links or JWT payloads
  /// yield empty tool, LiveKit, and chat tokens rather than throwing. The
  /// default back and disconnect callbacks navigate to the consuming app's
  /// named `/` root route; provide callbacks when the app uses another route
  /// structure.
  static Future<void> joinMeeting({
    required BuildContext context,
    required String finalLink,
    String? roomName,
    String? userName,
    String? userImage,
    bool isProUser = true,
    // List<LocalizationsDelegate<dynamic>>? localizationsDelegates,
    // List<Locale>? supportedLocales,
    // Locale? locale,
    VoidCallback? onBackFromPreJoin,
    void Function(bool isEndMeeting)? onRoomDisconnected,
  }) async {
    final tokens = _extractTokens(finalLink);

    late String fullToken;
    final uri = Uri.tryParse(finalLink);
    if (uri != null && uri.queryParameters.containsKey('token')) {
      fullToken = uri.queryParameters['token']!;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PopScope(
          canPop: false,
          child: ConnectMeet(
            // localizationsDelegates: localizationsDelegates, 
            // supportedLocales: supportedLocales,
            // locale: locale,
            meetingIntegrationDataModel: MeetingIntegrationDataModel(
              isProUser: isProUser,
              invitationLink: '',
              onBackFromPreJoin: onBackFromPreJoin ??
                  () {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/',
                      (route) => route.isFirst,
                    );
                  },
              roomName: roomName ?? '',
              lkToken: tokens['livkit_token'] ?? '',
              toolToken: tokens['tool_token'] ?? '',
              chatToken: tokens['chat_token'] ?? '',
              langCode:  'en',
              onRoomDisconnected: onRoomDisconnected ??
                  (isEndMeeting) {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/',
                      (route) => route.isFirst,
                    );
                  },
              userName: userName,
              userImage: userImage,
              fullToken: fullToken,
            ),
          ),
        ),
      ),
    );
  }
}

Map<String, String> _extractTokens(String input) {
  try {
    var tokenToDecode = input;
    final uri = Uri.tryParse(input);
    if (uri != null && uri.queryParameters.containsKey('token')) {
      tokenToDecode = uri.queryParameters['token']!;
    }

    final decodedPayload = _decodeJwt(tokenToDecode);
    return {
      'tool_token': decodedPayload['tool_token'] as String? ?? '',
      'livkit_token': decodedPayload['livkit_token'] as String? ?? '',
      'chat_token': decodedPayload['chat_token'] as String? ?? '',
    };
  } catch (_) {
    return {
      'tool_token': '',
      'livkit_token': '',
      'chat_token': '',
    };
  }
}

Map<String, dynamic> _decodeJwt(String token) {
  final splitToken = token.split('.');
  if (splitToken.length != 3) {
    throw const FormatException('Invalid token');
  }

  try {
    final normalizedPayload = base64.normalize(splitToken[1]);
    final payloadString = utf8.decode(base64.decode(normalizedPayload));
    return jsonDecode(payloadString) as Map<String, dynamic>;
  } catch (_) {
    throw const FormatException('Invalid payload');
  }
}
