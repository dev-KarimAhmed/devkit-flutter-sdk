import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:fluentui_system_icons/fluentui_system_icons.dart';

import '../chat/qriib_chat.dart';
import '../services/qriib_service_connection.dart';
import 'qriib_audio_device.dart';
import 'qriib_meeting_events.dart';
import 'qriib_meeting_ui.dart';
import 'qriib_meeting_features.dart';
import 'qriib_meeting_texts.dart';
import 'qriib_prejoin_configuration.dart';

/// A provider-neutral snapshot of a participant shown in a meeting.
///
/// Values describe reported state, not independently verified media delivery.
class QriibMeetingParticipant {
  /// Creates a participant snapshot.
  ///
  /// Camera and microphone default to enabled; screen sharing and speaking
  /// default to false. Connection quality defaults to unknown.
  const QriibMeetingParticipant({
    required this.id,
    required this.label,
    required this.isLocal,
    this.isScreenSharing = false,
    this.isMicrophoneEnabled = true,
    this.isCameraEnabled = true,
    this.isSpeaking = false,
    this.connectionQuality = QriibConnectionQuality.unknown,
  });

  /// Opaque session participant identifier used to locate a video view.
  final String id;

  /// Display label supplied by the session, not by the join UI arguments.
  final String label;

  /// Whether this snapshot represents the participant on this device.
  final bool isLocal;

  /// Whether the session reports an active screen-share track; defaults to false.
  final bool isScreenSharing;

  /// Reported microphone state; defaults to true for constructed snapshots.
  final bool isMicrophoneEnabled;

  /// Reported camera state; defaults to true for constructed snapshots.
  final bool isCameraEnabled;

  /// Whether the session reports this participant as speaking; defaults to false.
  final bool isSpeaking;

  /// Reported connection quality, or [QriibConnectionQuality.unknown] by default.
  final QriibConnectionQuality connectionQuality;
}

/// Media-engine connection quality classification.
///
/// These values do not define latency, bitrate, or loss thresholds in this facade.
enum QriibConnectionQuality {
  /// No quality classification is available.
  unknown,

  /// The media engine reports a lost connection.
  lost,

  /// The media engine reports poor quality.
  poor,

  /// The media engine reports good quality.
  good,

  /// The media engine reports excellent quality.
  excellent
}

/// How the default meeting view lays out participants.
enum QriibMeetingViewMode {
  /// A stage prioritizing a screen share, pinned participant, then speaker.
  ///
  /// A local self-view is shown when another participant occupies the stage.
  speaker,

  /// A participant grid, or a screen-share stage with other participants below.
  gallery,
}

/// Recording activity observed in the connected room, not file readiness.
enum QriibRecordingStatus {
  /// No reliable current room recording state is available.
  unknown,

  /// The room reports an active recording.
  active,

  /// The room reports no active recording.
  inactive,
}

/// Current controls and participant state for a Qriib meeting.
class QriibMeetingState {
  /// Creates a presentation snapshot of a meeting and local controls.
  ///
  /// Capability flags describe the engine or configured services; they do not
  /// guarantee permission or successful execution of a subsequent command.
  const QriibMeetingState({
    required this.participants,
    this.isDisconnected = false,
    this.cameraEnabled = true,
    this.microphoneEnabled = true,
    this.screenShareEnabled = false,
    this.canShareScreen = true,
    this.isRecording = false,
    this.canControlRecording = false,
    this.recordingActionInProgress = false,
    this.recordingStatus = QriibRecordingStatus.unknown,
    this.recordingAwaitingConfirmation = false,
    this.recordingOutcomeUnconfirmed = false,
    this.audioInputs = const [],
    this.audioOutputs = const [],
    this.selectedAudioInputId,
    this.selectedAudioOutputId,
    this.speakerOn = true,
    this.canSelectSpecificDevice = false,
    this.canToggleSpeakerphone = false,
    this.canSwitchCameraPosition = false,
  });

