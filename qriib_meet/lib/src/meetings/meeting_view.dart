import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qriib_wiisaal/meeting_components.dart';

/// Customizable built-in meeting UI for an already connected session.
///
/// Provides speaker and gallery layouts, a self-view, participant state, media
/// controls, a local elapsed timer, optional leave confirmation, and replacement
/// builder slots. It does not create a room, connect media, or open the optional
/// pre-join lobby.
///
/// The view owns leaving its supplied session: a permitted built-in leave
/// awaits session cleanup before popping its route; disposal also calls
/// [QriibMeetingSession.leave] if needed, without awaiting it. External
/// navigation and disposal bypass leave confirmation. Do not share one session
/// between independently disposed views, and handle asynchronous errors in
/// custom session controls.
class QriibMeetingView extends StatefulWidget {
  /// Presents [session] using default meeting styling unless overridden.
  ///
  /// The session must remain usable until this view leaves or is disposed.
  const QriibMeetingView({
    super.key,
    required this.session,
    this.configuration = const QriibMeetingConfiguration(),
  });

  /// Connected session supplying participant state, video, and media commands.
  ///
  /// The view leaves this session when it is disposed, if needed.
  final QriibMeetingSession session;

  /// Appearance, controls, replacement builders, and action callbacks.
  ///
  /// The `preJoin` setting is handled by the join flow, not by this widget.
  final QriibMeetingConfiguration configuration;

  /// Creates state responsible for layout, timers, controls, and session leave.
  @override
  State<QriibMeetingView> createState() => _QriibMeetingViewState();
}

const _chromeAnimation = Duration(milliseconds: 220);

class _QriibMeetingViewState extends State<QriibMeetingView> {
  QriibMeetingFeatureController? get _features =>
      widget.session is QriibMeetingFeatureServices
          ? (widget.session as QriibMeetingFeatureServices).features
          : null;
  StreamSubscription? _meetingEvents;
  void _featuresChanged() {
    if (mounted) {
      setState(() {
        if (_features?.locked('chat') == true) _chatVisible = false;
      });
    }
  }

  bool _locked(String service) => _features?.locked(service) ?? false;
  bool _left = false;
  bool _chatVisible = false;
  bool _dockExpanded = false;
  int _unread = 0;
  StreamSubscription? _chatEvents;
  final _busyControls = <QriibMeetingControl>{};

  void _handChanged() {
    if (mounted) setState(() {});
  }

  QriibChatClient? get _chat => widget.session is QriibMeetingServices
      ? (widget.session as QriibMeetingServices).chat
      : null;
  bool _chromeVisible = true;
  Timer? _hideTimer;
  final Stopwatch _elapsed = Stopwatch();
  late QriibMeetingViewMode _viewMode = widget.configuration.initialViewMode;
  late final PageController _pageController =
      PageController(initialPage: _viewMode.index);
  String? _pinnedParticipantId;
  String? _lastSpeakerId;
  late QriibRecordingStatus _lastRecordingStatus;

  QriibMeetingConfiguration get _configuration {
    final base = widget.configuration;
    final features = _features;
    return features?.configuration.enabled == true
        ? base.withTexts(
            base.texts.translated((value) => featureText(features!, value)))
        : base;
  }

  QriibMeetingTexts get _texts => _configuration.texts;

