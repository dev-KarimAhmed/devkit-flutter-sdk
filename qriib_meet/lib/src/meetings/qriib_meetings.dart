import 'dart:async';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../engine/final_link_parser.dart';
import '../engine/media_meeting_engine.dart';
import '../engine/meeting_engine.dart';
import '../engine/meeting_screen.dart';
import '../engine/prejoin_screen.dart';
import '../recordings/qriib_recordings.dart';
import 'qriib_audio_device.dart';
import 'qriib_meeting_configuration.dart';
import 'qriib_meeting_session.dart';
import 'qriib_meet_exception.dart';
import 'qriib_prejoin_session.dart';
import 'tool_token_renewal.dart';
import 'qriib_meeting_events.dart';
import '../chat/qriib_chat.dart';
import '../services/qriib_polls.dart';
import '../services/qriib_service_connection.dart';
import 'meeting_chat_configuration.dart';
import 'screen_share_capability.dart';
import 'meeting_locale.dart';

/// Navigation entry point for joining a meeting with a service-issued link.
///
/// This flow is independent of the client's REST transport credentials. The
/// application supplies platform media setup and handles asynchronous failures.
class QriibMeetings {
  /// Creates a meeting launcher with an optional recording service.
  ///
  /// Applications normally use `QriibMeetClient.meetings`. [engine] is an
  /// internal integration seam; omitting it uses the packaged media engine.
  /// [recordings] alone does not enable recording controls: joining must also
  /// provide a room ID and a tool token.
  QriibMeetings({MeetingEngine? engine, QriibRecordings? recordings})
      : _engine = engine,
        _recordings = recordings;

  final MeetingEngine? _engine;
  final QriibRecordings? _recordings;

