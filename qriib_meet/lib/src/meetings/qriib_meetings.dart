import 'package:flutter/material.dart';
import 'package:meet_tool/features/common/data_models/meeting_integration_data_model.dart';
import 'package:meet_tool/main.dart';

import '../engine/final_link_parser.dart';

/// Entry point for the meeting experience.
class QriibMeetings {
  /// Joins a meeting from a fresh V.cloud final link.
  ///
  /// The optional user display values are passed directly to the meeting tool.
  Future<void> join({
    required BuildContext context,
    required String finalLink,
    String? userName,
    String? userImage,
    VoidCallback? onDisconnected,
  }) async {
    var dismissed = false;
    void dismissMeeting() {
      if (dismissed || !context.mounted) return;
      dismissed = true;
      Navigator.of(context).pop();
    }

    final credentials = const FinalLinkParser().parseForTool(finalLink);
    final integrationData = MeetingIntegrationDataModel(
      userName: userName,
      roomName: '',
      userImage: userImage,
      langCode: 'en',
      lkToken: credentials.liveKitToken,
      fullToken: credentials.fullToken,
      toolToken: credentials.toolToken,
      chatToken: credentials.chatToken,
      invitationLink: '',
      isProUser: true,
      onBackFromPreJoin: dismissMeeting,
      onRoomDisconnected: (_) => dismissMeeting(),
    );
    if (!context.mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ConnectMeet(
          embedded: true,
          meetingIntegrationDataModel: integrationData,
        ),
      ),
    );
    onDisconnected?.call();
  }
}