  /// Participants in session-provided order; treat the list as read-only.
  final List<QriibMeetingParticipant> participants;

  /// True when the session was disconnected by the server or media engine.
  final bool isDisconnected;

  /// Reported local camera state; defaults to true.
  final bool cameraEnabled;

  /// Reported local microphone state; defaults to true.
  final bool microphoneEnabled;

  /// Whether the local session reports screen sharing; defaults to false.
  ///
  /// Read this after a capture request: declining capture consent may leave
  /// it false even when the request completes without an error.
  final bool screenShareEnabled;

  /// Whether this host supports system screen capture.
  final bool canShareScreen;

  /// Local recording command state, initially false for a new session.
  ///
  /// Updated after this session's start/stop request succeeds. It is not a
  /// server status subscription and does not reflect other clients' commands.
  final bool isRecording;

  /// Whether a recording service, room ID, and tool token were supplied.
  ///
  /// This is a local availability check, not confirmation of server access.
  final bool canControlRecording;

  /// True while this session is awaiting a recording start/stop request.
  final bool recordingActionInProgress;

  /// Recording activity exposed by the connected room, or unknown when the
  /// underlying engine cannot provide a value. After reconnect, the bundled
  /// engine may expose cached state until a fresh room update arrives. This
  /// does not indicate whether the recording file has finished processing.
  final QriibRecordingStatus recordingStatus;

  /// Whether a command was accepted but its matching room state is not yet seen.
  final bool recordingAwaitingConfirmation;

  /// Whether the last recording command's outcome could not be confirmed.
  final bool recordingOutcomeUnconfirmed;

  /// True on mobile, where the camera can be flipped between front and back.
  final bool canSwitchCameraPosition;

  /// Enumerated microphone devices, empty by default; treat as read-only.
  final List<QriibAudioDevice> audioInputs;

  /// Enumerated playback devices, empty by default; treat as read-only.
  final List<QriibAudioDevice> audioOutputs;

  /// Selected microphone identifier, or null when no selection is reported.
  final String? selectedAudioInputId;

  /// Selected playback identifier, or null when no selection is reported.
  final String? selectedAudioOutputId;

  /// Reported speakerphone preference; defaults to true.
  ///
  /// The default engine also uses true when hardware reports no preference;
  /// this is not proof of the physical audio route.
  final bool speakerOn;

  /// Whether the session offers selection of individual audio devices.
  ///
  /// Defaults to false; consult this rather than assuming platform support.
  final bool canSelectSpecificDevice;

  /// Whether the session offers a speakerphone toggle; defaults to false.
  final bool canToggleSpeakerphone;
}

/// Media controls and observable state supplied to meeting builders.
///
/// Await operations and handle failures in custom controls. Platform setup,
/// permissions, hardware, and service policy can limit media operations.
/// Stop using the session and remove application listeners when leaving.
abstract interface class QriibMeetingSession {
  /// Current snapshot and subsequent updates while the session is active.
  ///
  /// Consumers own any listeners they add; the notifier belongs to the session.
  ValueListenable<QriibMeetingState> get state;

  /// Requests a local camera state change; may fail if capture is unavailable.
  ///
  /// Calling this directly does not invoke configuration UI callbacks.
  Future<void> setCameraEnabled(bool enabled);

  /// Requests a local microphone state change; may fail if capture is unavailable.
  ///
  /// Calling this directly does not invoke configuration UI callbacks.
  Future<void> setMicrophoneEnabled(bool enabled);

  /// Requests starting or stopping local screen capture.
  ///
  /// The host must supply required platform capture setup and permissions.
  /// Consent may be declined without an error; inspect [state] for the result.
  /// Calling this directly does not invoke configuration UI callbacks.
  Future<void> setScreenShareEnabled(bool enabled);

