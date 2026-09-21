import 'package:flutter/material.dart';

import '../engine/final_link_parser.dart';
import '../http/qriib_api_transport.dart';
import 'qriib_meeting_session.dart';
import 'qriib_meeting_ui.dart';
import 'qriib_meeting_view.dart';

/// Entry point for the meeting experience.
class QriibMeetings {
  QriibMeetings([this._transport]);

  final QriibApiTransport? _transport;

  /// Joins a meeting from a fresh V.cloud final link.
  ///
  /// The [roomId] returned by the room API enables the end-for-all action.
  Future<void> join({
    required BuildContext context,
    required String finalLink,
    String? roomId,
    String? userName,
    String? userImage,
    String? mediaServerUrl,
    bool audioOnly = false,
    bool? initialWhiteboardOpen,
    QriibMeetingUiConfig? ui,
    VoidCallback? onDisconnected,
  }) async {
    var dismissed = false;
    void dismissMeeting() {
      if (dismissed || !context.mounted) return;
      dismissed = true;
      Navigator.of(context).pop();
    }

    final credentials = const FinalLinkParser().parseForTool(finalLink);
    final session = await createQriibMeetingSession(
      mediaToken: credentials.mediaToken,
      serverUrl: mediaServerUrl ?? qriibDefaultMediaServerUrl,
      transport: _transport,
      audioOnly: audioOnly,
    );
    if (!context.mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => QriibMeetingView(
          session: session,
          roomId: roomId,
          ui: ui,
          audioOnly: audioOnly,
          initialWhiteboardOpen: initialWhiteboardOpen,
          onClosed: dismissMeeting,
        ),
      ),
    );
    onDisconnected?.call();
  }
}