  /// Opens a meeting using a trusted, fresh service-issued [finalLink].
  /// Camera permission is requested only when video is available; microphone
  /// permission is always requested. A cancelled prejoin returns without joining.
  /// Prejoin media settings and selected audio devices are applied to the meeting.
  /// [roomId] overrides the link's room ID for recording commands, which also
  /// require a recording service and tool token. [userImage] is reserved.
  /// [onDisconnected] runs when the meeting route completes, not on a media
  /// disconnect or prejoin cancellation.
  Future<void> join({
    required BuildContext context,
    required String finalLink,
    String? userName,
    String? userImage,
    String? roomId,
    QriibMeetingConfiguration? configuration,
    VoidCallback? onDisconnected,
  }) async {
    final resolvedConfiguration =
        configuration ?? const QriibMeetingConfiguration();
    final featureConfiguration =
        await resolvedConfiguration.features.loadSettings();
    final endpoint = resolvedConfiguration.trustedToolTokenRenewalEndpoint;
    if (endpoint != null) validateToolRenewalEndpoint(endpoint);
    if (resolvedConfiguration.polls != null) {
      validateServiceConfiguration(resolvedConfiguration.polls!);
    }
    final credentials = const FinalLinkParser().parse(finalLink);
    final chatConfiguration =
        resolveMeetingChatConfiguration(resolvedConfiguration, credentials);
    final requiresVideo = resolvedConfiguration.videoAvailable;
    final requiredPermissions = <Permission>[
      if (requiresVideo) Permission.camera,
      Permission.microphone,
    ];
    final savedLanguage = featureConfiguration.initialSettings?['language'];
    final language = savedLanguage is String
        ? savedLanguage
        : featureConfiguration.languageCode;
    final preJoin = resolvedConfiguration.preJoin.localized(
        (s) => meetingText(s, language, featureConfiguration.labels),
        isArabicMeetingLocale(language)
            ? TextDirection.rtl
            : TextDirection.ltr);
    while (true) {
      final permissions = await requiredPermissions.request();
      final missing =
          requiredPermissions.where((p) => permissions[p]?.isGranted != true);
      if (missing.isEmpty) break;
      if (!resolvedConfiguration.preJoin.enabled) {
        throw QriibMeetException(requiresVideo
            ? 'Camera and microphone permissions are required to join a meeting.'
            : 'Microphone permission is required to join an audio meeting.');
      }
      if (!context.mounted) return;
      final config = preJoin;
      final retry = await showDialog<bool>(
        context: context,
        builder: (dialog) => Directionality(
            textDirection: config.textDirection!,
            child: AlertDialog(
              title: Text(config.permissionTitle),
              content: Text(missing
                  .map((p) => p == Permission.camera
                      ? config.cameraPermissionMessage
                      : config.microphonePermissionMessage)
                  .join('\n')),
              actions: [
                if (missing
                    .any((p) => permissions[p]?.isPermanentlyDenied == true))
                  TextButton(
                      onPressed: openAppSettings,
                      child: Text(config.settingsLabel)),
                TextButton(
                    onPressed: () => Navigator.pop(dialog, false),
                    child: Text(config.cancelLabel)),
                TextButton(
                    onPressed: () => Navigator.pop(dialog, true),
                    child: Text(config.retryLabel)),
              ],
            )),
      );
      if (retry != true || !context.mounted) return;
    }
    if (!context.mounted) return;

    var initialCameraEnabled = requiresVideo &&
        !((featureConfiguration.initialSettings?['joinCameraOff'] is bool
                ? featureConfiguration.initialSettings!['joinCameraOff'] as bool
                : null) ??
            featureConfiguration.joinCameraOff);
    var initialMicrophoneEnabled =
        !((featureConfiguration.initialSettings?['joinMuted'] is bool
                ? featureConfiguration.initialSettings!['joinMuted'] as bool
                : null) ??
            featureConfiguration.joinMuted);
    String? videoInputId;
    QriibAudioDevice? selectedAudioInput;
    QriibAudioDevice? selectedAudioOutput;

    if (resolvedConfiguration.preJoin.enabled) {
      final previewSession = createQriibPreJoinSession(
        await (_engine ?? MediaMeetingEngine(previewVideo: requiresVideo))
            .createPreview(),
      );
      QriibPreJoinResult? result;
      try {
        if (!context.mounted) return;
        result = await Navigator.of(context).push<QriibPreJoinResult>(
          PageRouteBuilder<QriibPreJoinResult>(
            pageBuilder: (_, __, ___) => QriibPreJoinView(
              session: previewSession,
              roomTitle: resolvedConfiguration.preJoin.title ??
                  resolvedConfiguration.title,
              configuration: preJoin,
            ),
            fullscreenDialog: true,
          ),
        );
      } finally {
        await previewSession.dispose();
      }
      if (result == null) return;
      initialCameraEnabled = requiresVideo && result.cameraEnabled;
      videoInputId = result.selectedVideoInputId;
      initialMicrophoneEnabled = result.microphoneEnabled;
      selectedAudioInput = result.selectedAudioInput;
      selectedAudioOutput = result.selectedAudioOutput;
    }

    if (!context.mounted) return;
    final events = MeetingEventHub(resolvedConfiguration.onEvent);
    if (resolvedConfiguration.trustedChatServiceEndpoint != null &&
        chatConfiguration == null) {
      events.add(QriibMeetingEvent(QriibEventChannel.chat, 'unavailable'));
    }
    final canShareScreen = await supportsScreenShare(
        useIOSBroadcastExtension:
            resolvedConfiguration.features.useIOSBroadcastExtension);
    if (!context.mounted) {
      events.close();
      return;
    }
    final engine = _engine ??
        MediaMeetingEngine(
            videoInputId: videoInputId,
            useIOSBroadcastExtension:
                resolvedConfiguration.features.useIOSBroadcastExtension,
            onEvent: events.add);
    late final MeetingEngineSession engineSession;
    try {
      engineSession = await engine.connect(
        credentials,
        initialCameraEnabled: initialCameraEnabled,
        initialMicrophoneEnabled: initialMicrophoneEnabled,
        localUserName: userName,
      );
    } catch (_) {
      events
          .add(QriibMeetingEvent(QriibEventChannel.media, 'connectionFailed'));
      events.close();
      rethrow;
    }
    QriibMeetingSession? session;
    QriibChatClient? chat;
    QriibPollsClient? polls;
    try {
      if (!context.mounted) return;
      MeetingRenewalIdentity? identity;
      if (endpoint != null &&
          credentials.fullToken != null &&
          credentials.toolToken != null &&
          engineSession is MeetingRenewalIdentitySource) {
        try {
          identity = await (engineSession as MeetingRenewalIdentitySource)
              .renewalIdentity()
              .timeout(const Duration(seconds: 2));
        } catch (_) {
          // Renewal is best effort and must not prevent joining.
        }
      }
      if (endpoint != null && identity == null) {
        events.add(QriibMeetingEvent(QriibEventChannel.renewal, 'unavailable'));
      }
      if (selectedAudioInput != null) {
        await engineSession.selectAudioInput(selectedAudioInput);
      }
      if (selectedAudioOutput != null) {
        await engineSession.selectAudioOutput(selectedAudioOutput);
      }
      if (!context.mounted) return;
      if (chatConfiguration != null) {
        chat = QriibChatClient(
            configuration: chatConfiguration, onEvent: events.add);
      }
      if (resolvedConfiguration.polls != null) {
        polls = QriibPollsClient(
            configuration: resolvedConfiguration.polls!, onEvent: events.add);
      }
      final connectedSession = createQriibMeetingSession(
        engineSession,
        features: featureConfiguration,
        canShareScreen: canShareScreen,
        events: events,
        chat: chat,
        polls: polls,
        recordings: _recordings,
        roomId: roomId ?? credentials.roomId,
        toolToken: credentials.toolToken,
        renewalEndpoint: identity == null ? null : endpoint,
        renewalFullToken: credentials.fullToken,
        renewalRoomId: identity?.roomId,
        renewalRoomSid: identity?.roomSid,
        renewalUserId: identity?.userId,
        renewalUserSid: identity?.userSid,
        recordingConfirmationTimeout:
            resolvedConfiguration.recordingConfirmationTimeout,
        onRecordingCommandRequested:
            resolvedConfiguration.onRecordingCommandRequested,
        onRecordingCommandAccepted:
            resolvedConfiguration.onRecordingCommandAccepted,
        onRecordingCommandFailed:
            resolvedConfiguration.onRecordingCommandFailed,
        onRecordingStatusChanged:
            resolvedConfiguration.onRecordingStatusChanged,
        onRecordingConfirmationTimeout:
            resolvedConfiguration.onRecordingConfirmationTimeout,
      );
      session = connectedSession;
      // Service failures are reported as events without ending media playback.
      if (chat != null) unawaited(chat.connect().catchError((Object _) {}));
      if (polls != null) unawaited(polls.connect().catchError((Object _) {}));
      try {
        resolvedConfiguration.onSessionReady?.call(connectedSession);
      } catch (_) {}
      if (!context.mounted ||
          meetingSessionHasLeft(connectedSession) ||
          connectedSession.state.value.isDisconnected) {
        return;
      }
      final route = PageRouteBuilder<void>(
        pageBuilder: (_, __, ___) => QriibMeetingView(
          session: connectedSession,
          configuration: resolvedConfiguration,
        ),
        fullscreenDialog: true,
      );
      await Navigator.of(context).push<void>(route);
      // An external pop resolves push before the route's exit animation ends.
      // Keep the session usable until all route widgets have been removed.
      await route.completed;
    } finally {
      // The view may already be leaving. The adapter shares that cleanup
      // future, so join never completes before media resources are released.
      if (session != null) {
        await session.leave();
      } else {
        chat?.dispose();
        polls?.dispose();
        try {
          await engineSession.leave();
        } finally {
          events.close();
        }
      }
    }
    onDisconnected?.call();
  }
}
