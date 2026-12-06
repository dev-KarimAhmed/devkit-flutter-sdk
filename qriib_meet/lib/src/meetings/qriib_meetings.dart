import 'package:flutter/material.dart';

import '../engine/final_link_parser.dart';
import '../http/qriib_api_transport.dart';
import '../http/qriib_recorder_transport.dart';
import '../renewal/tool_token_renewal.dart';
import 'qriib_meeting_models.dart';
import 'qriib_meeting_events.dart';
import 'qriib_meeting_session.dart';
import 'qriib_meeting_ui.dart';
import 'qriib_meeting_view.dart';

/// Entry point for the meeting experience.
class QriibMeetings {
  QriibMeetings(
      [this._transport, this._recorder, String? toolRenewalWebSocketUrl])
      : _renewalEndpoint = toolRenewalWebSocketUrl == null
            ? null
            : validateRenewalEndpoint(toolRenewalWebSocketUrl);

  /// Joins backend-issued links with tool events and renewal enabled, without
  /// requiring management credentials. The URL must be a trusted WSS endpoint.
  QriibMeetings.withToolWebSocket({required String url})
      : this(null, null, url);

  final QriibApiTransport? _transport;
  final QriibRecorderTransport? _recorder;
  final Uri? _renewalEndpoint;

  /// Joins a meeting from a fresh server-issued final link.
  ///
  /// `QriibMeetings()` can join without management credentials. A non-null
  /// [roomId] exposes the end-for-all control, but is not proof of a moderator
  /// role: execution requires a management transport and server authorization.
  /// Pass [audioOnly] explicitly for audio rooms; it is not inferred from the
  /// link. [initialWhiteboardOpen], when supplied, overrides the UI setting.
  /// [onToolRenewalStatusChanged] reports renewal status transitions without
  /// exposing credentials or error data.
  /// [onEvent] receives typed notifications from the start of connection until
  /// session cleanup, including every token renewal and actual disconnections.
  /// Tool events require a configured tool WebSocket endpoint. Application
  /// callback errors are reported to the current zone, not treated as failures
  /// of the meeting connection.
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
    ValueChanged<QriibToolRenewalStatus>? onToolRenewalStatusChanged,
    ValueChanged<QriibMeetingEvent>? onEvent,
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
      recorder: _recorder,
      toolToken: credentials.toolToken,
      fullToken: credentials.fullToken,
      renewalEndpoint: _renewalEndpoint,
      audioOnly: audioOnly,
      onEvent: onEvent,
    );
    if (!context.mounted) {
      await session.leave();
      return;
    }
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => QriibMeetingView(
            session: session,
            roomId: roomId,
            ui: ui,
            audioOnly: audioOnly,
            initialWhiteboardOpen: initialWhiteboardOpen,
            onToolRenewalStatusChanged: onToolRenewalStatusChanged,
            onClosed: dismissMeeting,
          ),
        ),
      );
    } finally {
      await session.leave();
    }
    onDisconnected?.call();
  }
}
