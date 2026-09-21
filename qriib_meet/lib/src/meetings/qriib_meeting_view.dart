import 'package:flutter/material.dart';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';

import '../qriibkit/qriibkit_client.dart' as engine;
import '../whiteboard/qriib_whiteboard.dart';
import 'qriib_meet_exception.dart';
import 'qriib_meeting_models.dart';
import 'qriib_meeting_session.dart';
import 'qriib_meeting_ui.dart';

/// The embedded Qriib meeting experience.
class QriibMeetingView extends StatefulWidget {
  const QriibMeetingView({
    required this.session,
    this.roomId,
    this.ui,
    this.audioOnly = false,
    this.initialWhiteboardOpen,
    this.onClosed,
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

  @override
  State<QriibMeetingView> createState() => _QriibMeetingViewState();
}

class _QriibMeetingViewState extends State<QriibMeetingView> {
  static const _qriibPurple = Color(0xff8b5cf6);
  static const _defaultBackground = Color(0xff0b0d12);
  static const _defaultSurface = Color(0xff1a1d25);
  static const _inactiveControl = Color(0xff343842);
  static const _controlDimension = 56.0;

  late final QriibMeetingActions _actions = _QriibMeetingViewActions(this);
  var _closed = false;
  var _canPop = false;
  late var _isWhiteboardOpen =
      widget.initialWhiteboardOpen ?? widget.ui?.initialWhiteboardOpen ?? false;
  QriibMeetException? _uiError;

  QriibMeetingUiConfig get _ui => widget.ui ?? const QriibMeetingUiConfig();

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
      _setUiError(const QriibSessionException('Unable to leave the meeting.'));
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
      _setUiError(const QriibSessionException('Unable to update the meeting.'));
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
      _setUiError(const QriibSessionException(
        'Unable to render the meeting exit confirmation.',
      ));
      return null;
    }
  }