  @override
  void initState() {
    super.initState();
    _lastRecordingStatus = widget.session.state.value.recordingStatus;
    _features?.addListener(_featuresChanged);
    if (widget.session is QriibMeetingServices) {
      _meetingEvents =
          (widget.session as QriibMeetingServices).events.listen((event) {
        if (!mounted ||
            _left ||
            _features?.configuration.enabled != true ||
            _features?.joinLeaveNotices != true) {
          return;
        }
        if (['ParticipantConnectedEvent', 'ParticipantDisconnectedEvent']
            .contains(event.name)) {
          final person = meetingJson(event.data['participant']);
          if (person['isLocal'] == true ||
              meetingJson(person['metadata'])['is_hidden'] == true) {
            return;
          }
          final name = person['name']?.toString() ?? '';
          final joined = event.name == 'ParticipantConnectedEvent';
          final text = _features?.isArabic == true
              ? '$name ${joined ? 'انضم للاجتماع' : 'غادر الاجتماع'}'
              : '$name ${joined ? 'joined' : 'left'}';
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
              content: Text(text), duration: const Duration(seconds: 2)));
        }
      });
    }
    _elapsed.start();
    _scheduleChromeHide();
    widget.session.state.addListener(_onSessionStateChanged);
    if (widget.session is QriibMeetingHandControls) {
      (widget.session as QriibMeetingHandControls)
          .handState
          .addListener(_handChanged);
    }
    _chatEvents = _chat?.events.listen((event) {
      if (!mounted || _chatVisible || event.name != 'new-message') return;
      final payload = event.data['payload'];
      final localId = widget.session.state.value.participants
          .where((p) => p.isLocal)
          .firstOrNull
          ?.id;
      if (payload is Map && payload['userId'] != localId) {
        setState(() => _unread++);
        if (_features?.configuration.enabled == true &&
            _features?.chatPreviews == true &&
            !_locked('chat')) {
          final message = payload['content'];
          if (message is String && message.isNotEmpty) {
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
                content:
                    Text(message, maxLines: 2, overflow: TextOverflow.ellipsis),
                duration: const Duration(seconds: 3)));
          }
        }
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onSessionStateChanged();
    });
  }

  void _onSessionStateChanged() {
    final state = widget.session.state.value;
    final stopped = _lastRecordingStatus == QriibRecordingStatus.active &&
        state.recordingStatus == QriibRecordingStatus.inactive;
    // An unknown state does not confirm that recording has stopped.
    if (state.recordingStatus != QriibRecordingStatus.unknown) {
      _lastRecordingStatus = state.recordingStatus;
    }
    if (stopped &&
        !state.isDisconnected &&
        !_left &&
        _configuration.showRecordingStoppedMessage) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _left || !_configuration.showRecordingStoppedMessage) {
          return;
        }
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
          key: const Key('qriib-recording-stopped-message'),
          content: Text(_texts.recordingStopped),
          showCloseIcon: true,
        ));
      });
    }
    if (state.isDisconnected && !_left && mounted) {
      setState(() => _left = true);
      unawaited(_finishLeaving());
    }
  }

  Future<void> _finishLeaving() async {
    try {
      // Let the leaving frame detach media/feature listeners before leave()
      // disposes their notifiers. The route can still rebuild while popping.
      if (mounted) await WidgetsBinding.instance.endOfFrame;
      await widget.session.leave();
    } catch (_) {
      // Finish navigation even if native cleanup fails.
    } finally {
      if (mounted) {
        final route = ModalRoute.of(context);
        if (route != null && route.isActive) {
          final navigator = Navigator.of(context);
          // Dismiss meeting sheets before the meeting route itself.
          navigator.popUntil((candidate) => candidate == route);
          navigator.pop();
        }
      }
    }
  }

  @override
  void dispose() {
    widget.session.state.removeListener(_onSessionStateChanged);
    _chatEvents?.cancel();
    _meetingEvents?.cancel();
    _features?.removeListener(_featuresChanged);
    if (widget.session is QriibMeetingHandControls) {
      (widget.session as QriibMeetingHandControls)
          .handState
          .removeListener(_handChanged);
    }
    _hideTimer?.cancel();
    _pageController.dispose();
    if (!_left) widget.session.leave();
    super.dispose();
  }

  // --- chrome (top bar + controls) visibility -----------------------------

  void _scheduleChromeHide() {
    _hideTimer?.cancel();
    final delay = _configuration.controlsAutoHideDelay;
    if (delay == null || _dockExpanded || _chatVisible) return;
    _hideTimer = Timer(delay, () {
      if (mounted && !_dockExpanded && !_chatVisible) {
        setState(() => _chromeVisible = false);
      }
    });
  }

  void _toggleChrome() {
    setState(() => _chromeVisible = !_chromeVisible);
    if (_chromeVisible) _scheduleChromeHide();
  }

  void _revealChrome() {
    if (!_chromeVisible) setState(() => _chromeVisible = true);
    _scheduleChromeHide();
  }

  // --- view mode ----------------------------------------------------------

  void _setViewMode(QriibMeetingViewMode mode, {bool animate = true}) {
    if (mode != _viewMode) setState(() => _viewMode = mode);
    if (animate && _pageController.hasClients) {
      _pageController.animateToPage(
        mode.index,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    }
    _revealChrome();
  }

  void _pin(QriibMeetingParticipant participant) {
    setState(() => _pinnedParticipantId = participant.id);
    _setViewMode(QriibMeetingViewMode.speaker);
  }

  void _unpin() {
    if (_pinnedParticipantId == null) return;
    setState(() => _pinnedParticipantId = null);
  }

  /// Picks who fills the speaker-view stage: an active screen share first,
  /// then a pinned participant, then whoever spoke most recently.
  QriibMeetingParticipant? _stageParticipant(QriibMeetingState state) {
    final participants = state.participants;
    if (participants.isEmpty) return null;
    for (final participant in participants) {
      if (participant.isScreenSharing) return participant;
    }
    for (final participant in participants) {
      if (participant.id == _pinnedParticipantId) return participant;
    }
    final remotes = participants.where((p) => !p.isLocal).toList();
    if (remotes.isEmpty) return participants.first;
    for (final participant in remotes) {
      if (participant.isSpeaking) {
        _lastSpeakerId = participant.id;
        return participant;
      }
    }
    for (final participant in remotes) {
      if (participant.id == _lastSpeakerId) return participant;
    }
    return remotes.first;
  }

  // --- media & leave ------------------------------------------------------

  Future<void> _setCameraEnabled(bool enabled) async {
    await widget.session.setCameraEnabled(enabled);
    _configuration.onCameraChanged?.call(widget.session, enabled);
  }

  Future<void> _setMicrophoneEnabled(bool enabled) async {
    await widget.session.setMicrophoneEnabled(enabled);
    _configuration.onMicrophoneChanged?.call(widget.session, enabled);
  }

  Future<void> _setScreenShareEnabled(bool enabled) async {
    await widget.session.setScreenShareEnabled(enabled);
    _configuration.onScreenShareChanged?.call(widget.session, enabled);
  }

  Future<void> _setRecordingEnabled(bool enabled) async {
    try {
      await widget.session.setRecordingEnabled(enabled);
    } catch (_) {
      if (!mounted || !_configuration.showRecordingError) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_configuration.texts.recordingError)),
      );
    }
  }

  Future<void> _switchCamera() => widget.session.switchCamera();

  Future<void> _leave() async {
    if (_left) return;
    final bool allowed;
    if (_configuration.onLeaveRequested != null) {
      allowed = await _configuration.onLeaveRequested!(widget.session);
    } else if (_configuration.confirmLeave) {
      allowed = await _LeaveSheet.show(context, _configuration.theme, _texts,
              configuration: _configuration, session: widget.session) ??
          false;
    } else {
      allowed = true;
    }
    if (!allowed || _left || !mounted) return;
    setState(() => _left = true);
    await _finishLeaving();
  }

  Future<void> _showParticipants(QriibMeetingState state) async {
    _hideTimer?.cancel();
    if (_features?.configuration.enabled == true &&
        _features?.configuration.moderation == true &&
        _configuration.participantsBuilder == null) {
      await showQriibMeetingTools(context, widget.session, _features!,
          panel: 'Participants', theme: _configuration.theme.materialTheme);
      if (mounted) _revealChrome();
      return;
    }
    await ParticipantList.show(
        context, widget.session, _configuration.theme, _texts,
        configuration: _configuration);
    if (mounted) _revealChrome();
  }

  /// Space reserved for the top and bottom bars. Collapses when the chrome is
  /// hidden so the video fills the screen, and never reserves top space when
  /// there is no top bar.
  EdgeInsets _stageInsets(BuildContext context, {double horizontal = 8}) {
    final padding = MediaQuery.paddingOf(context);
    horizontal = _configuration.ui.stagePadding;
    if (!_chromeVisible) {
      return EdgeInsets.fromLTRB(horizontal, 8, horizontal, 8);
    }
    final topBar =
        _configuration.showTopBar ? _configuration.ui.topBarHeight : 8.0;
    final dock = _configuration.ui.dockHeight +
        (_configuration.ui.showControlLabels ? 20 : 0);
    return EdgeInsets.fromLTRB(horizontal, padding.top + topBar, horizontal,
        padding.bottom + dock + 8);
  }

  // --- build --------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (_left) {
      return PopScope(
        canPop: true,
        child: Scaffold(
          backgroundColor: widget.configuration.theme.backgroundColor,
          body: Center(
              child: CircularProgressIndicator(
            color: widget.configuration.theme.primaryColor,
          )),
        ),
      );
    }
    final configuration = _configuration, theme = configuration.theme;
    return Theme(
        data: theme.materialTheme,
        child: Builder(
            builder: (context) => PopScope(
                canPop: _left ||
                    (!_chatVisible &&
                        !_dockExpanded &&
                        !configuration.confirmLeave &&
                        configuration.onLeaveRequested == null),
                onPopInvokedWithResult: (didPop, _) {
                  if (!didPop) {
                    if (_chatVisible) {
                      _closeChat();
                    } else if (_dockExpanded) {
                      setState(() => _dockExpanded = false);
                      _revealChrome();
                    } else {
                      _leave();
                    }
                  }
                },
                child: Scaffold(
                    backgroundColor: theme.backgroundColor,
                    resizeToAvoidBottomInset: false,
                    body: ListenableBuilder(
                        listenable: Listenable.merge(
                            [widget.session.state, _chat?.credentialAvailable]),
                        builder: (context, _) {
                          final state = widget.session.state.value;
                          final controls = _controlsFor(context, state);
                          final primaryIds =
                              configuration.ui.primaryControls.toSet();
                          final secondaryIds = {
                            ...configuration.ui.secondaryControls,
                            if (!configuration.showTopBar) ...[
                              QriibMeetingControl.participants,
                              QriibMeetingControl.audioDevices
                            ]
                          };
                          Widget content =
                              Stack(fit: StackFit.expand, children: [
                            GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _toggleChrome,
                                child: _stage(context, state)),
                            if (configuration.showTopBar)
                              Align(
                                  alignment: Alignment.topCenter,
                                  child: _ChromeSlide(
                                      visible: _chromeVisible,
                                      fromTop: true,
                                      child: SafeArea(
                                          bottom: false,
                                          child: configuration.topBarBuilder
                                                  ?.call(context, state,
                                                      widget.session) ??
                                              Listener(
                                                  onPointerDown: (_) =>
                                                      _revealChrome(),
                                                  child: MeetingHeader(
                                                      state: state,
                                                      configuration:
                                                          configuration,
                                                      elapsed: configuration
                                                              .showMeetingTimer
                                                          ? _elapsed
                                                          : null,
                                                      onParticipantsPressed:
                                                          () =>
                                                              _showParticipants(
                                                                  state),
                                                      onAudioPressed: () => _audio(
                                                          context, state)))))),
                            if (_features?.carMode != true)
                              Align(
                                  alignment: Alignment.bottomCenter,
                                  child: _ChromeSlide(
                                      visible: _chromeVisible,
                                      fromTop: false,
                                      child: SafeArea(
                                          top: false,
                                          child: Listener(
                                              onPointerDown: (_) =>
                                                  _revealChrome(),
                                              child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    if (configuration
                                                        .ui.showPageIndicator)
                                                      _PageDots(
                                                          index:
                                                              _viewMode.index,
                                                          theme: theme),
                                                    configuration
                                                            .controlsBuilder
                                                            ?.call(
                                                                context,
                                                                state,
                                                                widget
                                                                    .session) ??
                                                        Toolbar(
                                                            configuration:
                                                                configuration,
                                                            primary: [
                                                              for (final id
                                                                  in primaryIds)
                                                                if (controls[
                                                                        id] !=
                                                                    null)
                                                                  controls[id]!
                                                            ],
                                                            secondary: [
                                                              for (final id
                                                                  in secondaryIds)
                                                                if (!primaryIds
                                                                        .contains(
                                                                            id) &&
                                                                    controls[
                                                                            id] !=
                                                                        null)
                                                                  controls[id]!
                                                            ],
                                                            expanded:
                                                                _dockExpanded,
                                                            onExpand: () {
                                                              setState(() =>
                                                                  _dockExpanded =
                                                                      !_dockExpanded);
                                                              _revealChrome();
                                                            }),
                                                  ]))))),
                            if (_chatVisible &&
                                _chat?.credentialAvailable.value == true)
                              Positioned.fill(
                                  child: _chatPanel(context, state)),
                          ]);
                          if (_features?.configuration.pictureInPicture ==
                                  true &&
                              _features?.configuration.enabled == true &&
                              QriibNativeSession.supportsPip) {
                            final participant = state.participants
                                    .where((p) =>
                                        p.isScreenSharing || p.isSpeaking)
                                    .firstOrNull ??
                                state.participants.firstOrNull;
                            content = QriibPipSurface(
                                compact: participant == null
                                    ? const Center(child: Icon(Icons.call))
                                    : _tileFor(context, state, participant,
                                        compact: true),
                                child: content);
                          }
                          return configuration.viewBuilder?.call(
                                  context, state, widget.session, content) ??
                              Directionality(
                                  textDirection: _features == null
                                      ? Directionality.of(context)
                                      : _features!.isArabic
                                          ? TextDirection.rtl
                                          : TextDirection.ltr,
                                  child: content);
                        })))));
  }

  Widget _stage(BuildContext context, QriibMeetingState state) {
    Widget child = PageView(
        key: const Key('qriib-view-pager'),
        controller: _pageController,
        physics: _configuration.enableViewModeSwipe
            ? null
            : const NeverScrollableScrollPhysics(),
        onPageChanged: (index) =>
            _setViewMode(QriibMeetingViewMode.values[index], animate: false),
        children: [_buildSpeakerView(state), _buildGalleryView(state)]);
    if (_features != null) {
      child = QriibFeatureStage(
          controller: _features!,
          session: widget.session,
          insets: _stageInsets(context),
          onLeave: _leave,
          child: child);
    }
    return _configuration.stageBuilder
            ?.call(context, state, widget.session, child) ??
        child;
  }

  void _closeChat() {
    setState(() => _chatVisible = false);
    _revealChrome();
  }

  Widget _chatPanel(BuildContext context, QriibMeetingState state) {
    final c = _configuration, theme = c.theme;
    final child = Material(
        color: theme.backgroundColor,
        child: SafeArea(
            child: Padding(
                padding: EdgeInsets.only(
                    bottom: MediaQuery.viewInsetsOf(context).bottom),
                child: Column(children: [
                  SizedBox(
                      height: c.ui.topBarHeight,
                      child: Row(children: [
                        IconButton(
                            tooltip: _texts.close,
                            icon: Icon(theme.closeIcon),
                            onPressed: _closeChat),
                        Expanded(
                            child: Text(_texts.chat,
                                style: theme.topBarTextStyle
                                    .copyWith(fontFamily: theme.fontFamily),
                                textAlign: TextAlign.center)),
                        const SizedBox(width: 48),
                      ])),
                  Expanded(
                      child: ChatPanel(
                          client: _chat!,
                          localUserId: state.participants
                                  .where((p) => p.isLocal)
                                  .firstOrNull
                                  ?.id ??
                              '',
                          texts: _texts,
                          theme: theme,
                          canSend: !_locked('chat') && !_locked('sendChatMsg'),
                          canShareFiles: !_locked('chatFile'),
                          canPrivateChat: !_locked('privateChat'),
                          attachmentBuilder:
                              _features?.configuration.advancedChat == true
                                  ? (context, attachment) =>
                                      QriibChatAttachmentView(
                                          attachment: attachment,
                                          gallery: _chat!.state.value.messages
                                              .expand((m) => m.attachments)
                                              .toList(),
                                          label: (value) =>
                                              featureText(_features!, value))
                                  : null,
                          onSelectAttachment: c.chatAttachmentPicker ??
                              (_features?.configuration.advancedChat == true
                                  ? pickQriibChatAttachment
                                  : null))),
                ]))));
    return c.chatBuilder?.call(context, state, widget.session, child) ?? child;
  }

  void _audio(BuildContext context, QriibMeetingState state) =>
      _showAudioRoutePicker(
          context, state, widget.session, _configuration.theme, _texts,
          configuration: _configuration);

  Future<void> _act(
      QriibMeetingControl id, Future<void> Function() action) async {
    if (_busyControls.contains(id) || _left) return;
    setState(() => _busyControls.add(id));
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_texts.controlError)));
      }
    } finally {
      if (mounted) setState(() => _busyControls.remove(id));
    }
  }

  Map<QriibMeetingControl, QriibMeetingControlData> _controlsFor(
      BuildContext context, QriibMeetingState s) {
    final c = _configuration, t = c.theme, labels = _texts;
    final hand = widget.session is QriibMeetingHandControls
        ? widget.session as QriibMeetingHandControls
        : null;
    QriibMeetingControlData action(QriibMeetingControl id, String label,
            IconData icon, Future<void> Function()? onTap,
            {bool active = false, bool destructive = false, String? badge}) =>
        QriibMeetingControlData(
            id: id,
            label: label,
            icon: icon,
            onPressed: onTap == null ? null : () => _act(id, onTap),
            active: active,
            destructive: destructive,
            busy: _busyControls.contains(id) &&
                const [
                  QriibMeetingControl.camera,
                  QriibMeetingControl.microphone,
                  QriibMeetingControl.screenShare,
                  QriibMeetingControl.recording,
                  QriibMeetingControl.switchCamera,
                  QriibMeetingControl.raiseHand
                ].contains(id),
            badge: badge);
    return {
      if (_features?.configuration.enabled == true)
        QriibMeetingControl.tools: action(
            QriibMeetingControl.tools,
            featureText(_features!, 'Meeting tools'),
            Icons.apps,
            () => showQriibMeetingTools(context, widget.session, _features!)),
      if (c.showCameraControl && c.videoAvailable)
        QriibMeetingControl.camera: action(
            QriibMeetingControl.camera,
            s.cameraEnabled ? labels.stopVideo : labels.startVideo,
            s.cameraEnabled ? t.cameraOnIcon : t.cameraOffIcon,
            _locked('webcam')
                ? null
                : () => _setCameraEnabled(!s.cameraEnabled),
            active: s.cameraEnabled),
      if (c.showMicrophoneControl)
        QriibMeetingControl.microphone: action(
            QriibMeetingControl.microphone,
            s.microphoneEnabled ? labels.mute : labels.unmute,
            s.microphoneEnabled ? t.microphoneOnIcon : t.microphoneOffIcon,
            _locked('mic')
                ? null
                : () => _setMicrophoneEnabled(!s.microphoneEnabled),
            active: s.microphoneEnabled),
      if (c.showChatControl && _chat?.credentialAvailable.value == true)
        QriibMeetingControl.chat: action(
            QriibMeetingControl.chat,
            labels.chat,
            t.chatIcon,
            _locked('chat')
                ? null
                : () async {
                    setState(() {
                      _chatVisible = true;
                      _unread = 0;
                    });
                  },
            badge: _unread > 0 ? '$_unread' : null),
      if (c.showRaiseHandControl)
        QriibMeetingControl.raiseHand: action(
            QriibMeetingControl.raiseHand,
            hand?.handState.value.raised == true
                ? labels.lowerHand
                : labels.raiseHand,
            t.raiseHandIcon,
            hand?.handState.value.available == true && !_locked('raiseHand')
                ? () => hand!.setHandRaised(!hand.handState.value.raised)
                : null,
            active: hand?.handState.value.raised == true),
      if (c.showLeaveControl)
        QriibMeetingControl.leave: action(
            QriibMeetingControl.leave, labels.leave, t.leaveIcon, _leave,
            destructive: true),
      if (c.showScreenShareControl && s.canShareScreen)
        QriibMeetingControl.screenShare: action(
            QriibMeetingControl.screenShare,
            s.screenShareEnabled ? labels.stopShare : labels.share,
            s.screenShareEnabled ? t.screenShareOnIcon : t.screenShareOffIcon,
            _locked('screenShare')
                ? null
                : () => _setScreenShareEnabled(!s.screenShareEnabled),
            active: s.screenShareEnabled),
      if (c.showRecordingControl)
        QriibMeetingControl.recording: action(
            QriibMeetingControl.recording,
            !s.canControlRecording
                ? labels.recordingUnavailable
                : s.recordingAwaitingConfirmation
                    ? labels.recordingAwaitingConfirmation
                    : s.recordingOutcomeUnconfirmed
                        ? labels.recordingOutcomeUnconfirmed
                        : s.isRecording ||
                                s.recordingStatus == QriibRecordingStatus.active
                            ? labels.stopRecording
                            : labels.record,
            s.isRecording || s.recordingStatus == QriibRecordingStatus.active
                ? t.recordingOnIcon
                : t.recordingOffIcon,
            !s.canControlRecording ||
                    _locked('recording') ||
                    s.recordingActionInProgress ||
                    s.recordingAwaitingConfirmation ||
                    s.recordingOutcomeUnconfirmed
                ? null
                : () => _setRecordingEnabled(!(s.isRecording ||
                    s.recordingStatus == QriibRecordingStatus.active)),
            active: s.isRecording ||
                s.recordingStatus == QriibRecordingStatus.active),
      if (c.showSwitchCameraControl &&
          s.canSwitchCameraPosition &&
          s.cameraEnabled)
        QriibMeetingControl.switchCamera: action(
            QriibMeetingControl.switchCamera,
            labels.switchCamera,
            t.switchCameraIcon,
            _switchCamera),
      if (c.showAudioDeviceControl &&
          (s.canSelectSpecificDevice || s.canToggleSpeakerphone))
        QriibMeetingControl.audioDevices: action(
            QriibMeetingControl.audioDevices,
            labels.audio,
            t.audioIcon,
            () async => _audio(context, s)),
      if (c.showParticipantsList)
        QriibMeetingControl.participants: action(
            QriibMeetingControl.participants,
            labels.participants,
            t.participantsIcon,
            () => _showParticipants(s)),
      if (c.showViewModeToggle)
        QriibMeetingControl.viewMode: action(
            QriibMeetingControl.viewMode,
            _viewMode == QriibMeetingViewMode.speaker
                ? labels.galleryView
                : labels.speakerView,
            _viewMode == QriibMeetingViewMode.speaker
                ? t.galleryViewIcon
                : t.speakerViewIcon,
            () async => _setViewMode(_viewMode == QriibMeetingViewMode.speaker
                ? QriibMeetingViewMode.gallery
                : QriibMeetingViewMode.speaker)),
    };
  }

  Widget _tileFor(
    BuildContext context,
    QriibMeetingState state,
    QriibMeetingParticipant participant, {
    bool compact = false,
    bool showName = true,
    Key? key,
  }) {
    final video = !participant.isLocal && _locked('viewOtherWebcams')
        ? const SizedBox.shrink()
        : widget.session.videoViewFor(participant);
    return _configuration.participantBuilder?.call(
          context,
          participant,
          video,
          widget.session,
        ) ??
        VideoTile(
          key: key,
          participant: participant,
          video: video,
          showName: showName && _configuration.showParticipantNames,
          videoAvailable: _configuration.videoAvailable &&
              (participant.isLocal || !_locked('viewOtherWebcams')),
          compact: compact,
          ui: _configuration.ui,
          theme: _configuration.theme,
          texts: _configuration.texts,
          onTap: _toggleChrome,
          onLongPress: participant.id == _pinnedParticipantId
              ? _unpin
              : () => _pin(participant),
        );
  }

  Widget _buildSpeakerView(QriibMeetingState state) {
    final stage = _stageParticipant(state);
    if (stage == null) {
      return const ColoredBox(color: Color(0xFF000000));
    }
    final local = state.participants.where((p) => p.isLocal).firstOrNull;
    final showSelfView =
        local != null && local.id != stage.id && state.participants.length > 1;
    return Stack(
      key: const Key('qriib-speaker-view'),
      fit: StackFit.expand,
      children: [
        AnimatedPadding(
          duration: _chromeAnimation,
          curve: Curves.easeOutCubic,
          padding: _stageInsets(context),
          child: _tileFor(
            context,
            state,
            stage,
            key: Key(stage.isScreenSharing
                ? 'qriib-screen-share-spotlight'
                : 'qriib-stage-${stage.id}'),
          ),
        ),
        if (showSelfView)
          _DraggableSelfView(
            size: _configuration.ui.selfViewSize,
            key: const Key('qriib-self-view'),
            inset: _stageInsets(context, horizontal: 12) +
                const EdgeInsets.fromLTRB(0, 8, 0, 8),
            child: _tileFor(
              context,
              state,
              local,
              compact: true,
              showName: false,
              key: const Key('qriib-local-participant'),
            ),
          ),
      ],
    );
  }

  Widget _buildGalleryView(QriibMeetingState state) => Grid(
        participants: state.participants,
        animationDuration: _chromeAnimation,
        padding: _stageInsets(context, horizontal: 12),
        ui: _configuration.ui,
        semanticLabel: _texts.galleryView,
        tileBuilder: (context, participant, compact) =>
            _tileFor(context, state, participant, compact: compact),
      );
}

