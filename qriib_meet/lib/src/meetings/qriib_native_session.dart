import 'dart:async';
import 'dart:io';
import 'package:audio_session/audio_session.dart';
import 'package:floating/floating.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

/// Host-owned CallKit/Telecom integration uses these meeting controls.
/// The SDK does not register a second phone account in the host application.
class QriibSystemSessionControls {
  const QriibSystemSessionControls(
      {required this.initiallyMuted,
      required this.leave,
      required this.setMuted,
      required this.setHeld,
      required this.setRecoveryRequired,
      required this.restartAudioCapture});
  final bool initiallyMuted;
  final Future<void> Function() leave, restartAudioCapture;
  final Future<void> Function(bool) setMuted, setHeld, setRecoveryRequired;
}

/// Presentation state for an application's native call UI.
class QriibSystemSessionState {
  const QriibSystemSessionState(
      {required this.held,
      required this.muted,
      required this.cameraEnabled,
      this.recoveryRequired = false});
  final bool held, muted, cameraEnabled, recoveryRequired;
}

/// Serializes native hold/resume and preserves the user's latest media intent.
class QriibSystemSessionCoordinator extends ChangeNotifier {
  QriibSystemSessionCoordinator(
      {required bool microphoneEnabled,
      required bool cameraEnabled,
      required this.microphone,
      required this.camera,
      required this.playback,
      required this.stopShare,
      required this.leave,
      required this.allowed,
      this.observedMicrophone,
      this.observedCamera,
      this.onChanged})
      : _microphoneIntent = microphoneEnabled,
        _cameraIntent = cameraEnabled;
  final Future<void> Function(bool) microphone, camera, playback;
  final Future<void> Function() stopShare, leave;
  final bool Function(String) allowed;
  final void Function(QriibSystemSessionState)? onChanged;
  final bool Function()? observedMicrophone, observedCamera;
  QriibSystemSessionState? _lastPublished;

  /// Updates the host call UI after a media-engine state change.
  void publishObservedState() => _publish();
  bool _microphoneIntent,
      _cameraIntent,
      held = false,
      recoveryRequired = false,
      _disposed = false;
  Future<void> _queue = Future.value();
  Future<void> _serial(Future<void> Function() action) {
    final next = _queue.then((_) async {
      if (!_disposed) await action();
    });
    _queue = next.catchError((Object _) {});
    return next;
  }

  void _publish() {
    if (_disposed) return;
    final current = QriibSystemSessionState(
        held: held,
        muted: held || !(observedMicrophone?.call() ?? _microphoneIntent),
        cameraEnabled: !held && (observedCamera?.call() ?? _cameraIntent),
        recoveryRequired: recoveryRequired);
    final last = _lastPublished;
    if (last != null &&
        last.held == current.held &&
        last.muted == current.muted &&
        last.cameraEnabled == current.cameraEnabled &&
        last.recoveryRequired == current.recoveryRequired) {
      return;
    }
    _lastPublished = current;
    notifyListeners();
    try {
      onChanged?.call(current);
    } catch (_) {}
  }

  Future<void> setMuted(bool value) => _serial(() async {
        if (!value && !allowed('mic')) throw StateError('Microphone is locked');
        if (!held) await microphone(!value);
        _microphoneIntent = !value;
        _publish();
      });
  Future<void> setCamera(bool value) => _serial(() async {
        if (value && !allowed('webcam')) throw StateError('Camera is locked');
        if (!held) await camera(value);
        _cameraIntent = value;
        _publish();
      });
  Future<void> setHeld(bool value) => _serial(() async {
        if (held == value && !recoveryRequired) return;
        if (value) {
          held = true;
          _publish();
          // Attempt every suspension even when one native operation fails.
          final results = await Future.wait([
            microphone(false),
            camera(false),
            playback(false),
            stopShare()
          ].map((f) => f.then<Object?>((_) => null, onError: (Object e) => e)));
          if (results.any((r) => r != null)) {
            recoveryRequired = true;
            _publish();
            throw StateError('Unable to suspend all media');
          }
        } else {
          try {
            await playback(true);
            await microphone(_microphoneIntent && allowed('mic'));
            await camera(_cameraIntent && allowed('webcam'));
            held = false;
            recoveryRequired = false;
          } catch (_) {
            held = true;
            recoveryRequired = true;
            await Future.wait([
              microphone(false),
              camera(false),
              playback(false)
            ].map((f) => f.catchError((Object _) {})));
            rethrow;
          } finally {
            _publish();
          }
        }
      });
  Future<void> requireRecovery(bool value) async {
    if (_disposed) return;
    if (value && !held) await setHeld(true);
    recoveryRequired = value;
    _publish();
  }