  Future<QriibMeetingExitIntent?> _showDefaultLeaveDialog() =>
      showDialog<QriibMeetingExitIntent>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor:
              _style?.leaveDialog?.backgroundColor ?? _surfaceColor,
          shape: _style?.leaveDialog?.borderRadius == null
              ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))
              : RoundedRectangleBorder(
                  borderRadius: _style!.leaveDialog!.borderRadius!,
                  side: _style!.leaveDialog!.border ?? BorderSide.none,
                ),
          title: const Text(
            'Leave meeting?',
            style: TextStyle(color: Colors.white),
          ),
          content: const Text(
            'Your camera and microphone will disconnect.',
            style: TextStyle(color: Color(0xffc7cad4)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('Cancel'),
            ),
            if (widget.roomId != null)
              TextButton(
                onPressed: () => Navigator.pop(
                  context,
                  QriibMeetingExitIntent.endForAll,
                ),
                style: TextButton.styleFrom(foregroundColor: _dangerColor),
                child: const Text('End for everyone'),
              ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, QriibMeetingExitIntent.leave),
              style: FilledButton.styleFrom(backgroundColor: _accentColor),
              child: const Text('Leave meeting'),
            ),
          ],
        ),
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
            return _buildInlineError('Unable to render participants.');
          }
        }
        final panel = _style?.participantsPanel;
        return DecoratedBox(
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
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Center(
                  child: Container(
                    height: 4,
                    width: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xff707582),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Participants (${state.participants.length})',
                  style: TextStyle(
                    color: panel?.foregroundColor ?? Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                ...state.participants.map(
                  (participant) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: _qriibPurple.withValues(alpha: 0.24),
                      foregroundColor: Colors.white,
                      child: Text(_participantInitial(participant)),
                    ),
                    title: Text(
                      _participantName(participant),
                      style: TextStyle(
                        color: panel?.foregroundColor ?? Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(QriibMeetingState state) {
    final appStyle = _style?.appBar;
    final title = appStyle?.titleBuilder?.call(state) ??
        appStyle?.title ??
        '${state.participants.length} participant${state.participants.length == 1 ? '' : 's'}';
    final defaultAppBar = AppBar(
      elevation: 0,
      backgroundColor: appStyle?.backgroundColor ?? Colors.transparent,
      foregroundColor: appStyle?.foregroundColor ?? Colors.white,
      automaticallyImplyLeading: false,
      leading: appStyle?.showBackButton == false
          ? null
          : IconButton.filledTonal(
              tooltip: appStyle?.backTooltip ?? 'Back',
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
        title: const Text('Unable to render meeting header'),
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
        return _buildInlineError('Unable to render meeting loading state.');
      }
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 420,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 0.74,
      ),
      itemCount: state.participants.length,
      itemBuilder: (context, index) => _buildParticipantTile(
        state.participants[index],
        isLocal: index == 0,
      ),
    );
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
        return _buildInlineError('Unable to render participant tile.');
      }
    }
    return _DefaultParticipantTile(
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
      return engine.VideoTrackRenderer(
        video.engineTrack as engine.VideoTrack,
        fit: engine.VideoViewFit.cover,
      );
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
            const Text(
              'Camera off',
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
      return _buildInlineError('Unable to render no-video state.');
    }
  }

  Widget _buildControls(QriibMeetingState state) {
    final defaultControls = _buildDefaultControls(state);
    final custom = _ui.controlsBuilder;
    if (custom == null) return defaultControls;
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
      return _buildInlineError('Unable to render meeting controls.');
    }
  }

  Widget _buildDefaultControls(QriibMeetingState state) => Row(
        mainAxisAlignment:
            _style?.controls?.alignment ?? MainAxisAlignment.spaceEvenly,
        children: [
          _controlButton(
            control: QriibMeetingControl.microphone,
            state: state,
            onPressed: () => _setMicrophoneEnabled(!state.isMicrophoneEnabled),
            icon: _iconFor(
                QriibMeetingControl.microphone,
                state.isMicrophoneEnabled,
                state.isMicrophoneEnabled ? Icons.mic : Icons.mic_off),
            backgroundColor: _accentColor,
            isEnabled: state.isMicrophoneEnabled,
            defaultTooltip: state.isMicrophoneEnabled
                ? 'Mute microphone'
                : 'Unmute microphone',
          ),
          if (!widget.audioOnly)
            _controlButton(
              control: QriibMeetingControl.camera,
              state: state,
              onPressed: () => _setCameraEnabled(!state.isCameraEnabled),
              icon: _iconFor(QriibMeetingControl.camera, state.isCameraEnabled,
                  state.isCameraEnabled ? Icons.videocam : Icons.videocam_off),
              backgroundColor: _accentColor,
              isEnabled: state.isCameraEnabled,
              defaultTooltip:
                  state.isCameraEnabled ? 'Turn camera off' : 'Turn camera on',
            ),
          _controlButton(
            control: QriibMeetingControl.participants,
            state: state,
            onPressed: _showParticipants,
            icon: _iconFor(
                QriibMeetingControl.participants, true, Icons.people_outline),
            backgroundColor: _inactiveControl,
            defaultTooltip: 'Participants',
          ),
          _controlButton(
            control: QriibMeetingControl.whiteboard,
            state: state,
            onPressed: () =>
                setState(() => _isWhiteboardOpen = !_isWhiteboardOpen),
            icon: _iconFor(
              QriibMeetingControl.whiteboard,
              _isWhiteboardOpen,
              _isWhiteboardOpen
                  ? FluentIcons.whiteboard_24_filled
                  : FluentIcons.whiteboard_24_regular,
            ),
            backgroundColor:
                _isWhiteboardOpen ? _accentColor : _inactiveControl,
            defaultTooltip:
                _isWhiteboardOpen ? 'Close whiteboard' : 'Whiteboard',
          ),
          _controlButton(
            control: QriibMeetingControl.leave,
            state: state,
            onPressed: _confirmLeave,
            icon: _iconFor(QriibMeetingControl.leave, true, Icons.call_end),
            defaultTooltip: 'Leave meeting',
            backgroundColor: _dangerColor,
          ),
        ],
      );

  Widget _controlButton({
    required QriibMeetingControl control,
    required QriibMeetingState state,
    required VoidCallback onPressed,
    required IconData icon,
    required String defaultTooltip,
    Color? backgroundColor,
    bool isEnabled = true,
  }) {
    final style = _controlStyle(control);
    final iconBuilder = _ui.controlIconBuilder;
    final tooltipBuilder = _ui.controlTooltipBuilder;
    Widget iconWidget;
    String tooltip;
    try {
      iconWidget = iconBuilder?.call(context, control, state) ??
          Icon(icon, size: style?.iconSize, color: style?.foregroundColor);
    } catch (_) {
      iconWidget = Icon(icon);
    }
    try {
      tooltip = tooltipBuilder?.call(control, state) ??
          style?.tooltip ??
          defaultTooltip;
    } catch (_) {
      tooltip = defaultTooltip;
    }
    final resolvedBackgroundColor = style?.backgroundColor ??
        (!isEnabled
            ? style?.inactiveBackgroundColor ?? _inactiveControl
            : backgroundColor ?? _accentColor);
    final buttonStyle = style?.buttonStyle ??
        IconButton.styleFrom(
          minimumSize: const Size.square(_controlDimension),
          maximumSize: const Size.square(_controlDimension),
          backgroundColor: resolvedBackgroundColor,
          foregroundColor: style?.foregroundColor ?? Colors.white,
          padding: const EdgeInsets.all(14),
        );
    return IconButton.filled(
      tooltip: tooltip,
      style: buttonStyle,
      onPressed: onPressed,
      icon: iconWidget,
    );
  }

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
        return _buildInlineError('Unable to render meeting error.');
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
              error.message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _style?.feedback?.foregroundColor ?? Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: details.retry,
              style: FilledButton.styleFrom(backgroundColor: _accentColor),
              child: const Text('Dismiss'),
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
          'Connected',
          const Color(0xff34d399)
        ),
      QriibMeetingConnection.connecting => (
          'Connecting',
          const Color(0xfffbbf24)
        ),
      QriibMeetingConnection.disconnected => (
          'Offline',
          const Color(0xfff87171)
        ),
    };
    return Semantics(
      label: 'Meeting connection: $label',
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
      participant.name.trim().isEmpty ? 'Guest' : participant.name.trim();

  String _participantInitial(QriibMeetingParticipant participant) =>
      _participantName(participant)[0].toUpperCase();

  QriibMeetingControlStyle? _controlStyle(QriibMeetingControl control) =>
      switch (control) {
        QriibMeetingControl.microphone => _style?.controls?.microphone,
        QriibMeetingControl.camera => _style?.controls?.camera,
        QriibMeetingControl.participants => _style?.controls?.participants,
        QriibMeetingControl.whiteboard => _style?.controls?.whiteboard,
        QriibMeetingControl.leave => _style?.controls?.leave,
      };

  IconData _iconFor(
          QriibMeetingControl control, bool enabled, IconData fallback) =>
      (enabled
          ? _controlStyle(control)?.enabledIcon
          : _controlStyle(control)?.disabledIcon) ??
      fallback;

  @override
  Widget build(BuildContext context) => PopScope(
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
            if (_isWhiteboardOpen) {
              return Scaffold(
                backgroundColor: _backgroundColor,
                body: QriibWhiteboardView(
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
                          : 'Participant'),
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
                    ? _DefaultControlsDock(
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
      );

  void _setWhiteboardOpen(bool open) {
    if (_isWhiteboardOpen != open) {
      setState(() => _isWhiteboardOpen = open);
    }
  }

  void _toggleWhiteboard() {
    setState(() => _isWhiteboardOpen = !_isWhiteboardOpen);
  }
}

class _QriibMeetingViewActions implements QriibMeetingActions {
  const _QriibMeetingViewActions(this._view);

  final _QriibMeetingViewState _view;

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

class _DefaultControlsDock extends StatelessWidget {
  const _DefaultControlsDock({
    required this.surfaceColor,
    required this.padding,
    required this.child,
  });

  final Color surfaceColor;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xff343842)),
          boxShadow: const [
            BoxShadow(
                color: Colors.black38, blurRadius: 24, offset: Offset(0, 10)),
          ],
        ),
        child: Padding(
          padding: padding,
          child: child,
        ),
      );
}

class _DefaultParticipantTile extends StatelessWidget {
  const _DefaultParticipantTile({
    required this.participant,
    required this.video,
    required this.placeholder,
    required this.surfaceColor,
    required this.textStyle,
    this.style,
  });

  final QriibMeetingParticipant participant;
  final Widget? video;
  final Widget placeholder;
  final Color surfaceColor;
  final TextStyle? textStyle;
  final QriibMeetingParticipantTileStyle? style;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: style?.borderRadius ?? BorderRadius.circular(28),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: surfaceColor,
            border: style?.border == null
                ? Border.all(color: const Color(0xff343842))
                : Border.fromBorderSide(style!.border!),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              video ?? placeholder,
              if (video != null)
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0x99000000)],
                      stops: [0.55, 1],
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: style?.namePadding ?? const EdgeInsets.all(14),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xb3000000),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      child: Text(
                        participant.name.trim().isEmpty
                            ? 'Guest'
                            : participant.name,
                        style: textStyle ??
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