class _ChromeSlide extends StatelessWidget {
  const _ChromeSlide({
    required this.visible,
    required this.fromTop,
    required this.child,
  });

  final bool visible;
  final bool fromTop;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        ignoring: !visible,
        child: AnimatedSlide(
          offset: visible ? Offset.zero : Offset(0, fromTop ? -1 : 1),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: const Duration(milliseconds: 180),
            child: child,
          ),
        ),
      );
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.index, required this.theme});

  final int index;
  final QriibMeetingTheme theme;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < QriibMeetingViewMode.values.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == index ? 16 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == index
                      ? theme.primaryColor
                      : theme.foregroundColor.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        ),
      );
}

/// A small self-view that can be dragged and snaps to the nearest corner.
class _DraggableSelfView extends StatefulWidget {
  const _DraggableSelfView({
    super.key,
    required this.child,
    required this.inset,
    required this.size,
  });

  final Widget child;

  /// Area the thumbnail may not enter (the chrome bars).
  final EdgeInsets inset;
  final Size size;

  @override
  State<_DraggableSelfView> createState() => _DraggableSelfViewState();
}

class _DraggableSelfViewState extends State<_DraggableSelfView> {
  Size get _size => widget.size;

  Offset? _offset;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final inset = widget.inset;
          final bounds = Rect.fromLTRB(
            inset.left,
            inset.top,
            constraints.maxWidth - _size.width - inset.right,
            constraints.maxHeight - _size.height - inset.bottom,
          );
          final offset = _clamp(_offset ?? bounds.bottomRight, bounds);
          return Stack(
            children: [
              Positioned(
                left: offset.dx,
                top: offset.dy,
                width: _size.width,
                height: _size.height,
                child: GestureDetector(
                  onPanUpdate: (details) => setState(
                    () => _offset = _clamp(offset + details.delta, bounds),
                  ),
                  onPanEnd: (_) => setState(
                    () => _offset = _nearestCorner(offset, bounds),
                  ),
                  child: widget.child,
                ),
              ),
            ],
          );
        },
      );

  static Offset _clamp(Offset offset, Rect bounds) => Offset(
        offset.dx.clamp(
            bounds.left, bounds.right.clamp(bounds.left, double.infinity)),
        offset.dy.clamp(
            bounds.top, bounds.bottom.clamp(bounds.top, double.infinity)),
      );

  static Offset _nearestCorner(Offset offset, Rect bounds) => Offset(
        (offset.dx - bounds.left) < (bounds.right - offset.dx)
            ? bounds.left
            : bounds.right,
        (offset.dy - bounds.top) < (bounds.bottom - offset.dy)
            ? bounds.top
            : bounds.bottom,
      );
}

