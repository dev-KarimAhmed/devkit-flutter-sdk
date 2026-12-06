import '../../meetings/qriib_meeting_localization.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../data/datasources/whiteboard_remote_datasource.dart';
import '../data/models/whiteboard_token_request.dart';
import '../data/repositories/whiteboard_repository_impl.dart';
import '../domain/whiteboard_load_generation.dart';
import '../domain/whiteboard_native_bridge_codec.dart';
import '../domain/whiteboard_native_bridge_controller.dart';
import '../qriib_whiteboard_config.dart';
import 'widgets/whiteboard_dock_controls.dart';

/// Embedded collaborative Whiteboard view powered by Excalidraw with native Flutter controls.
class QriibWhiteboardView extends StatefulWidget {
  const QriibWhiteboardView({
    super.key,
    required this.roomId,
    required this.identity,
    required this.name,
    this.canEdit = true,
    this.color = '#3B82F6',
    this.theme = 'light',
    this.lang = 'en',
    this.config = const QriibWhiteboardConfig(),
    this.controller,
    this.onClose,
    this.showTopBar = true,
    this.showDockControls = true,
    this.interactionEnabled = true,
    this.gestureRecognizers = const <Factory<OneSequenceGestureRecognizer>>{},
  });

  final String roomId;
  final String identity;
  final String name;
  final bool canEdit;
  final String color;
  final String theme;
  final String lang;
  final QriibWhiteboardConfig config;
  final WhiteboardNativeBridgeController? controller;
  final VoidCallback? onClose;
  final bool showTopBar;
  final bool showDockControls;
  final bool interactionEnabled;
  final Set<Factory<OneSequenceGestureRecognizer>> gestureRecognizers;

  @override
  State<QriibWhiteboardView> createState() => _QriibWhiteboardViewState();
}