  /// Sends a server-side recording command using this session's credentials.
  ///
  /// Throws `QriibSessionException` when recording access is not configured.
  /// The SDK adapter ignores requests while another recording command is in
  /// flight or awaiting confirmation, or when a known room state already matches
  /// [enabled]. Completion means the request was accepted, not that recording
  /// has changed or its file is ready; observe [QriibMeetingState.recordingStatus].
  Future<void> setRecordingEnabled(bool enabled);

  /// Switches the local camera between its front and back lenses. Only
  /// meaningful on mobile; see [QriibMeetingState.canSwitchCameraPosition].
  Future<void> switchCamera();

  /// Requests an input from [QriibMeetingState.audioInputs].
  ///
  /// Use current enumerated devices and check the selection capability. The
  /// default engine ignores IDs that are not present in its input list.
  Future<void> selectAudioInput(QriibAudioDevice device);

  /// Requests an output from [QriibMeetingState.audioOutputs].
  ///
  /// Use current enumerated devices and check the selection capability. The
  /// default engine ignores IDs that are not present in its output list.
  Future<void> selectAudioOutput(QriibAudioDevice device);

  /// Requests a speakerphone preference where the session supports it.
  ///
  /// Check [QriibMeetingState.canToggleSpeakerphone]; the operating system
  /// ultimately controls audio routing.
  Future<void> setSpeakerphoneOn(bool enabled);

  /// Leaves the local meeting and releases its session resources.
  ///
  /// This does not end the server room or pop a Flutter route. The default view
  /// handles its own route after an approved leave and also calls this during
  /// disposal. Do not keep using the session after leaving.
  Future<void> leave();

  /// Builds the current video surface for a participant from [state].
  ///
  /// A placeholder may be returned when no track or matching participant is
  /// available. The default engine prefers a screen-share track over camera.
  Widget videoViewFor(QriibMeetingParticipant participant);
}

/// Builds a replacement participant tile using the supplied video surface.
///
/// May be called for stage, self-view, and gallery tiles. The builder controls
/// its own labels, media visibility, and interactions; default tile flags do
/// not automatically apply to its returned widget.
typedef QriibParticipantBuilder = Widget Function(
  BuildContext context,
  QriibMeetingParticipant participant,
  Widget video,
  QriibMeetingSession session,
);

/// Builds a replacement top bar from the current state and session.
///
/// Only called when the top bar is enabled. The result remains inside the
/// default view's safe-area and auto-hide wrapper; custom actions must handle
/// their own errors, leave confirmation, and navigation.
typedef QriibMeetingTopBarBuilder = Widget Function(
  BuildContext context,
  QriibMeetingState state,
  QriibMeetingSession session,
);

/// Builds a replacement controls region from current state and session.
///
/// The result remains inside the bottom safe-area and auto-hide wrapper.
/// Default control visibility flags, media callbacks, and leave confirmation
/// are not automatically applied to actions in a custom widget.
typedef QriibMeetingControlsBuilder = Widget Function(
  BuildContext context,
  QriibMeetingState state,
  QriibMeetingSession session,
);

/// Receives the requested media value after a default UI operation completes.
///
/// Used for camera, microphone, and screen-share controls. Not a subscription
/// to session state changes; direct session calls do not trigger this callback.
/// For capture requests, consult session state for the actual sharing result.
typedef QriibMeetingMediaChanged = void Function(
  QriibMeetingSession session,
  bool enabled,
);

/// Decides whether a built-in leave action may leave and pop its route.
///
/// Return true to proceed, false to remain. This replaces the default
/// confirmation prompt, but does not intercept external navigation or view
/// disposal. Custom controls must implement their own leave flow.
typedef QriibMeetingLeaveRequested = FutureOr<bool> Function(
  QriibMeetingSession session,
);

