import 'dart:async';

import 'package:flutter/material.dart';

import '../whiteboard/qriib_whiteboard.dart';
import 'qriib_meet_exception.dart';
import 'qriib_meeting_models.dart';
import 'qriib_meeting_session.dart';
import 'qriib_meeting_ui.dart';
import 'qriib_meeting_components.dart';
import 'qriib_meeting_localization.dart';

/// The embedded Qriib meeting experience.
class QriibMeetingView extends StatefulWidget {
  const QriibMeetingView({
    required this.session,
    this.roomId,
    this.ui,
    this.audioOnly = false,
    this.initialWhiteboardOpen,
    this.onClosed,
    this.onToolRenewalStatusChanged,
    super.key,
  });

  final QriibMeetingSession session;
  final String? roomId;

  /// Optional visual configuration for the embedded meeting experience.
  final QriibMeetingUiConfig? ui;
  final bool audioOnly;

  /// Whether the collaborative whiteboard is open when the meeting begins.
  /// Defaults to `ui?.initialWhiteboardOpen ?? false`.
  final bool? initialWhiteboardOpen;
  final VoidCallback? onClosed;

  /// Called for renewal status transitions, without credential or error data.
  final ValueChanged<QriibToolRenewalStatus>? onToolRenewalStatusChanged;

  @override
  State<QriibMeetingView> createState() => _QriibMeetingViewState();
}

class _QriibMeetingViewState extends State<QriibMeetingView> {
  static const _qriibPurple = Color(0xff8b5cf6);
  static const _defaultBackground = Color(0xff0b0d12);
  static const _defaultSurface = Color(0xff1a1d25);

  late final QriibMeetingActions _actions = _QriibMeetingViewActions(this);
  var _closed = false;
  var _canPop = false;
  late var _isWhiteboardOpen =
      widget.initialWhiteboardOpen ?? widget.ui?.initialWhiteboardOpen ?? false;
  QriibMeetException? _uiError;
  var _recordingActionBusy = false;
  bool? _requestedRecordingTarget;
  bool? _acceptedRecordingTarget;
  bool? _unconfirmedRecordingTarget;

  StreamSubscription<QriibMeetingState>? _renewalSubscription;
  late QriibToolRenewalStatus _lastRenewalStatus;

  @override
  void initState() {
    super.initState();
    _listenToRenewal();
  }

  void _listenToRenewal() {
    _lastRenewalStatus = widget.session.state.toolRenewalStatus;
    _renewalSubscription = widget.session.states.listen((state) {
      if (state.toolRenewalStatus == _lastRenewalStatus) return;
      _lastRenewalStatus = state.toolRenewalStatus;
      widget.onToolRenewalStatusChanged?.call(_lastRenewalStatus);
    });
  }

