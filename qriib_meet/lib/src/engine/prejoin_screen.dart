import 'package:collection/collection.dart';
import 'package:flutter/material.dart';

import '../meetings/qriib_audio_device.dart';
import '../meetings/qriib_meeting_configuration.dart';
import '../meetings/qriib_prejoin_configuration.dart';
import '../meetings/qriib_prejoin_session.dart';

/// Media settings and selected audio devices returned by the lobby route.
///
/// The join flow passes the enabled flags to the new meeting connection after
/// disposing preview. Speakerphone preference is not included.
class QriibPreJoinResult {
  /// Captures local media flags and device choices when join is invoked.
  const QriibPreJoinResult({
    required this.cameraEnabled,
    required this.microphoneEnabled,
    this.selectedVideoInputId,
    this.selectedAudioInput,
    this.selectedAudioOutput,
  });

  /// Camera setting selected when the preview's join action was invoked.
  final bool cameraEnabled;

  /// Microphone setting selected when the preview's join action was invoked.
  final bool microphoneEnabled;

  /// Selected audio input device from preview, if chosen.
  final String? selectedVideoInputId;
  final QriibAudioDevice? selectedAudioInput;

  /// Selected audio output device from preview, if chosen.
  final QriibAudioDevice? selectedAudioOutput;
}

/// Local preview screen shown before a Qriib meeting connects.
///
/// The default join action pops this route with a [QriibPreJoinResult]; backing
/// out returns no result. Neither action connects to a room. This view does
/// not dispose [session]; its host owns cleanup. The standard meeting join
/// flow performs that cleanup after the lobby route completes.
class QriibPreJoinView extends StatefulWidget {
  /// Builds a preview for [session] using [roomTitle] as its default-body heading.
  ///
  /// The owner must dispose the session after this view is no longer used.
  /// [QriibPreJoinConfiguration.enabled] governs the standard join flow, not
  /// whether an explicitly constructed view renders.
  const QriibPreJoinView({
    super.key,
    required this.session,
    required this.roomTitle,
    this.configuration = const QriibPreJoinConfiguration(),
  });

  /// Local media preview and device settings owned by the caller.
  final QriibPreJoinSession session;

  /// Heading used by the default body.
  ///
  /// The standard join flow resolves configuration title overrides before
  /// supplying this value; the view does not resolve them itself.
  final String roomTitle;

  /// Theme, device-picker visibility, and optional replacement body builder.
  final QriibPreJoinConfiguration configuration;

  /// Creates the state that rebuilds when preview settings change.
  @override
  State<QriibPreJoinView> createState() => _QriibPreJoinViewState();
}

class _QriibPreJoinViewState extends State<QriibPreJoinView> {
  @override
  Widget build(BuildContext context) => Theme(
      data: widget.configuration.theme.materialTheme,
      child: Scaffold(
        backgroundColor: widget.configuration.theme.backgroundColor,
        body: SafeArea(
            child: Lobby(
                session: widget.session,
                roomTitle: widget.roomTitle,
                configuration: widget.configuration,
                onJoin: (result) => Navigator.of(context).pop(result))),
      ));
}