/// Visual tokens consumed by the built-in meeting and pre-join widgets.
///
/// Defaults provide dark surfaces and rounded Material icons. These tokens do
/// not replace the application's Flutter theme or style custom builders.
class QriibMeetingTheme {
  /// Creates the meeting tool palette, Geist typography, and Fluent icons.
  ///
  /// Each token can be overridden independently; custom builders must opt in
  /// to using these values.
  const QriibMeetingTheme({
    this.backgroundColor = const Color(0xFF08080B),
    this.surfaceColor = const Color(0xFF111114),
    this.primaryColor = const Color(0xFF4668E7),
    this.dangerColor = const Color(0xFFD9393F),
    this.tileColor = const Color(0xFF111110),
    this.chromeColor = const Color(0xE6090909),
    this.dockColor = const Color(0xC2000000),
    this.controlColor = const Color(0xFF1F1F1E),
    this.activeControlColor = const Color(0xFFE8E8EA),
    this.onActiveControlColor = Colors.black,
    this.inputColor = const Color(0xFF19191C),
    this.incomingMessageColor = const Color(0xFF18181B),
    this.outgoingMessageColor = const Color(0xFF2A3052),
    this.nameplateColor = const Color(0xCC0A0A0A),
    this.avatarColor,
    this.avatarForegroundColor,
    this.fontFamily = 'packages/qriib_wiisaal/Geist',
    this.fontFamilyFallback = const ['packages/qriib_wiisaal/Almarai'],
    this.avatarFontFamilyFallback = const ['packages/qriib_wiisaal/ReadexPro'],
    this.textTheme,
    this.chatIcon = FluentIcons.chat_24_filled,
    this.raiseHandIcon = FluentIcons.emoji_hand_24_filled,
    this.audioIcon = FluentIcons.speaker_2_24_filled,
    this.moreIcon = FluentIcons.chevron_up_24_filled,
    this.closeIcon = FluentIcons.chevron_left_24_filled,
    this.sendIcon = FluentIcons.arrow_up_24_filled,
    this.attachmentIcon = FluentIcons.add_24_filled,
    this.foregroundColor = Colors.white,
    this.secondaryForegroundColor = Colors.white70,
    this.participantNameStyle = const TextStyle(
      color: Colors.white,
      fontSize: 12,
      fontWeight: FontWeight.w600,
    ),
    this.topBarTextStyle = const TextStyle(
      color: Colors.white,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    ),
    this.cameraOnIcon = FluentIcons.video_28_filled,
    this.cameraOffIcon = FluentIcons.video_off_28_filled,
    this.microphoneOnIcon = FluentIcons.mic_28_filled,
    this.microphoneOffIcon = FluentIcons.mic_off_28_filled,
    this.screenShareOnIcon = Icons.stop_screen_share_rounded,
    this.screenShareOffIcon = Icons.screen_share_rounded,
    this.recordingOnIcon = Icons.stop_circle_rounded,
    this.recordingOffIcon = Icons.fiber_manual_record_rounded,
    this.switchCameraIcon = Icons.cameraswitch_rounded,
    this.leaveIcon = FluentIcons.call_end_28_filled,
    this.speakingColor = const Color(0xFFEEEEEE),
    this.galleryViewIcon = Icons.grid_view_rounded,
    this.speakerViewIcon = Icons.person_rounded,
    this.participantsIcon = FluentIcons.people_24_filled,
  });

  /// Background color of the meeting and prejoin scaffolds.
  final Color backgroundColor;
  final Color chromeColor, dockColor, controlColor, activeControlColor;
  final Color onActiveControlColor, inputColor, incomingMessageColor;
  final Color outgoingMessageColor, nameplateColor;

  /// Overrides the meeting tool's deterministic participant avatar palette.
  /// Null selects a stable color pair based on the participant's ID.
  final Color? avatarColor, avatarForegroundColor;
  final String fontFamily;
  final List<String> fontFamilyFallback, avatarFontFamilyFallback;
  final TextTheme? textTheme;
  final IconData chatIcon,
      raiseHandIcon,
      audioIcon,
      moreIcon,
      closeIcon,
      sendIcon,
      attachmentIcon;

