import 'package:flutter/widgets.dart';

import 'qriib_meeting_configuration.dart';
import 'qriib_prejoin_session.dart';

/// Builds a replacement lobby body from local preview state.
///
/// Use the session for preview media and routing. Invoke `onJoin` to pop the
/// lobby with its current camera/microphone flags; it does not itself connect
/// a meeting. The enclosing join flow owns preview cleanup. Custom UI is
/// responsible for its controls and device-selection presentation, and must
/// await media operations and handle failures.
typedef QriibPreJoinBuilder = Widget Function(
  BuildContext context,
  QriibPreJoinState state,
  QriibPreJoinSession session,
  VoidCallback onJoin,
);

/// Options for the local media preview before a meeting connects.
///
/// Disabled by default. Preview does not connect to a room. Camera/microphone
/// enabled flags and selected audio input/output devices are forwarded when
/// joining. The built-in preview starts local camera and microphone capture;
/// keep pre-join disabled for a camera-free audio-only join.
class QriibPreJoinConfiguration {
  /// Creates optional lobby settings with preview disabled by default.
  ///
  /// Uses the default dark theme and shows the device selector when the
  /// reported capabilities support it. Title and custom builder default to null.
  const QriibPreJoinConfiguration({
    this.enabled = false,
    this.theme = const QriibMeetingTheme(),
    this.title,
    this.joinButtonText = 'Join meeting',
    this.microphoneLabel = 'Microphone',
    this.speakerLabel = 'Speaker',
    this.cameraLabel = 'Camera',
    this.cameraSelectionError = 'Could not switch camera.',
    this.lobbyLabel = 'Before joining',
    this.cancelLabel = 'Cancel',
    this.textDirection,
    this.permissionTitle = 'Device permissions',
    this.cameraPermissionMessage = 'Allow camera access to preview your video.',
    this.microphonePermissionMessage =
        'Allow microphone access to preview your audio.',
    this.retryLabel = 'Try again',
    this.settingsLabel = 'Open settings',
    this.inactiveControlColor = const Color(0xFF1F1F1E),
    this.showDeviceSelector = true,
    this.builder,
  });

  /// Whether the join flow opens a lobby before connecting; defaults to false.
  ///
  /// This flag is interpreted by the join flow, not by a directly mounted view.
  final bool enabled;

  /// Lobby visual tokens; defaults independently to [QriibMeetingTheme].
  ///
  /// A meeting theme override is not automatically copied into this value.
  final QriibMeetingTheme theme;

  /// Optional lobby title resolved by the join flow.
  ///
  /// Null uses the meeting configuration title. A directly mounted pre-join
  /// view instead uses its required `roomTitle`.
  final String? title;

  /// Label of the default join button.
  final String joinButtonText;

  /// Fallback input label when no selected device is known.
  final String microphoneLabel;

  /// Fallback output label when no selected device is known.
  final String speakerLabel;
  final TextDirection? textDirection;
  final String lobbyLabel, cancelLabel;
  final String cameraSelectionError;
  final String cameraLabel,
      permissionTitle,
      cameraPermissionMessage,
      microphonePermissionMessage,
      retryLabel,
      settingsLabel;

  /// Background of disabled camera, microphone and speakerphone controls.
  final Color inactiveControlColor;

  /// Shows the default device-picker area when capable; defaults to true.
  ///
  /// Does not hide the separate speakerphone toggle or change hardware routing.
  /// A custom [builder] decides which controls to show.
  final bool showDeviceSelector;

  /// Optional lobby body replacement; null uses the built-in preview UI.
  ///
  /// The enclosing scaffold and safe area remain. Custom content owns its
  /// controls, navigation actions, and handling of operation failures.
  final QriibPreJoinBuilder? builder;

  QriibPreJoinConfiguration localized(
          String Function(String) t, TextDirection direction) =>
      QriibPreJoinConfiguration(
        enabled: enabled,
        theme: theme,
        title: title,
        builder: builder,
        inactiveControlColor: inactiveControlColor,
        showDeviceSelector: showDeviceSelector,
        textDirection: textDirection ?? direction,
        lobbyLabel: t(lobbyLabel),
        cancelLabel: t(cancelLabel),
        joinButtonText: t(joinButtonText),
        microphoneLabel: t(microphoneLabel),
        speakerLabel: t(speakerLabel),
        cameraLabel: t(cameraLabel),
        cameraSelectionError: t(cameraSelectionError),
        permissionTitle: t(permissionTitle),
        cameraPermissionMessage: t(cameraPermissionMessage),
        microphonePermissionMessage: t(microphonePermissionMessage),
        retryLabel: t(retryLabel),
        settingsLabel: t(settingsLabel),
      );
}