/// Embeddable device preview. The owner handles joining and session disposal.
class Lobby extends StatelessWidget {
  const Lobby(
      {super.key,
      required this.session,
      required this.roomTitle,
      required this.onJoin,
      this.semanticLabel = 'Before joining',
      this.configuration = const QriibPreJoinConfiguration()});
  final QriibPreJoinSession session;
  final String roomTitle, semanticLabel;
  final ValueChanged<QriibPreJoinResult> onJoin;
  final QriibPreJoinConfiguration configuration;
  void _join() {
    final state = session.state.value;
    final selectedInput = state.audioInputs
        .where((d) => d.id == state.selectedAudioInputId)
        .firstOrNull;
    final selectedOutput = state.audioOutputs
        .where((d) => d.id == state.selectedAudioOutputId)
        .firstOrNull;
    onJoin(
      QriibPreJoinResult(
        cameraEnabled: state.cameraEnabled,
        microphoneEnabled: state.microphoneEnabled,
        selectedVideoInputId: state.selectedVideoInputId,
        selectedAudioInput: selectedInput,
        selectedAudioOutput: selectedOutput,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = configuration.theme;
    return Directionality(
        textDirection:
            configuration.textDirection ?? Directionality.of(context),
        child: Semantics(
            container: true,
            explicitChildNodes: true,
            label: semanticLabel == 'Before joining'
                ? configuration.lobbyLabel
                : semanticLabel,
            child: Theme(
                data: theme.materialTheme,
                child: ValueListenableBuilder<QriibPreJoinState>(
                  valueListenable: session.state,
                  builder: (context, state, _) {
                    return configuration.builder?.call(
                          context,
                          state,
                          session,
                          _join,
                        ) ??
                        _DefaultPreJoinBody(
                          session: session,
                          state: state,
                          title: roomTitle,
                          theme: theme,
                          configuration: configuration,
                          showDeviceSelector: configuration.showDeviceSelector,
                          onJoin: _join,
                        );
                  },
                ))));
  }
}

class _DefaultPreJoinBody extends StatelessWidget {
  const _DefaultPreJoinBody({
    required this.session,
    required this.state,
    required this.title,
    required this.theme,
    required this.configuration,
    required this.showDeviceSelector,
    required this.onJoin,
  });

  final QriibPreJoinSession session;
  final QriibPreJoinState state;
  final String title;
  final QriibMeetingTheme theme;
  final QriibPreJoinConfiguration configuration;
  final bool showDeviceSelector;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                key: const Key('qriib-prejoin-back'),
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Icon(Icons.arrow_back, color: theme.foregroundColor),
              ),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.topBarTextStyle,
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ClipRRect(
              key: const Key('qriib-prejoin-preview'),
              borderRadius: BorderRadius.circular(24),
              child: Container(
                decoration: BoxDecoration(color: theme.tileColor),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (state.cameraEnabled) session.previewVideoView(),
                    if (!state.cameraEnabled)
                      const Center(
                        child: CircleAvatar(
                          radius: 40,
                          child: Icon(Icons.person, size: 40),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (state.videoAvailable) ...[
                _PreJoinToggleButton(
                  key: const Key('qriib-prejoin-toggle-camera'),
                  label: configuration.cameraLabel,
                  icon: state.cameraEnabled
                      ? theme.cameraOnIcon
                      : theme.cameraOffIcon,
                  inactiveColor: configuration.inactiveControlColor,
                  active: state.cameraEnabled,
                  theme: theme,
                  onPressed: () =>
                      session.setCameraEnabled(!state.cameraEnabled),
                ),
                const SizedBox(width: 14),
              ],
              _PreJoinToggleButton(
                key: const Key('qriib-prejoin-toggle-microphone'),
                label: configuration.microphoneLabel,
                icon: state.microphoneEnabled
                    ? theme.microphoneOnIcon
                    : theme.microphoneOffIcon,
                inactiveColor: configuration.inactiveControlColor,
                active: state.microphoneEnabled,
                theme: theme,
                onPressed: () =>
                    session.setMicrophoneEnabled(!state.microphoneEnabled),
              ),
              if (state.canToggleSpeakerphone) ...[
                const SizedBox(width: 14),
                _PreJoinToggleButton(
                  key: const Key('qriib-prejoin-toggle-speaker'),
                  label: configuration.speakerLabel,
                  icon: state.speakerOn
                      ? Icons.volume_up_rounded
                      : Icons.hearing_rounded,
                  inactiveColor: configuration.inactiveControlColor,
                  active: state.speakerOn,
                  theme: theme,
                  onPressed: () => session.setSpeakerphoneOn(!state.speakerOn),
                ),
              ],
            ],
          ),
          if (showDeviceSelector &&
              state.videoInputs.isNotEmpty &&
              session is QriibCameraSelector)
            DropdownButton<String>(
              key: const Key('qriib-prejoin-camera-device'),
              hint: Text(configuration.cameraLabel),
              value: state.selectedVideoInputId,
              items: [
                for (final device in state.videoInputs.entries)
                  DropdownMenuItem(
                      value: device.key,
                      child: Text(device.value.isEmpty
                          ? configuration.cameraLabel
                          : device.value))
              ],
              onChanged: (id) async {
                if (id == null) return;
                try {
                  await (session as QriibCameraSelector).selectVideoInput(id);
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text(configuration.cameraSelectionError)),
                    );
                  }
                }
              },
            ),
          if (showDeviceSelector &&
              (state.canSelectSpecificDevice || state.canToggleSpeakerphone))
            _DeviceSelector(
                session: session,
                state: state,
                theme: theme,
                configuration: configuration),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              key: const Key('qriib-prejoin-join'),
              onPressed: onJoin,
              icon: const Icon(Icons.login_rounded),
              label: Text(configuration.joinButtonText),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.primaryColor,
                foregroundColor:
                    theme.topBarTextStyle.color ?? theme.foregroundColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceSelector extends StatelessWidget {
  const _DeviceSelector({
    required this.session,
    required this.state,
    required this.theme,
    required this.configuration,
  });

  final QriibPreJoinSession session;
  final QriibPreJoinState state;
  final QriibMeetingTheme theme;
  final QriibPreJoinConfiguration configuration;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 10,
        runSpacing: 8,
        children: [
          if (state.canSelectSpecificDevice)
            _DevicePickerChip(
              key: const Key('qriib-prejoin-audio-input'),
              icon: Icons.mic_none_rounded,
              label: state.audioInputs
                      .where((d) => d.id == state.selectedAudioInputId)
                      .firstOrNull
                      ?.label ??
                  configuration.microphoneLabel,
              theme: theme,
              onTap: () => _showPicker(
                context,
                devices: state.audioInputs,
                onSelected: session.selectAudioInput,
              ),
            ),
          if (state.canSelectSpecificDevice)
            _DevicePickerChip(
              key: const Key('qriib-prejoin-audio-output'),
              icon: Icons.volume_up_rounded,
              label: state.audioOutputs
                      .where((d) => d.id == state.selectedAudioOutputId)
                      .firstOrNull
                      ?.label ??
                  configuration.speakerLabel,
              theme: theme,
              onTap: () => _showPicker(
                context,
                devices: state.audioOutputs,
                onSelected: session.selectAudioOutput,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showPicker(
    BuildContext context, {
    required List<QriibAudioDevice> devices,
    required Future<void> Function(QriibAudioDevice) onSelected,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: theme.surfaceColor,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final device in devices)
              ListTile(
                title: Text(
                  device.label,
                  style: TextStyle(color: theme.foregroundColor),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  onSelected(device);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _DevicePickerChip extends StatelessWidget {
  const _DevicePickerChip({
    super.key,
    required this.icon,
    required this.label,
    required this.theme,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final QriibMeetingTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: theme.surfaceColor,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: theme.foregroundColor, size: 16),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(color: theme.foregroundColor, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _PreJoinToggleButton extends StatelessWidget {
  const _PreJoinToggleButton({
    required this.label,
    super.key,
    required this.icon,
    required this.active,
    required this.inactiveColor,
    required this.theme,
    required this.onPressed,
  });

  final IconData icon;
  final bool active;
  final Color inactiveColor;
  final QriibMeetingTheme theme;
  final VoidCallback onPressed;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
      label: label,
      button: true,
      toggled: active,
      child: Material(
        color: active ? theme.activeControlColor : inactiveColor,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 56,
            height: 56,
            child: Icon(icon,
                size: 28,
                color: active
                    ? theme.onActiveControlColor
                    : theme.foregroundColor),
          ),
        ),
      ));
}