  /// Scoped to the SDK's UI; never changes the host application's theme.
  ThemeData get materialTheme {
    final base = ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        fontFamily: fontFamily,
        fontFamilyFallback: fontFamilyFallback,
        scaffoldBackgroundColor: backgroundColor,
        colorScheme: ColorScheme.fromSeed(
                seedColor: primaryColor,
                brightness: Brightness.dark,
                surface: surfaceColor)
            .copyWith(
                primary: primaryColor,
                onSurface: foregroundColor,
                error: dangerColor));
    return base.copyWith(
        textTheme: (textTheme ?? base.textTheme).apply(
            fontFamily: fontFamily,
            fontFamilyFallback: fontFamilyFallback,
            bodyColor: foregroundColor,
            displayColor: foregroundColor));
  }

  /// Surface color used by bars and modal sheets.
  final Color surfaceColor;

  /// Accent color for selected or enabled controls.
  final Color primaryColor;

  /// Color used for leave and destructive-action styling.
  final Color dangerColor;

  /// Background color behind participant and preview media.
  final Color tileColor;

  /// Primary foreground color for built-in controls and modal content.
  final Color foregroundColor;

  /// Secondary foreground color for less prominent built-in UI text and icons.
  final Color secondaryForegroundColor;

  /// Text style used for default participant labels.
  final TextStyle participantNameStyle;

  /// Text style used for the default title and prominent bar text.
  final TextStyle topBarTextStyle;

  /// Camera-control icon shown while the camera is enabled.
  final IconData cameraOnIcon;

  /// Camera-control icon shown while the camera is disabled.
  final IconData cameraOffIcon;

  /// Microphone-control icon shown while the microphone is enabled.
  final IconData microphoneOnIcon;

  /// Microphone-control icon shown while the microphone is disabled.
  final IconData microphoneOffIcon;

  /// Screen-share icon shown while local sharing is active.
  final IconData screenShareOnIcon;

  /// Screen-share icon shown while local sharing is inactive.
  final IconData screenShareOffIcon;

  /// Recording-control icon shown when local command state is recording.
  final IconData recordingOnIcon;

  /// Recording-control icon shown when local command state is stopped.
  final IconData recordingOffIcon;

  /// Icon for switching the local camera position.
  final IconData switchCameraIcon;

  /// Icon for the built-in leave action.
  final IconData leaveIcon;

  /// Speaking border accent; defaults to `Color(0xFFEEEEEE)`.
  final Color speakingColor;

  /// Switch-to-gallery icon; defaults to [Icons.grid_view_rounded].
  final IconData galleryViewIcon;

  /// Switch-to-speaker icon; defaults to [Icons.person_rounded].
  final IconData speakerViewIcon;

  /// Participants control icon; defaults to [FluentIcons.people_24_filled].
  final IconData participantsIcon;
}