  Future<void> restartAudio() => _serial(() async {
        if (held) return;
        await microphone(false);
        await microphone(_microphoneIntent && allowed('mic'));
      });
  QriibSystemSessionControls get controls => QriibSystemSessionControls(
      initiallyMuted: !_microphoneIntent,
      leave: leave,
      setMuted: setMuted,
      setHeld: setHeld,
      setRecoveryRequired: requireRecovery,
      restartAudioCapture: restartAudio);
  Future<void> shutdown() async {
    _disposed = true;
    await _queue;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Interruption observer and Android PiP lifecycle. It leaves WebRTC in charge
/// of audio-session configuration; observing an interruption never unmutes.
class QriibNativeSession {
  QriibNativeSession({required this.onHold, required this.onResumeRequired});
  final Future<void> Function() onHold, onResumeRequired;
  StreamSubscription<AudioInterruptionEvent>? _interruptions;
  StreamSubscription<void>? _noisy;
  bool _disposed = false;
  static bool get supportsPip => !kIsWeb && Platform.isAndroid;
  static Future<void> enterPictureInPicture() async {
    if (!supportsPip ||
        !await Floating().isPipAvailable ||
        await Floating().enable(const ImmediatePiP()) != PiPStatus.enabled) {
      throw StateError('Picture in picture unavailable');
    }
  }

  Future<void> start({required bool interruptions, required bool pip}) async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
      return;
    }
    if (interruptions) {
      try {
        final audio = await AudioSession.instance;
        if (_disposed) return;
        _interruptions = audio.interruptionEventStream.listen((event) {
          unawaited((event.begin ? onHold() : onResumeRequired())
              .catchError((Object _) {}));
        });
        _noisy = audio.becomingNoisyEventStream.listen((_) {
          unawaited(onHold().catchError((Object _) {}));
        });
      } catch (_) {
        /* Hosts without the native plugin can still use callbacks. */
      }
    }
    if (pip && supportsPip && !_disposed) {
      try {
        if (await Floating().isPipAvailable && !_disposed) {
          await Floating().enable(const OnLeavePiP());
        }
        if (_disposed) await Floating().cancelOnLeavePiP();
      } catch (_) {/* PiP may be disabled by the device. */}
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    await _interruptions?.cancel();
    await _noisy?.cancel();
    if (supportsPip) {
      try {
        await Floating().cancelOnLeavePiP();
      } catch (_) {}
    }
  }
}

/// Renders a compact meeting surface when Android reports PiP. Window changes
/// trigger status checks, so no background polling timer is retained.
class QriibPipSurface extends StatefulWidget {
  const QriibPipSurface(
      {super.key, required this.child, required this.compact});
  final Widget child, compact;
  @override
  State<QriibPipSurface> createState() => _PipSurfaceState();
}

class _PipSurfaceState extends State<QriibPipSurface>
    with WidgetsBindingObserver {
  bool _pip = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_check());
  }

  @override
  void didChangeMetrics() {
    unawaited(_check());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    unawaited(_check());
  }

  Future<void> _check() async {
    try {
      final enabled = await Floating().pipStatus == PiPStatus.enabled;
      if (mounted && enabled != _pip) setState(() => _pip = enabled);
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _pip ? widget.compact : widget.child;
}
