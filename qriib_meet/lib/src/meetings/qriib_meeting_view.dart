import 'package:flutter/material.dart';

import '../qriibkit/qriibkit_client.dart' as engine;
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
    this.onClosed,
    super.key,
  });

  final QriibMeetingSession session;
  final String? roomId;

  /// Optional visual configuration for the embedded meeting experience.
  final QriibMeetingUiConfig? ui;
  final bool audioOnly;
  final VoidCallback? onClosed;

  @override
  State<QriibMeetingView> createState() => _QriibMeetingViewState();
}

class _QriibMeetingViewState extends State<QriibMeetingView> {
  late final QriibMeetingActions _actions = _QriibMeetingViewActions(this);
  var _closed = false;
  QriibMeetException? _uiError;

  QriibMeetingUiConfig get _ui => widget.ui ?? const QriibMeetingUiConfig();

  QriibMeetingStyle? get _style => _ui.style;
  Color get _backgroundColor =>
      _style?.backgroundColor ?? _ui.backgroundColor ?? const Color(0xff101216);
  Color get _surfaceColor =>
      _style?.surfaceColor ?? _ui.surfaceColor ?? const Color(0xff21242a);
  Color? get _accentColor => _style?.accentColor ?? _ui.accentColor;
  Color get _dangerColor =>
      _style?.dangerColor ?? _ui.dangerColor ?? Colors.red;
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
      widget.onClosed?.call();
    } on QriibMeetException catch (error) {
      _closed = false;
      _setUiError(error);
    } catch (_) {
      _closed = false;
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
          backgroundColor: _style?.leaveDialog?.backgroundColor,
          shape: _style?.leaveDialog?.borderRadius == null
              ? null
              : RoundedRectangleBorder(
                  borderRadius: _style!.leaveDialog!.borderRadius!,
                  side: _style!.leaveDialog!.border ?? BorderSide.none,
                ),
          title: const Text('Leave meeting?'),
          content: const Text('Your camera and microphone will disconnect.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            if (widget.roomId != null)
              TextButton(
                onPressed: () => Navigator.pop(
                  context,
                  QriibMeetingExitIntent.endForAll,
                ),
                child: const Text('End for everyone'),
              ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, QriibMeetingExitIntent.leave),
              child: const Text('Leave meeting'),
            ),
          ],
        ),
      );

  void _showParticipants() {
    final state = widget.session.state;
    showModalBottomSheet<void>(
      context: context,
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
            color: panel?.backgroundColor,
            border: panel?.border == null
                ? null
                : Border.fromBorderSide(panel!.border!),
            borderRadius: panel?.borderRadius,
          ),
          child: ListView(
            children: state.participants
                .map((participant) => ListTile(
                    title: Text(participant.name,
                        style: panel?.foregroundColor == null
                            ? null
                            : TextStyle(color: panel!.foregroundColor))))
                .toList(),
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
      backgroundColor: appStyle?.backgroundColor ?? Colors.transparent,
      foregroundColor: appStyle?.foregroundColor ?? Colors.white,
      automaticallyImplyLeading:
          appStyle == null || appStyle.showBackButton != false,
      leading: appStyle == null || appStyle.showBackButton == false
          ? null
          : IconButton(
              tooltip: appStyle.backTooltip ?? 'Leave meeting',
              color: appStyle.backIconColor,
              onPressed: _confirmLeave,
              icon: Icon(appStyle.backIcon ?? Icons.arrow_back),
            ),
      title: Text(title, style: appStyle?.titleTextStyle),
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
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 360,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.78,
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
        child: CircleAvatar(
          radius: 42,
          child: Text(
            participant.name.isEmpty ? '?' : participant.name[0].toUpperCase(),
          ),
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
              defaultTooltip:
                  state.isCameraEnabled ? 'Turn camera off' : 'Turn camera on',
            ),
          _controlButton(
            control: QriibMeetingControl.participants,
            state: state,
            onPressed: _showParticipants,
            icon: _iconFor(
                QriibMeetingControl.participants, true, Icons.people_outline),
            defaultTooltip: 'Participants',
            tonal: true,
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
    bool tonal = false,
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
    final buttonStyle = style?.buttonStyle ??
        (backgroundColor == null
            ? null
            : IconButton.styleFrom(
                backgroundColor: style?.backgroundColor ?? backgroundColor,
                foregroundColor: style?.foregroundColor));
    return tonal
        ? IconButton.filledTonal(
            tooltip: tooltip,
            onPressed: onPressed,
            icon: iconWidget,
          )
        : IconButton.filled(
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
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: _style?.feedback?.foregroundColor),
            const SizedBox(height: 8),
            Text(error.message,
                style: TextStyle(
                    color: _style?.feedback?.foregroundColor ?? Colors.white)),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: details.retry,
              child: const Text('Dismiss'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInlineError(String message) => Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(message, style: const TextStyle(color: Colors.white)),
        ),
      );

  QriibMeetingControlStyle? _controlStyle(QriibMeetingControl control) =>
      switch (control) {
        QriibMeetingControl.microphone => _style?.controls?.microphone,
        QriibMeetingControl.camera => _style?.controls?.camera,
        QriibMeetingControl.participants => _style?.controls?.participants,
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
        canPop: false,
        onPopInvokedWithResult: (_, __) => _confirmLeave(),
        child: StreamBuilder<QriibMeetingState>(
          stream: widget.session.states,
          initialData: widget.session.state,
          builder: (context, snapshot) {
            final state = snapshot.data!;
            return Scaffold(
              backgroundColor: _backgroundColor,
              appBar: _buildAppBar(state),
              body: _buildBody(state),
              bottomNavigationBar: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: _buildControls(state),
                ),
              ),
            );
          },
        ),
      );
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
        borderRadius: style?.borderRadius ?? BorderRadius.circular(20),
        child: DecoratedBox(
          decoration: BoxDecoration(
              color: surfaceColor,
              border: style?.border == null
                  ? null
                  : Border.fromBorderSide(style!.border!)),
          child: Stack(
            fit: StackFit.expand,
            children: [
              video ?? placeholder,
              Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: style?.namePadding ?? const EdgeInsets.all(12),
                  child: Text(
                    participant.name,
                    style: textStyle ?? const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