/// Presentation options for the built-in meeting view and replacement slots.
///
/// Visibility flags do not change media capture or service permissions.
/// Custom builders replace their regions and must implement their own actions.
class QriibMeetingConfiguration {
  /// Creates the default speaker layout with dark styling and visible controls.
  ///
  /// Pre-join and the explicit layout toggle are disabled by default. Swiping,
  /// leave confirmation, the timer, and media controls are enabled; bars
  /// automatically hide after five seconds unless configured otherwise.
  const QriibMeetingConfiguration({
    this.theme = const QriibMeetingTheme(),
    this.ui = const QriibMeetingUi(),
    this.viewBuilder,
    this.stageBuilder,
    this.chatBuilder,
    this.participantsBuilder,
    this.leaveConfirmationBuilder,
    this.audioDevicesBuilder,
    this.controlBuilder,
    this.showRaiseHandControl = true,
    this.texts = const QriibMeetingTexts(),
    this.title = 'Meeting',
    this.showParticipantNames = true,
    this.showTopBar = true,
    this.showCameraControl = true,
    this.showMicrophoneControl = true,
    this.showScreenShareControl = true,
    this.showRecordingControl = true,
    this.showRecordingError = true,
    this.showRecordingStoppedMessage = true,
    this.showSwitchCameraControl = true,
    this.showAudioDeviceControl = true,
    this.showLeaveControl = true,
    this.showParticipantsList = true,
    this.showViewModeToggle = false,
    this.showMeetingTimer = true,
    this.confirmLeave = true,
    this.initialViewMode = QriibMeetingViewMode.speaker,
    this.enableViewModeSwipe = true,
    this.controlsAutoHideDelay = const Duration(seconds: 5),
    this.videoAvailable = true,
    this.preJoin = const QriibPreJoinConfiguration(),
    this.features = const QriibMeetingFeatures(),
    this.participantBuilder,
    this.topBarBuilder,
    this.controlsBuilder,
    this.onCameraChanged,
    this.onMicrophoneChanged,
    this.onScreenShareChanged,
    this.trustedToolTokenRenewalEndpoint,
    this.trustedChatServiceEndpoint,
    this.chat,
    this.polls,
    this.showChatControl = true,
    this.chatAttachmentPicker,
    this.onEvent,
    this.onSessionReady,
    this.recordingConfirmationTimeout = const Duration(seconds: 10),
    this.onRecordingCommandRequested,
    this.onRecordingCommandAccepted,
    this.onRecordingCommandFailed,
    this.onRecordingStatusChanged,
    this.onRecordingConfirmationTimeout,
    this.onLeaveRequested,
  });

  /// Copies presentation labels while preserving callbacks and service settings.
  QriibMeetingConfiguration withTexts(QriibMeetingTexts value) =>
      QriibMeetingConfiguration(
        theme: theme,
        ui: ui,
        viewBuilder: viewBuilder,
        stageBuilder: stageBuilder,
        chatBuilder: chatBuilder,
        participantsBuilder: participantsBuilder,
        leaveConfirmationBuilder: leaveConfirmationBuilder,
        audioDevicesBuilder: audioDevicesBuilder,
        controlBuilder: controlBuilder,
        showRaiseHandControl: showRaiseHandControl,
        texts: value,
        title: title,
        showParticipantNames: showParticipantNames,
        showTopBar: showTopBar,
        showCameraControl: showCameraControl,
        showMicrophoneControl: showMicrophoneControl,
        showScreenShareControl: showScreenShareControl,
        showRecordingControl: showRecordingControl,
        showRecordingError: showRecordingError,
        showRecordingStoppedMessage: showRecordingStoppedMessage,
        showSwitchCameraControl: showSwitchCameraControl,
        showAudioDeviceControl: showAudioDeviceControl,
        showLeaveControl: showLeaveControl,
        showParticipantsList: showParticipantsList,
        showViewModeToggle: showViewModeToggle,
        showMeetingTimer: showMeetingTimer,
        confirmLeave: confirmLeave,
        initialViewMode: initialViewMode,
        enableViewModeSwipe: enableViewModeSwipe,
        controlsAutoHideDelay: controlsAutoHideDelay,
        videoAvailable: videoAvailable,
        preJoin: preJoin,
        features: features,
        participantBuilder: participantBuilder,
        topBarBuilder: topBarBuilder,
        controlsBuilder: controlsBuilder,
        onCameraChanged: onCameraChanged,
        onMicrophoneChanged: onMicrophoneChanged,
        onScreenShareChanged: onScreenShareChanged,
        trustedToolTokenRenewalEndpoint: trustedToolTokenRenewalEndpoint,
        trustedChatServiceEndpoint: trustedChatServiceEndpoint,
        chat: chat,
        polls: polls,
        showChatControl: showChatControl,
        chatAttachmentPicker: chatAttachmentPicker,
        onEvent: onEvent,
        onSessionReady: onSessionReady,
        recordingConfirmationTimeout: recordingConfirmationTimeout,
        onRecordingCommandRequested: onRecordingCommandRequested,
        onRecordingCommandAccepted: onRecordingCommandAccepted,
        onRecordingCommandFailed: onRecordingCommandFailed,
        onRecordingStatusChanged: onRecordingStatusChanged,
        onRecordingConfirmationTimeout: onRecordingConfirmationTimeout,
        onLeaveRequested: onLeaveRequested,
      );