Future<void> _showAudioRoutePicker(
    BuildContext context,
    QriibMeetingState state,
    QriibMeetingSession session,
    QriibMeetingTheme theme,
    QriibMeetingTexts texts,
    {QriibMeetingConfiguration? configuration}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: theme.surfaceColor,
    builder: (context) {
      final child = SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            if (state.canToggleSpeakerphone) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(texts.audioOutput,
                    style: TextStyle(color: theme.secondaryForegroundColor)),
              ),
              SwitchListTile(
                key: const Key('qriib-audio-route-speaker'),
                title: Text(texts.speaker,
                    style: TextStyle(color: theme.foregroundColor)),
                value: state.speakerOn,
                onChanged: (enabled) {
                  Navigator.of(context).pop();
                  session.setSpeakerphoneOn(enabled);
                },
              ),
            ],
            if (state.canSelectSpecificDevice) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(texts.microphone,
                    style: TextStyle(color: theme.secondaryForegroundColor)),
              ),
              for (final device in state.audioInputs)
                ListTile(
                  key: Key('qriib-audio-input-${device.id}'),
                  leading: Icon(
                    device.id == state.selectedAudioInputId
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: theme.foregroundColor,
                  ),
                  title: Text(device.label,
                      style: TextStyle(color: theme.foregroundColor)),
                  onTap: () {
                    Navigator.of(context).pop();
                    session.selectAudioInput(device);
                  },
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(texts.speaker,
                    style: TextStyle(color: theme.secondaryForegroundColor)),
              ),
              for (final device in state.audioOutputs)
                ListTile(
                  key: Key('qriib-audio-output-${device.id}'),
                  leading: Icon(
                    device.id == state.selectedAudioOutputId
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: theme.foregroundColor,
                  ),
                  title: Text(device.label,
                      style: TextStyle(color: theme.foregroundColor)),
                  onTap: () {
                    Navigator.of(context).pop();
                    session.selectAudioOutput(device);
                  },
                ),
            ],
          ],
        ),
      );
      return Theme(
          data: theme.materialTheme,
          child: Builder(
              builder: (context) =>
                  configuration?.audioDevicesBuilder
                      ?.call(context, state, session, child) ??
                  child));
    },
  );
}