  @override
  void dispose() {
    _renewalSubscription?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant QriibMeetingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      _renewalSubscription?.cancel();
      _listenToRenewal();
      _requestedRecordingTarget = null;
      _acceptedRecordingTarget = null;
      _unconfirmedRecordingTarget = null;
    }
  }

  void _reconcileRecordingNotice(QriibMeetingState state) {
    if (state.connection == QriibMeetingConnection.disconnected) {
      _requestedRecordingTarget = null;
      _acceptedRecordingTarget = null;
      _unconfirmedRecordingTarget = null;
    } else if (state.isRecordingPending) {
      _unconfirmedRecordingTarget = null;
      if (state.isRecordingRequestAccepted) {
        _acceptedRecordingTarget ??=
            _requestedRecordingTarget ?? !state.isRecording;
      }
    } else if (_acceptedRecordingTarget case final target?) {
      _unconfirmedRecordingTarget = state.isRecording == target ? null : target;
      _acceptedRecordingTarget = null;
    } else if (_unconfirmedRecordingTarget == state.isRecording) {
      _unconfirmedRecordingTarget = null;
    }
  }

  String? _recordingNotice(QriibMeetingState state) {
    if (state.isRecordingPending) {
      return state.isRecordingRequestAccepted
          ? _strings.text(
              'Recording request accepted; waiting for server confirmation.')
          : _strings.text('Sending recording request…');
    }
    if (_unconfirmedRecordingTarget != null) {
      return _strings.text(
          'Recording outcome unconfirmed. Check status before retrying; a retry may duplicate the accepted request.');
    }
    return state.isRecording
        ? _strings.text('Recording is on (server status).')
        : null;
  }

  Future<void> _setRecording(bool enabled) async {
    final session = widget.session;
    if (!mounted ||
        _recordingActionBusy ||
        _closed ||
        !session.state.canControlRecording ||
        session.state.isRecordingPending ||
        session is! QriibMeetingRecordingSession) {
      return;
    }
    final recordingSession = session as QriibMeetingRecordingSession;
    setState(() => _recordingActionBusy = true);
    try {
      if (enabled) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => Directionality(
              textDirection: _strings.textDirection,
              child: AlertDialog(
                title: Text(_strings.text('Start recording?')),
                content: Text(
                  _strings.text(
                      'Make sure participants have provided any required consent before recording this meeting.'),
                ),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(_strings.text('Cancel'))),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(_strings.text('Start recording'))),
                ],
              )),
        );
        if (confirmed != true || !mounted || _closed) return;
        _requestedRecordingTarget = true;
        await recordingSession.startRecording();
      } else {
        _requestedRecordingTarget = false;
        await recordingSession.stopRecording();
      }
    } on QriibMeetException catch (error) {
      _setUiError(error);
    } catch (_) {
      _setUiError(QriibSessionException(
          'Unable to change recording. Please try again.'));
    } finally {
      if (mounted) {
        setState(() {
          _recordingActionBusy = false;
          if (identical(widget.session, session)) {
            _reconcileRecordingNotice(session.state);
          }
        });
      }
    }
  }

  QriibMeetingUiConfig get _ui => widget.ui ?? const QriibMeetingUiConfig();

  QriibMeetingStrings get _strings => QriibMeetingStrings(
      languageCode:
          _ui.languageCode ?? QriibMeetingStrings.of(context).languageCode);

  QriibMeetingStyle? get _style => _ui.style;
  Color get _backgroundColor =>
      _style?.backgroundColor ?? _ui.backgroundColor ?? _defaultBackground;
  Color get _surfaceColor =>
      _style?.surfaceColor ?? _ui.surfaceColor ?? _defaultSurface;
  Color get _accentColor =>
      _style?.accentColor ?? _ui.accentColor ?? _qriibPurple;
  Color get _dangerColor =>
      _style?.dangerColor ?? _ui.dangerColor ?? const Color(0xffef4444);
  TextStyle? get _textStyle => _style?.textStyle ?? _ui.textStyle;

  Future<void> _leave({bool endForAll = false}) async {
    if (_closed) return;
    _closed = true;
    try {
      if (endForAll && widget.roomId != null) {
        await widget.session.endForAll(roomId: widget.roomId!);
      } else {
        await widget.session.leave();
      }
      if (!mounted) return;
      setState(() => _canPop = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onClosed?.call();
      });
    } on QriibMeetException catch (error) {
      _closed = false;
      _canPop = false;
      _setUiError(error);
    } catch (_) {
      _closed = false;
      _canPop = false;
      _setUiError(QriibSessionException('Unable to leave the meeting.'));
    }
  }

  Future<void> _setCameraEnabled(bool enabled) => _runMeetingAction(
        () => widget.session.setCameraEnabled(enabled),
      );

  Future<void> _setMicrophoneEnabled(bool enabled) => _runMeetingAction(
        () => widget.session.setMicrophoneEnabled(enabled),
      );

  Future<void> _runMeetingAction(Future<void> Function() action) async {
    try {
      await action();
    } on QriibMeetException catch (error) {
      _setUiError(error);
    } catch (_) {
      _setUiError(QriibSessionException('Unable to update the meeting.'));
    }
  }

  void _setUiError(QriibMeetException error) {
    if (!mounted) return;
    setState(() => _uiError = error);
  }

  Future<void> _confirmLeave() async {
    if (_closed) return;
    final exit = QriibMeetingExitContext(
      canEndForAll: widget.roomId != null,
      actions: _actions,
    );
    final builder = _ui.leaveDialogBuilder;
    final action = builder == null
        ? await _showDefaultLeaveDialog()
        : await _guardExitBuilder(builder, exit);
    if (action == null) return;
    await _leave(endForAll: action == QriibMeetingExitIntent.endForAll);
  }

  Future<QriibMeetingExitIntent?> _guardExitBuilder(
    QriibMeetingLeaveDialogBuilder builder,
    QriibMeetingExitContext exit,
  ) async {
    try {
      return await builder(context, exit);
    } catch (_) {
      _setUiError(QriibSessionException(
          'Unable to render the meeting exit confirmation.'));
      return null;
    }
  }

  Future<QriibMeetingExitIntent?> _showDefaultLeaveDialog() =>
      showDialog<QriibMeetingExitIntent>(
        context: context,
        builder: (context) => Directionality(
            textDirection: _strings.textDirection,
            child: AlertDialog(
              backgroundColor:
                  _style?.leaveDialog?.backgroundColor ?? _surfaceColor,
              shape: _style?.leaveDialog?.borderRadius == null
                  ? RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28))
                  : RoundedRectangleBorder(
                      borderRadius: _style!.leaveDialog!.borderRadius!,
                      side: _style!.leaveDialog!.border ?? BorderSide.none,
                    ),
              title: Text(
                _strings.text('Leave meeting?'),
                style: TextStyle(color: Colors.white),
              ),
              content: Text(
                _strings.text('Your camera and microphone will disconnect.'),
                style: TextStyle(color: Color(0xffc7cad4)),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  child: Text(_strings.text('Cancel')),
                ),
                if (widget.roomId != null)
                  TextButton(
                    onPressed: () => Navigator.pop(
                      context,
                      QriibMeetingExitIntent.endForAll,
                    ),
                    style: TextButton.styleFrom(foregroundColor: _dangerColor),
                    child: Text(_strings.text('End for everyone')),
                  ),
                FilledButton(
                  onPressed: () =>
                      Navigator.pop(context, QriibMeetingExitIntent.leave),
                  style: FilledButton.styleFrom(backgroundColor: _accentColor),
                  child: Text(_strings.text('Leave meeting')),
                ),
              ],
            )),
      );

  void _showParticipants() {
    final state = widget.session.state;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final details = QriibMeetingParticipantsContext(
          participants: state.participants,
          actions: _actions,
        );
        final custom = _ui.participantsSheetBuilder;
        if (custom != null) {
          try {
            return custom(context, details);
          } catch (_) {
            return _buildInlineError(
                _strings.text('Unable to render participants.'));
          }
        }
        final panel = _style?.participantsPanel;
        return QriibMeetingLocalization(
            strings: _strings,
            child: Directionality(
                textDirection: _strings.textDirection,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: panel?.backgroundColor ?? _surfaceColor,
                    border: panel?.border == null
                        ? null
                        : Border.fromBorderSide(panel!.border!),
                    borderRadius: panel?.borderRadius ??
                        const BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: QriibParticipantList(
                        participants: state.participants,
                        foregroundColor:
                            panel?.foregroundColor ?? Colors.white),
                  ),
                )));
      },
    );
  }

  PreferredSizeWidget _buildAppBar(QriibMeetingState state) {
    final appStyle = _style?.appBar;
    final title = appStyle?.titleBuilder?.call(state) ??
        appStyle?.title ??
        _strings.participantCount(state.participants.length);
    final defaultAppBar = AppBar(
      elevation: 0,
      backgroundColor: appStyle?.backgroundColor ?? Colors.transparent,
      foregroundColor: appStyle?.foregroundColor ?? Colors.white,
      automaticallyImplyLeading: false,
      leading: appStyle?.showBackButton == false
          ? null
          : IconButton.filledTonal(
              tooltip: appStyle?.backTooltip ?? _strings.text('Back'),
              color: appStyle?.backIconColor,
              onPressed: _confirmLeave,
              icon: Icon(appStyle?.backIcon ?? Icons.arrow_back_rounded),
            ),
      title: Text(
        title,
        style: appStyle?.titleTextStyle ??
            const TextStyle(fontWeight: FontWeight.w700),
      ),
      actions: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: _buildConnectionBadge(state.connection),
        ),
      ],
    );
    final custom = _ui.appBarBuilder;
    if (custom == null) return defaultAppBar;
    try {
      return custom(
        context,
        QriibMeetingChromeContext(
          state: state,
          actions: _actions,
          defaultAppBar: defaultAppBar,
        ),
      );
    } catch (_) {
      return AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(_strings.text('Unable to render meeting header')),
      );
    }
  }

  Widget _buildBody(QriibMeetingState state) {
    if (_uiError case final error?) return _buildError(error);
    if (_ui.loadingBuilder != null &&
        state.connection == QriibMeetingConnection.connecting &&
        state.participants.isEmpty) {
      try {
        return _ui.loadingBuilder!(
          context,
          QriibMeetingChromeContext(
            state: state,
            actions: _actions,
            defaultAppBar: _buildAppBar(state),
          ),
        );
      } catch (_) {
        return _buildInlineError(
            _strings.text('Unable to render meeting loading state.'));
      }
    }
    return QriibVideoGrid(
        participants: state.participants,
        itemBuilder: (context, participant, index) =>
            _buildParticipantTile(participant, isLocal: index == 0));
  }

  Widget _buildParticipantTile(
    QriibMeetingParticipant participant, {
    required bool isLocal,
  }) {
    final video = _buildVideo(participant);
    final placeholder = _buildDefaultPlaceholder(participant);
    final tile = QriibParticipantTileContext(
      participant: participant,
      isLocal: isLocal,
      hasVideo: video != null,
      video: video ?? const SizedBox.shrink(),
      placeholder: placeholder,
    );
    final custom = _ui.participantTileBuilder;
    if (custom != null) {
      try {
        return custom(context, tile);
      } catch (_) {
        return _buildInlineError(
            _strings.text('Unable to render participant tile.'));
      }
    }
    return QriibParticipantTile(
      participant: participant,
      video: video,
      placeholder: _buildEmptyVideo(tile),
      surfaceColor: _style?.participantTile?.backgroundColor ?? _surfaceColor,
      textStyle: _style?.participantTile?.nameTextStyle ?? _textStyle,
      style: _style?.participantTile,
    );
  }

  Widget? _buildVideo(QriibMeetingParticipant participant) {
    if (participant.videoTrack case final video?) {
      return QriibParticipantVideo(track: video);
    }
    return null;
  }

  Widget _buildDefaultPlaceholder(QriibMeetingParticipant participant) =>
      Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 42,
              backgroundColor: _qriibPurple.withValues(alpha: 0.28),
              foregroundColor: Colors.white,
              child: Text(
                _participantInitial(participant),
                style:
                    const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 14),
            Icon(
              _style?.participantTile?.noVideoIcon ??
                  Icons.videocam_off_rounded,
              color: _style?.participantTile?.noVideoIconColor ??
                  const Color(0xffc7cad4),
            ),
            const SizedBox(height: 6),
            Text(
              _strings.text('Camera off'),
              style: TextStyle(
                  color: Color(0xffc7cad4), fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );

  Widget _buildEmptyVideo(QriibParticipantTileContext tile) {
    final custom = _ui.emptyVideoBuilder;
    if (custom == null) return tile.placeholder;
    try {
      return custom(context, tile);
    } catch (_) {
      return _buildInlineError(
          _strings.text('Unable to render no-video state.'));
    }
  }

  Widget _buildControls(QriibMeetingState state) {
    final defaultControls = _buildDefaultControls(state);
    final custom = _ui.controlsBuilder;
    if (custom == null) {
      final notice = _ui.showRecordingControl ? _recordingNotice(state) : null;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (state.isRecording || notice != null)
            Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: QriibRecordingBadge(
                    isRecording: state.isRecording, notice: notice)),
          defaultControls,
        ],
      );
    }
    try {
      return custom(
        context,
        QriibMeetingControlsContext(
          state: state,
          actions: _actions,
          defaultControls: defaultControls,
        ),
      );
    } catch (_) {
      return _buildInlineError(
          _strings.text('Unable to render meeting controls.'));
    }
  }

  Widget _buildDefaultControls(QriibMeetingState state) => QriibMeetingControls(
        state: state,
        actions: _actions,
        ui: _ui,
        audioOnly: widget.audioOnly,
        isWhiteboardOpen: _isWhiteboardOpen,
        recordingBusy: _recordingActionBusy,
        recordingAvailable: widget.session is QriibMeetingRecordingSession,
      );

  Widget _buildError(QriibMeetException error) {
    final details = QriibMeetingErrorContext(
      error: error,
      retry: () async {
        if (!mounted) return;
        setState(() => _uiError = null);
      },
    );
    final custom = _ui.errorBuilder;
    if (custom != null) {
      try {
        return custom(context, details);
      } catch (_) {
        return _buildInlineError(
            _strings.text('Unable to render meeting error.'));
      }
    }
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: _style?.feedback?.backgroundColor ?? _surfaceColor,
          borderRadius:
              _style?.feedback?.borderRadius ?? BorderRadius.circular(28),
          border: _style?.feedback?.border == null
              ? Border.all(color: const Color(0xff343842))
              : Border.fromBorderSide(_style!.feedback!.border!),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              color:
                  _style?.feedback?.foregroundColor ?? const Color(0xfffda4af),
              size: 32,
            ),
            const SizedBox(height: 12),
            Text(
              _strings.text(error.message),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _style?.feedback?.foregroundColor ?? Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: details.retry,
              style: FilledButton.styleFrom(backgroundColor: _accentColor),
              child: Text(_strings.text('Dismiss')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInlineError(String message) => Center(
        child: Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _surfaceColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xff343842)),
          ),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );

  Widget _buildConnectionBadge(QriibMeetingConnection connection) {
    final (label, color) = switch (connection) {
      QriibMeetingConnection.connected => (
          _strings.text('Connected'),
          const Color(0xff34d399)
        ),
      QriibMeetingConnection.connecting => (
          _strings.text('Connecting'),
          const Color(0xfffbbf24)
        ),
      QriibMeetingConnection.disconnected => (
          _strings.text('Offline'),
          const Color(0xfff87171)
        ),
    };
    return Semantics(
      label: '${_strings.text('Meeting connection')}: $label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 7,
              width: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  String _participantName(QriibMeetingParticipant participant) =>
      participant.name.trim().isEmpty
          ? _strings.text('Guest')
          : participant.name.trim();

  String _participantInitial(QriibMeetingParticipant participant) =>
      _participantName(participant)[0].toUpperCase();

  @override
  Widget build(BuildContext context) => QriibMeetingLocalization(
      strings: _strings,
      child: Directionality(
          textDirection: _strings.textDirection,
          child: PopScope(
            canPop: _canPop,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop || _closed) return;
              if (_isWhiteboardOpen) {
                setState(() => _isWhiteboardOpen = false);
                return;
              }
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && !_closed) _confirmLeave();
              });
            },
            child: StreamBuilder<QriibMeetingState>(
              stream: widget.session.states,
              initialData: widget.session.state,
              builder: (context, snapshot) {
                final state = snapshot.data!;
                _reconcileRecordingNotice(state);
                if (_isWhiteboardOpen) {
                  return Scaffold(
                    backgroundColor: _backgroundColor,
                    body: QriibWhiteboardView(
                      lang: _strings.isArabic ? 'ar' : 'en',
                      roomId: widget.roomId ??
                          widget.session.roomId ??
                          'default-room',
                      identity: widget.session.localParticipantId ??
                          (state.participants.isNotEmpty
                              ? state.participants.first.id
                              : 'participant'),
                      name: widget.session.localParticipantName ??
                          (state.participants.isNotEmpty
                              ? state.participants.first.name
                              : _strings.text('Participant')),
                      onClose: () => setState(() => _isWhiteboardOpen = false),
                    ),
                  );
                }
                return Scaffold(
                  backgroundColor: _backgroundColor,
                  appBar: _buildAppBar(state),
                  body: _buildBody(state),
                  bottomNavigationBar: SafeArea(
                    minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: _ui.controlsBuilder == null
                        ? QriibMeetingToolbar(
                            surfaceColor: _surfaceColor,
                            padding: _style?.controls?.padding ??
                                const EdgeInsets.all(8),
                            child: _buildControls(state),
                          )
                        : _buildControls(state),
                  ),
                );
              },
            ),
          )));

  void _setWhiteboardOpen(bool open) {
    if (_isWhiteboardOpen != open) {
      setState(() => _isWhiteboardOpen = open);
    }
  }

  void _toggleWhiteboard() {
    setState(() => _isWhiteboardOpen = !_isWhiteboardOpen);
  }
}

class _QriibMeetingViewActions
    implements QriibMeetingActions, QriibMeetingRecordingActions {
  const _QriibMeetingViewActions(this._view);

  final _QriibMeetingViewState _view;

  @override
  Future<void> requestStartRecording() => _view._setRecording(true);

  @override
  Future<void> requestStopRecording() => _view._setRecording(false);

  @override
  Future<void> requestEndForAll() => _view._leave(endForAll: true);

  @override
  Future<void> requestLeave() => _view._confirmLeave();

  @override
  Future<void> setCameraEnabled(bool enabled) =>
      _view._setCameraEnabled(enabled);

  @override
  Future<void> setMicrophoneEnabled(bool enabled) =>
      _view._setMicrophoneEnabled(enabled);

  @override
  void showParticipants() => _view._showParticipants();

  @override
  void setWhiteboardOpen(bool open) => _view._setWhiteboardOpen(open);

  @override
  void toggleWhiteboard() => _view._toggleWhiteboard();
}