  /// Visual tokens for the built-in meeting UI.
  final QriibMeetingFeatures features;
  final QriibMeetingTheme theme;
  final QriibMeetingUi ui;
  final bool showRaiseHandControl;

  /// Replace or decorate complete regions; defaultChild retains SDK actions.
  final QriibMeetingRegionBuilder? viewBuilder,
      stageBuilder,
      chatBuilder,
      participantsBuilder,
      leaveConfirmationBuilder,
      audioDevicesBuilder;
  final QriibMeetingControlBuilder? controlBuilder;

  /// Enables chat v2 with a token issued by your application backend.
  final QriibServiceConfiguration? chat;

  /// Trusted HTTPS chat endpoint for the chat_token in the final_link.
  /// Explicit [chat] configuration takes precedence. Missing chat_token leaves
  /// chat unavailable and emits a chat/unavailable event; media can still join.
  /// The endpoint is never taken from unsigned token claims.
  final Uri? trustedChatServiceEndpoint;

  /// Optional polls connection for receiving all poll-service events.
  final QriibServiceConfiguration? polls;

  /// Shows the chat button once the configured service has a chat credential.
  final bool showChatControl;

  /// Pick and upload using the supplied client; return null on cancellation.
  final Future<QriibChatAttachment?> Function(QriibChatClient)?
      chatAttachmentPicker;

  /// Called from before media connection until cleanup, including initial events.
  final void Function(QriibMeetingEvent)? onEvent;

  /// Provides session controls and optional QriibMeetingServices capabilities.
  final void Function(QriibMeetingSession)? onSessionReady;

  /// Labels and messages used by the built-in meeting interface.
  final QriibMeetingTexts texts;

  /// Title displayed in the meeting bar and used as the default prejoin title.
  final String title;

  /// Whether default participant tiles display name labels.
  final bool showParticipantNames;

  /// Whether the top-bar region, including a custom top bar, is displayed.
  final bool showTopBar;

  /// Whether the built-in camera toggle is shown; does not disable capture.
  final bool showCameraControl;

  /// Whether the built-in microphone toggle is shown; does not mute audio.
  final bool showMicrophoneControl;

  /// Shows the built-in screen-share toggle; defaults to true.
  ///
  /// Visibility does not indicate platform capture support or permission.
  final bool showScreenShareControl;

  /// Shows the recording toggle (true by default). It is disabled when local
  /// recording prerequisites are absent; this never starts recording on join.
  final bool showRecordingControl;

  /// Shows a generic, customizable message when the default recording control
  /// encounters an error. Raw error details are never displayed by the SDK.
  final bool showRecordingError;

  /// Notifies on an observed active-to-inactive recording transition.
  /// HTTP acknowledgement alone does not trigger the message. Set false to
  /// present your own notification through [onRecordingStatusChanged].
  final bool showRecordingStoppedMessage;

  /// Shows a control for flipping the local camera between front and back,
  /// when [QriibMeetingState.canSwitchCameraPosition] is true.
  final bool showSwitchCameraControl;

  /// Shows audio-routing controls when the engine reports device-selection
  /// or speakerphone support, regardless of the number of available devices.
  final bool showAudioDeviceControl;

  /// Whether the built-in controls include the leave action.
  final bool showLeaveControl;

  /// Shows the default header participants button and count badge.
  ///
  /// Defaults to true. The button opens a sheet with participant media states.
  final bool showParticipantsList;

  /// Shows a layout switch in the expanded dock; defaults to false.
  ///
  /// Swiping can switch layouts independently through [enableViewModeSwipe].
  final bool showViewModeToggle;

  /// Shows local elapsed view time in the default top bar; defaults to true.
  ///
  /// Starts when the view is initialized, not at the server room start time.
  /// It does not enforce a meeting duration.
  final bool showMeetingTimer;