/// Confirms leaving the meeting. Resolves to true when the user confirms.
class _LeaveSheet extends StatelessWidget {
  const _LeaveSheet({required this.theme, required this.texts});

  final QriibMeetingTheme theme;

  final QriibMeetingTexts texts;

  static Future<bool?> show(BuildContext context, QriibMeetingTheme theme,
          QriibMeetingTexts texts,
          {QriibMeetingConfiguration? configuration,
          QriibMeetingSession? session}) =>
      showModalBottomSheet<bool>(
        context: context,
        backgroundColor: theme.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(configuration?.ui.sheetRadius ?? 28)),
        ),
        builder: (context) {
          final child = _LeaveSheet(theme: theme, texts: texts);
          return Theme(
              data: theme.materialTheme,
              child: Builder(
                  builder: (context) => session == null
                      ? child
                      : configuration?.leaveConfirmationBuilder?.call(
                              context, session.state.value, session, child) ??
                          child));
        },
      );

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            key: const Key('qriib-leave-sheet'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(texts.leaveMeetingTitle, style: theme.topBarTextStyle),
              const SizedBox(height: 6),
              Text(
                texts.leaveMeetingMessage,
                style: TextStyle(color: theme.secondaryForegroundColor),
              ),
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('qriib-confirm-leave'),
                style: FilledButton.styleFrom(
                  backgroundColor: theme.dangerColor,
                  foregroundColor: theme.foregroundColor,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(texts.confirmLeave),
              ),
              const SizedBox(height: 8),
              TextButton(
                key: const Key('qriib-cancel-leave'),
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(texts.cancel,
                    style: TextStyle(color: theme.foregroundColor)),
              ),
            ],
          ),
        ),
      );
}