class _QriibWhiteboardViewState extends State<QriibWhiteboardView>
    with AutomaticKeepAliveClientMixin<QriibWhiteboardView> {
  late final WhiteboardNativeBridgeController _bridgeController;
  late final bool _ownsController;
  late final WhiteboardRepositoryImpl _repository;
  final WhiteboardLoadGeneration _loadGeneration = WhiteboardLoadGeneration();
  final WhiteboardHostReadyHandshake _hostReadyHandshake =
      WhiteboardHostReadyHandshake();

  WebViewController? _webViewController;
  Future<void> _nativeCommandQueue = Future<void>.value();
  bool _isLoading = true;
  String? _errorMessage;
  String? _whiteboardUrl;
  int _webContentRecoveryAttempts = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _bridgeController = widget.controller ??
        WhiteboardNativeBridgeController(
          initialState: WhiteboardNativeState(
            canEdit: widget.canEdit,
            activeTool: widget.canEdit
                ? WhiteboardNativeTool.pen
                : WhiteboardNativeTool.hand,
            viewTheme: widget.theme,
          ),
          preferences: WhiteboardViewPreferences(
            whiteboardViewTheme: widget.theme,
          ),
        );
    _bridgeController.addListener(_onBridgeStateChanged);

    final dataSource = WhiteboardRemoteDataSource(config: widget.config);
    _repository = WhiteboardRepositoryImpl(remoteDataSource: dataSource);

    _scheduleCanEditSync();
    unawaited(_loadWhiteboard());
  }

  @override
  void didUpdateWidget(covariant QriibWhiteboardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roomId != widget.roomId ||
        oldWidget.identity != widget.identity ||
        oldWidget.name != widget.name ||
        oldWidget.theme != widget.theme ||
        oldWidget.lang != widget.lang) {
      unawaited(_loadWhiteboard());
    }
    if (oldWidget.canEdit != widget.canEdit) {
      _scheduleCanEditSync();
    }
    if (oldWidget.interactionEnabled != widget.interactionEnabled) {
      unawaited(_applyInteractionMode());
    }
  }

  @override
  void dispose() {
    _loadGeneration.close();
    _webViewController = null;
    _bridgeController.removeListener(_onBridgeStateChanged);
    if (_ownsController) {
      _bridgeController.dispose();
    }
    super.dispose();
  }

  void _scheduleCanEditSync() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _bridgeController.setCanEdit(widget.canEdit);
    });
  }

  void _markBridgeGenerationUnavailable() {
    if (!mounted) return;
    _bridgeController.setBridgeReady(false);
  }

  void _onBridgeStateChanged() {
    if (!mounted) return;
    final state = _bridgeController.state;
    final command = state.pendingCommand;
    if (command != null) {
      final controller = _webViewController;
      final generation = _loadGeneration.current;
      _nativeCommandQueue = _nativeCommandQueue.then(
        (_) => _dispatchNativeCommand(command, controller, generation),
      );
    }
    setState(() {});
  }

  Future<void> _loadWhiteboard() async {
    final generation = _loadGeneration.tryBegin();
    if (generation == null) return;
    _markBridgeGenerationUnavailable();
    try {
      if (!_isCurrentLoad(generation)) return;
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final tokenRequest = WhiteboardTokenRequest(
        roomId: widget.roomId,
        identity: widget.identity,
        name: widget.name,
        color: widget.color,
        canEdit: widget.canEdit,
        theme: widget.theme,
        lang: widget.lang,
      );

      final tokenResponse = await _repository.generateToken(tokenRequest);
      if (!_isCurrentLoad(generation)) return;

      final whiteboardUrl = _withMobileAppParams(tokenResponse.whiteboardUrl);

      final webViewController = WebViewController();
      await webViewController.setJavaScriptMode(JavaScriptMode.unrestricted);
      await webViewController.addJavaScriptChannel(
        'QriibWhiteboard',
        onMessageReceived: (message) {
          if (!_isCurrentLoad(generation)) return;
          _handleNativeBridgeMessage(
            message,
            generation,
            webViewController,
          );
        },
      );

      await webViewController.setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            if (!_isCurrentLoad(generation)) return;
            _markBridgeGenerationUnavailable();
            setState(() {
              _isLoading = true;
            });
          },
          onPageFinished: (String url) {
            if (!_isCurrentLoad(generation)) return;
            _webContentRecoveryAttempts = 0;
            unawaited(_applyInteractionMode(webViewController));
            unawaited(
              _dispatchHostReady(
                webViewController,
                generation: generation,
              ),
            );
            setState(() {
              _isLoading = false;
            });
          },
          onWebResourceError: (WebResourceError error) {
            if (!_isCurrentLoad(generation)) return;
            if (error.errorType ==
                WebResourceErrorType.webContentProcessTerminated) {
              unawaited(
                _recoverTerminatedWebContent(
                  error,
                  generation,
                  webViewController,
                ),
              );
              return;
            }
            if (error.isForMainFrame == false) {
              return;
            }
            setState(() {
              _isLoading = false;
              _errorMessage = 'Failed to load whiteboard: ${error.description}';
            });
          },
        ),
      );

      if (!_isCurrentLoad(generation)) return;
      setState(() {
        _webViewController = webViewController;
        _whiteboardUrl = whiteboardUrl;
      });
      await webViewController.loadRequest(Uri.parse(whiteboardUrl));

      if (!_isCurrentLoad(generation)) return;
      setState(() {
        _isLoading = false;
      });
      unawaited(_applyInteractionMode(webViewController));
      unawaited(
        _dispatchHostReady(
          webViewController,
          generation: generation,
        ),
      );
    } catch (e) {
      if (!_isCurrentLoad(generation)) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to initialize whiteboard: ${e.toString()}';
      });
    }
  }

  bool _isCurrentLoad(int generation) {
    return mounted && _loadGeneration.isCurrent(generation);
  }

  Future<void> _recoverTerminatedWebContent(
    WebResourceError error,
    int generation,
    WebViewController webViewController,
  ) async {
    if (!_isCurrentLoad(generation)) return;
    _markBridgeGenerationUnavailable();

    if (_webContentRecoveryAttempts >= 2) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Whiteboard renderer stopped responding. Tap retry.';
      });
      return;
    }

    _webContentRecoveryAttempts += 1;
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!_isCurrentLoad(generation)) return;

    try {
      _markBridgeGenerationUnavailable();
      await webViewController.reload();
      return;
    } catch (e) {
      debugPrint('Whiteboard reload after renderer termination failed: $e');
    }

    if (!_isCurrentLoad(generation)) return;
    await _loadWhiteboard();
  }

  String _withMobileAppParams(String url) {
    final uri = Uri.parse(url);
    final hashParams = Uri.splitQueryString(uri.fragment);
    final nextParams = <String, String>{
      ...hashParams,
      'client': 'mobile-app',
      'nativeTools': '1',
      'roomServerUrl': widget.config.apiUrl,
    };
    return uri
        .replace(fragment: Uri(queryParameters: nextParams).query)
        .toString();
  }

  String? _asString(Object? value) {
    if (value is! String || value == 'mixed') return null;
    return value;
  }

  bool? _asBool(Object? value) {
    return value is bool ? value : null;
  }

  int? _asInt(Object? value) {
    if (value == 'mixed') return null;
    return value is num ? value.round() : null;
  }

  void _handleNativeBridgeMessage(
    JavaScriptMessage message,
    int generation,
    WebViewController webViewController,
  ) {
    try {
      final decoded = jsonDecode(message.message);
      if (decoded is! Map<String, dynamic>) return;
      final type = decoded['type'] as String?;
      final payload = decoded['payload'];

      switch (type) {
        case 'ready':
          _bridgeController.setBridgeReady(true);
          unawaited(
            _dispatchHostReady(
              webViewController,
              generation: generation,
            ),
          );
          break;
        case 'canEditChanged':
          if (payload is Map<String, dynamic>) {
            _bridgeController.setCanEdit(payload['canEdit'] == true);
          }
          break;
        case 'commandResult':
          if (payload is Map<String, dynamic>) {
            final sequence = _asInt(payload['sequence']);
            final commandType = _asString(
              payload['command'] ?? payload['type'],
            );
            final ok = _asBool(payload['ok']);
            if (sequence != null && commandType != null && ok != null) {
              _bridgeController.applyCommandResult(
                sequence: sequence,
                type: commandType,
                ok: ok,
                error: _asString(payload['error']),
              );
            }
          }
          break;
        case 'toolChanged':
        case 'stateChanged':
          if (payload is Map<String, dynamic>) {
            decodeWhiteboardRemoteState(payload).applyTo(_bridgeController);
          }
          break;
      }
    } catch (_) {}
  }

  Future<void> _dispatchNativeCommand(
    WhiteboardNativeCommand command,
    WebViewController? controller,
    int generation,
  ) async {
    if (!_isCurrentLoad(generation)) return;

    final dispatchCommands = <Map<String, Object?>>[command.toJson()];

    if (controller == null ||
        !_isCurrentLoad(generation) ||
        !identical(_webViewController, controller)) {
      if (!_isCurrentLoad(generation)) return;
      _bridgeController.markCommandDispatchFailed(
        command,
        'webview controller unavailable',
      );
      return;
    }

    try {
      for (final dispatchCommand in dispatchCommands) {
        if (!_isCurrentLoad(generation) ||
            !identical(_webViewController, controller)) {
          return;
        }
        await controller.runJavaScript(
          buildWhiteboardDispatchJavaScript(
            dispatchCommand,
            failureSequence: command.sequence,
            failureCommand: command.type,
          ),
        );
      }
    } catch (error) {
      if (!_isCurrentLoad(generation) ||
          !identical(_webViewController, controller)) {
        return;
      }
      _bridgeController.markCommandDispatchFailed(command, error);
    }
  }

  Future<void> _dispatchHostReady(
    WebViewController controller, {
    required int generation,
  }) async {
    if (!_isCurrentLoad(generation) ||
        !identical(_webViewController, controller) ||
        !_hostReadyHandshake.begin(generation)) {
      return;
    }
    final payload = buildWhiteboardHostReadyPayload(
      _bridgeController.state,
    );
    final encodedCommand = jsonEncode(<String, Object?>{
      'type': 'hostReady',
      'payload': payload,
    });

    var sent = false;
    try {
      final result = await controller.runJavaScriptReturningResult('''
(() => {
  if (!window.qriibWhiteboard || !window.qriibWhiteboard.dispatch) return false;
  window.qriibWhiteboard.dispatch($encodedCommand);
  return true;
})()
''');
      sent = result == true || result.toString() == 'true';
    } catch (_) {
      sent = false;
    } finally {
      _hostReadyHandshake.finish(generation, sent: sent);
    }
  }

  Future<void> _applyInteractionMode([WebViewController? target]) async {
    final controller = target ?? _webViewController;
    if (controller == null) return;

    final disabled = !widget.interactionEnabled;
    final script = disabled
        ? '''
(() => {
  const styleId = 'flutter-whiteboard-viewer-mode-style';
  let style = document.getElementById(styleId);
  if (!style) {
    style = document.createElement('style');
    style.id = styleId;
    const styleHost = document.head || document.documentElement || document.body;
    if (!styleHost) return;
    styleHost.appendChild(style);
  }
  style.textContent = `
    html, body, body * {
      pointer-events: none !important;
      -webkit-touch-callout: none !important;
      -webkit-user-select: none !important;
      user-select: none !important;
    }
  `;
})();
'''
        : '''
(() => {
  const style = document.getElementById('flutter-whiteboard-viewer-mode-style');
  if (style) style.remove();
})();
''';

    try {
      await controller.runJavaScript(script);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final state = _bridgeController.state;
    final isDark = widget.theme == 'dark';
    final backgroundColor = isDark ? const Color(0xFF121212) : Colors.white;

    if (_isLoading && _whiteboardUrl == null) {
      return Scaffold(
        backgroundColor: backgroundColor,
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_errorMessage != null && _whiteboardUrl == null) {
      return Scaffold(
        backgroundColor: backgroundColor,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline,
                    size: 56, color: Colors.redAccent),
                const SizedBox(height: 16),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _loadWhiteboard,
                  icon: const Icon(Icons.refresh),
                  label: Text(QriibMeetingStrings.of(context).text('Retry')),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      body: Stack(
        children: [
          // 1. WebView
          Positioned.fill(
            child: _webViewController == null
                ? const SizedBox.shrink()
                : IgnorePointer(
                    ignoring: !widget.interactionEnabled,
                    child: WebViewWidget(
                      controller: _webViewController!,
                      gestureRecognizers: widget.gestureRecognizers,
                    ),
                  ),
          ),

          // 2. Top Chrome / Navigation
          if (widget.showTopBar)
            Positioned(
              top: MediaQuery.paddingOf(context).top + 8,
              left: 16,
              right: 16,
              child: PointerInterceptor(
                child: Row(
                  children: [
                    if (widget.onClose != null)
                      Container(
                        decoration: BoxDecoration(
                          color:
                              isDark ? const Color(0xFF222630) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                          tooltip: QriibMeetingStrings.of(context)
                              .text('Close whiteboard'),
                          onPressed: widget.onClose,
                        ),
                      ),
                    const Spacer(),
                    // History Controls (Undo / Redo)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF222630) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.undo_rounded),
                            tooltip:
                                QriibMeetingStrings.of(context).text('Undo'),
                            color: state.canUndo
                                ? (isDark ? Colors.white : Colors.black87)
                                : Colors.grey.shade400,
                            onPressed: state.canUndo
                                ? () => _bridgeController.undo()
                                : null,
                          ),
                          IconButton(
                            icon: const Icon(Icons.redo_rounded),
                            tooltip:
                                QriibMeetingStrings.of(context).text('Redo'),
                            color: state.canRedo
                                ? (isDark ? Colors.white : Colors.black87)
                                : Colors.grey.shade400,
                            onPressed: state.canRedo
                                ? () => _bridgeController.redo()
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 3. Native Dock Controls at bottom
          if (widget.showDockControls && widget.canEdit)
            Positioned(
              left: 0,
              right: 0,
              bottom: MediaQuery.paddingOf(context).bottom + 12,
              child: PointerInterceptor(
                child: WhiteboardDockControls(
                  controller: _bridgeController,
                ),
              ),
            ),

          // 4. Loading Overlay
          if (_isLoading)
            Positioned.fill(
              child: Container(
                color: backgroundColor.withValues(alpha: 0.7),
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