  /// Prompts before a built-in leave action; defaults to true.
  ///
  /// Ignored when [onLeaveRequested] is supplied. Does not intercept route
  /// removal, system back navigation, or disposal.
  final bool confirmLeave;

  /// Layout used when the view state is created; defaults to speaker mode.
  ///
  /// This is an initial value, not a controller for subsequent layout changes.
  final QriibMeetingViewMode initialViewMode;

  /// Enables horizontal swiping between layouts; defaults to true.
  ///
  /// Disabling it does not disable the explicit toggle or pinning, which can
  /// also switch the view to speaker mode.
  final bool enableViewModeSwipe;

  /// Delay for automatically hiding the bars; defaults to five seconds.
  ///
  /// The timer is scheduled on initialization and relevant UI interactions.
  /// Null disables that timer only: stage taps can still hide or reveal bars.
  final Duration? controlsAutoHideDelay;

  /// Whether default non-sharing tiles display their camera video.
  ///
  /// Defaults to true. False shows audio-style tiles but does not disable
  /// camera capture, hide the camera toggle, or alter permission requests.
  /// Screen-share tiles are still displayed; custom builders decide their UI.
  final bool videoAvailable;

  /// Optional lobby settings consumed by the meeting join flow.
  ///
  /// Disabled by default. Only camera and microphone enabled flags are
  /// explicitly passed from preview to connection, not selected device IDs.
  final QriibPreJoinConfiguration preJoin;

  /// Optional replacement for each default participant tile.
  final QriibParticipantBuilder? participantBuilder;

  /// Optional replacement top bar, used when [showTopBar] is true.
  final QriibMeetingTopBarBuilder? topBarBuilder;

  /// Optional replacement controls; built-in control visibility flags do not
  /// configure widgets returned by this builder.
  final QriibMeetingControlsBuilder? controlsBuilder;

  /// Called after a successful camera command from the built-in controls.
  final QriibMeetingMediaChanged? onCameraChanged;

  /// Called after a successful microphone command from the built-in controls.
  final QriibMeetingMediaChanged? onMicrophoneChanged;

  /// Called after a successful screen-share command from the built-in controls.
  final QriibMeetingMediaChanged? onScreenShareChanged;

  /// Opt-in trusted WSS endpoint for tool-token renewal. The endpoint receives
  /// credentials; it must have no user info, query, or fragment. Proxy logs may
  /// record query tokens. Renewal is best effort and backend compatibility is
  /// not yet verified.
  final Uri? trustedToolTokenRenewalEndpoint;

  /// Time to wait for a matching room state after a recording command succeeds.
  /// A timeout means the outcome is unconfirmed, not that the command failed.
  final Duration recordingConfirmationTimeout;

  /// Called immediately before the SDK adapter sends a recording command.
  /// The argument is true for start and false for stop. No-op calls do not fire.
  final ValueChanged<bool>? onRecordingCommandRequested;

  /// Called when the server accepts an SDK adapter command. This does not
  /// confirm the room state or mean the recording file is ready.
  final ValueChanged<bool>? onRecordingCommandAccepted;

  /// Called when the SDK adapter command fails. Its boolean is the requested
  /// target; no raw server error or credentials are exposed by this callback.
  final ValueChanged<bool>? onRecordingCommandFailed;

  /// Called for each distinct observed room recording status. The initial known
  /// snapshot is delivered as well. Status does not indicate file readiness.
  final ValueChanged<QriibRecordingStatus>? onRecordingStatusChanged;

  /// Called when the accepted command's matching room state is not observed
  /// before [recordingConfirmationTimeout]. The bool is its requested target.
  final ValueChanged<bool>? onRecordingConfirmationTimeout;

  /// Optional gate for the built-in leave action, replacing [confirmLeave].
  ///
  /// Does not guard direct navigation or automatic cleanup on view disposal.
  final QriibMeetingLeaveRequested? onLeaveRequested;
}
