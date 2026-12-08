import 'dart:async';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'qriib_meeting_features.dart';
import 'qriib_meeting_configuration.dart';
import 'qriib_native_session.dart';

import 'meeting_locale.dart';

/// Feature labels can be replaced through QriibMeetingFeatures.labels.
String featureText(QriibMeetingFeatureController c, String text) =>
    meetingText(text, c.language, c.configuration.labels);

Future<void> showQriibMeetingTools(BuildContext context,
    QriibMeetingSession session, QriibMeetingFeatureController controller,
    {String panel = 'Meeting tools', ThemeData? theme}) async {
  final sheetTheme = theme ?? Theme.of(context);
  Widget child = QriibMeetingToolsPanel(
      session: session, controller: controller, panel: panel);
  child = controller.configuration.panelBuilder
          ?.call(context, panel, controller, child) ??
      child;
  await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * .85,
          child: Theme(data: sheetTheme, child: child)));
}

/// Built-in tools, available separately for host-owned navigation.
class QriibMeetingToolsPanel extends StatefulWidget {
  const QriibMeetingToolsPanel(
      {super.key,
      required this.session,
      required this.controller,
      this.panel = 'Meeting tools'});
  final QriibMeetingSession session;
  final QriibMeetingFeatureController controller;
  final String panel;
  @override
  State<QriibMeetingToolsPanel> createState() => _ToolsState();
}

class _ToolsState extends State<QriibMeetingToolsPanel> {
  QriibMeetingFeatureController get c => widget.controller;
  String get title => widget.panel;
  String _search = '';
  bool _busy = false;
  String t(String text) => featureText(c, text);
  Future<bool> _run(FutureOr<void> Function() action,
      {bool notify = true}) async {
    if (_busy || !mounted || c.disposed) return false;
    setState(() => _busy = true);
    var ok = true;
    try {
      await action();
    } catch (_) {
      ok = false;
    }
    if (!mounted) return false;
    setState(() => _busy = false);
    if (!ok || notify) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t(ok
              ? 'Request sent; waiting for server confirmation.'
              : 'Action unavailable or rejected.'))));
    }
    return ok;
  }

  Future<String?> _input(String label, {String initial = ''}) async {
    var text = initial;
    final value = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
                title: Text(t(label)),
                content: TextFormField(
                    initialValue: text,
                    onChanged: (value) => text = value,
                    autofocus: true,
                    onFieldSubmitted: (v) => Navigator.pop(context, v)),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(t('Cancel'))),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, text.trim()),
                      child: Text(t('Confirm')))
                ]));
    return value?.trim().isEmpty == true ? null : value;
  }

  Future<bool> _confirm(String text) async =>
      await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(title: Text(t(text)), actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(t('Cancel'))),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(t('Confirm')))
              ])) ??
      false;
  Future<void> _open(String panel) =>
      showQriibMeetingTools(context, widget.session, c, panel: panel);
  Widget _tile(String label, IconData icon, VoidCallback? onTap,
          {String? subtitle}) =>
      ListTile(
          leading: Icon(icon),
          title: Text(t(label)),
          subtitle: subtitle == null ? null : Text(subtitle),
          onTap: _busy ? null : onTap,
          enabled: onTap != null && !_busy);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: c,
      builder: (context, _) => Directionality(
          textDirection: c.isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: Material(
              child: SafeArea(
                  child: Column(children: [
            ListTile(
                title: Text(
                    t(title.startsWith('Permissions:') ? 'Permissions' : title),
                    style: Theme.of(context).textTheme.titleLarge),
                trailing: IconButton(
                    tooltip: t('Close'),
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context))),
            if (_busy) const LinearProgressIndicator(),
            Expanded(
                child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: _body())),
          ])))));

  List<Widget> _body() {
    if (!c.configuration.enabled) {
      return [ListTile(title: Text(t('Service unavailable')))];
    }
    if (title == 'Participants' || title == 'Waiting room') return _people();
    if (title == 'Settings') return _settings();
    if (title == 'Subtitles') {
      return [
        SwitchListTile(
            title: Text(t('Show captions')),
            value: c.captionsVisible,
            onChanged: (v) => c.updateSettings(captionsVisible: v)),
        for (final caption in c.captions.reversed)
          ListTile(
              title: Text(caption.inLanguage(c.language)),
              subtitle: Text(caption.speaker)),
        if (c.captions.isEmpty) ListTile(title: Text(t('No items yet'))),
      ];
    }
    if (title == 'Livestream') {
      return [
        _tile(
            'Start',
            Icons.live_tv,
            c.canLivestream
                ? () async {
                    final value = await _input('RTMP output URL');
                    if (value != null) {
                      await _run(() async {
                        await c.startLivestream([value]);
                      });
                    }
                  }
                : null,
            subtitle: c.canLivestream ? null : t('Service unavailable')),
        for (final stream in c.streams)
          ListTile(
              title: Text(stream['type']?.toString() ?? 'RTMP'),
              subtitle: Text(
                  '${stream['egress_id'] ?? ''} • ${stream['status'] ?? ''}'),
              trailing: IconButton(
                  tooltip: t('Stop'),
                  icon: const Icon(Icons.stop),
                  onPressed:
                      !_busy && c.canLivestream && stream['egress_id'] is String
                          ? () async {
                              if (await _confirm('Stop')) {
                                await _run(() async {
                                  await c.stopLivestream(
                                      [stream['egress_id'] as String]);
                                });
                              }
                            }
                          : null)),
        if (c.streams.isEmpty) ListTile(title: Text(t('No items yet'))),
      ];
    }
    if (title.startsWith('Permissions:')) return _locks(title.substring(12));
    final config = c.configuration;
    return [
      if (config.moderation) ...[
        _tile('Participants', Icons.people, () => _open('Participants')),
        if (c.isModerator)
          _tile('Waiting room', Icons.hourglass_empty,
              () => _open('Waiting room'),
              subtitle: '${c.participants.where((p) => p.waiting).length}'),
        if (c.isModerator)
          _tile('Permissions', Icons.admin_panel_settings,
              () => _open('Permissions:all')),
        if (c.local?.canReclaimHost == true)
          _tile('Reclaim host', Icons.verified_user,
              c.canReclaimHost ? () => _run(c.reclaimHost) : null),
      ],
      if (config.externalContent) ...[
        for (final media in [true, false])
          _tile(
              media ? 'Share video' : 'Share link',
              media ? Icons.ondemand_video : Icons.link,
              c.canShareExternal(media: media)
                  ? () async {
                      final value =
                          await _input(media ? 'Share video' : 'Share link');
                      if (value == null) return;
                      await _run(() {
                        final uri = safeExternalUri(value);
                        if (uri == null) throw ArgumentError('Invalid URL');
                        c.shareExternal(uri, media: media);
                      });
                    }
                  : null),
        if (c.isModerator && c.externalMedia != null)
          _tile(
              'Stop',
              Icons.stop,
              c.canModerate
                  ? () => _run(() => c.shareExternal(null, media: true))
                  : null),
        if (c.isModerator && c.externalLink != null)
          _tile(
              'Stop',
              Icons.link_off,
              c.canModerate
                  ? () => _run(() => c.shareExternal(null, media: false))
                  : null),
      ],
      if (config.livestream)
        _tile('Livestream', Icons.live_tv, () => _open('Livestream')),
      if (config.subtitles)
        _tile('Subtitles', Icons.closed_caption, () => _open('Subtitles')),
      if (config.carMode)
        _tile('Car mode', Icons.directions_car, () async {
          final changed = await _run(() async {
            if (!c.carMode) await widget.session.setCameraEnabled(false);
            c.updateSettings(carMode: !c.carMode);
          }, notify: false);
          if (changed &&
              mounted &&
              ModalRoute.of(context) is ModalBottomSheetRoute) {
            Navigator.pop(context);
          }
        }),
      if (config.pictureInPicture && QriibNativeSession.supportsPip)
        _tile('Picture in picture', Icons.picture_in_picture, () async {
          final messenger = ScaffoldMessenger.of(context);
          final message = t('Action unavailable or rejected.');
          final route = ModalRoute.of(context);
          if (route is ModalBottomSheetRoute) {
            Navigator.pop(context);
            await route.completed;
          }
          try {
            await QriibNativeSession.enterPictureInPicture();
          } catch (_) {
            if (messenger.mounted) {
              messenger.showSnackBar(SnackBar(content: Text(message)));
            }
          }
        }),
      _tile('Settings', Icons.settings, () => _open('Settings')),
      if (config.moderation && c.isModerator)
        _tile(
            'End meeting for everyone',
            Icons.call_end,
            c.canModerate
                ? () async {
                    if (await _confirm('End meeting for everyone')) {
                      await _run(c.endMeeting);
                    }
                  }
                : null),
    ];
  }

  List<Widget> _settings() => [
        DropdownButtonFormField<String>(
            // Retain compatibility with Flutter 3.29.
            // ignore: deprecated_member_use
            value: c.language,
            decoration: InputDecoration(labelText: t('Language')),
            items: const [
              DropdownMenuItem(value: 'en', child: Text('English')),
              DropdownMenuItem(value: 'ar', child: Text('العربية'))
            ],
            onChanged: (v) {
              if (v != null) c.updateSettings(language: v);
            }),
        SwitchListTile(
            title: Text(t('Chat previews')),
            value: c.chatPreviews,
            onChanged: (v) => c.updateSettings(chatPreviews: v)),
        SwitchListTile(
            title: Text(t('Join/leave notices')),
            value: c.joinLeaveNotices,
            onChanged: (v) => c.updateSettings(joinLeaveNotices: v)),
        SwitchListTile(
            title: Text(t('Join muted next time')),
            value: c.joinMuted,
            onChanged: (v) => c.updateSettings(joinMuted: v)),
        SwitchListTile(
            title: Text(t('Join with camera off next time')),
            value: c.joinCameraOff,
            onChanged: (v) => c.updateSettings(joinCameraOff: v)),
      ];
  List<Widget> _people() {
    if (title == 'Waiting room' && !c.isModerator) {
      return [ListTile(title: Text(t('Service unavailable')))];
    }
    final people = c.participants.where((p) =>
        (title != 'Waiting room' || p.waiting) &&
        !p.hidden &&
        (!c.locked('viewOtherParticipants') || p.isLocal) &&
        p.name.toLowerCase().contains(_search.toLowerCase()));
    return [
      TextField(
          decoration: InputDecoration(
              labelText: t('Search'), prefixIcon: const Icon(Icons.search)),
          onChanged: (v) => setState(() => _search = v)),
      if (c.isModerator && title == 'Participants')
        _tile('Mute all', Icons.mic_off,
            c.canModerate ? () => _run(() => c.mute('all')) : null),
      for (final p in people)
        ExpansionTile(
            title: Text(p.name),
            subtitle: Text(t(p.role)),
            children: [
              if (c.canManage(p)) ...[
                if (p.waiting)
                  _tile('Approve', Icons.check,
                      () => _run(() => c.approve(p.id))),
                _tile('Mute', Icons.mic_off, () => _run(() => c.mute(p.id))),
                if (p.metadata['raised_hand'] == true)
                  _tile('Lower hand', Icons.back_hand,
                      () => _run(() => c.lowerHand(p.id))),
                _tile(
                    p.role == 'presenter'
                        ? 'Remove presenter'
                        : 'Make presenter',
                    Icons.present_to_all,
                    () => _run(
                        () => c.setPresenter(p.id, p.role != 'presenter'))),
                _tile('Permissions', Icons.lock,
                    () => _open('Permissions:${p.id}')),
                for (final role in [
                  'attendee',
                  'presenter',
                  if (c.local?.role == 'host') 'moderator'
                ])
                  _tile(role, Icons.person,
                      () => _run(() => c.changeRole(p.id, role))),
                for (final block in [false, true])
                  _tile(
                      block
                          ? 'Block'
                          : p.waiting
                              ? 'Reject'
                              : 'Remove',
                      Icons.person_remove, () async {
                    if (await _confirm(block ? 'Block' : 'Remove')) {
                      await _run(() => c.remove(p.id, block: block));
                    }
                  }),
              ],
              if (c.canManage(p) ||
                  p.isLocal &&
                      c.canSendCommands &&
                      !c.locked('changeDisplayName'))
                _tile('Rename', Icons.edit, () async {
                  final value = await _input('Enter name', initial: p.name);
                  if (value != null) await _run(() => c.rename(p.id, value));
                }),
            ]),
      if (people.isEmpty) ListTile(title: Text(t('No items yet'))),
    ];
  }

  List<Widget> _locks(String target) => [
        for (final entry in const {
          'mic': 'Microphone',
          'webcam': 'Camera',
          'screenShare': 'Screen sharing',
          'chat': 'Chat',
          'sendChatMsg': 'Send messages',
          'chatFile': 'Files',
          'privateChat': 'Private chat',
          'raiseHand': 'Raise hand',
          'changeDisplayName': 'Rename',
          'recording': 'Recording',
          'viewOtherParticipants': 'View participants',
          'viewOtherWebcams': 'View webcams'
        }.entries)
          ListTile(
              title: Text(t(entry.value)),
              subtitle: Text(t(c.permissionLocked(target, entry.key)
                  ? 'Locked'
                  : 'Unlocked')),
              trailing: Wrap(children: [
                IconButton(
                    tooltip: t('Lock'),
                    icon: const Icon(Icons.lock),
                    onPressed: _busy || !c.canSetPermissions(target)
                        ? null
                        : () =>
                            _run(() => c.setLocked(target, entry.key, true))),
                IconButton(
                    tooltip: t('Unlock'),
                    icon: const Icon(Icons.lock_open),
                    onPressed: _busy || !c.canSetPermissions(target)
                        ? null
                        : () =>
                            _run(() => c.setLocked(target, entry.key, false))),
              ])),
      ];
}

/// Stage additions driven only by observed service state.
class QriibFeatureStage extends StatelessWidget {
  const QriibFeatureStage(
      {super.key,
      required this.controller,
      required this.session,
      this.insets = EdgeInsets.zero,
      this.onLeave,
      required this.child});
  final QriibMeetingFeatureController controller;
  final QriibMeetingSession session;
  final Widget child;
  final EdgeInsets insets;
  final Future<void> Function()? onLeave;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: Listenable.merge([
        controller,
        if (session is QriibMeetingFeatureServices)
          (session as QriibMeetingFeatureServices).systemSession
      ]),
      builder: (context, _) {
        final c = controller;
        if (!c.configuration.enabled) return child;
        if (c.waiting) {
          return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.hourglass_empty, size: 64),
            const SizedBox(height: 20),
            Text(featureText(c, 'Waiting for admission')),
            if (c.waitingMessage?.isNotEmpty == true)
              Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(c.waitingMessage!, textAlign: TextAlign.center))
          ]));
        }
        final system = session is QriibMeetingFeatureServices
            ? (session as QriibMeetingFeatureServices).systemSession
            : null;
        if (system?.held == true) {
          return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(featureText(c, 'Meeting on hold')),
            FilledButton(
                onPressed: () async {
                  try {
                    await system!.setHeld(false);
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(featureText(
                              c, 'Action unavailable or rejected.'))));
                    }
                  }
                },
                child: Text(featureText(c, 'Resume meeting')))
          ]));
        }
        final caption = c.interimCaption ?? c.captions.lastOrNull;
        return Stack(fit: StackFit.expand, children: [
          if (c.carMode)
            Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.directions_car, size: 80),
              Text(featureText(c, 'Audio only')),
              const SizedBox(height: 24),
              ValueListenableBuilder<QriibMeetingState>(
                  valueListenable: session.state,
                  builder: (context, state, _) => Wrap(spacing: 24, children: [
                        IconButton.filled(
                            iconSize: 56,
                            padding: const EdgeInsets.all(24),
                            tooltip: featureText(
                                c, state.microphoneEnabled ? 'Mute' : 'Unmute'),
                            onPressed: c.locked('mic')
                                ? null
                                : () async {
                                    try {
                                      await session.setMicrophoneEnabled(
                                          !state.microphoneEnabled);
                                    } catch (_) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(SnackBar(
                                                content: Text(featureText(c,
                                                    'Action unavailable or rejected.'))));
                                      }
                                    }
                                  },
                            icon: Icon(state.microphoneEnabled
                                ? Icons.mic
                                : Icons.mic_off)),
                        IconButton.filled(
                            iconSize: 56,
                            padding: const EdgeInsets.all(24),
                            style: IconButton.styleFrom(
                                backgroundColor: Colors.red),
                            tooltip: featureText(c, 'Leave'),
                            onPressed: () async {
                              if (onLeave != null) {
                                await onLeave!();
                              } else {
                                await session.leave();
                              }
                            },
                            icon: const Icon(Icons.call_end)),
                      ])),
              TextButton(
                  onPressed: () => c.updateSettings(carMode: false),
                  child: Text(featureText(c, 'Exit car mode'))),
            ]))
          else
            child,
          if (!c.carMode &&
              c.configuration.externalContent &&
              (c.externalMedia ?? c.externalLink) != null)
            Padding(
                padding: insets,
                child: QriibExternalContent(
                    key: ValueKey('${c.externalMedia ?? c.externalLink}'),
                    controller: c,
                    uri: (c.externalMedia ?? c.externalLink)!,
                    media: c.externalMedia != null)),
          if (c.reconnecting)
            Align(
                alignment: Alignment.topCenter,
                child: Padding(
                    padding: EdgeInsets.only(top: insets.top),
                    child: Card(
                        child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                                featureText(c, 'Connection recovering…')))))),
          if (c.configuration.subtitles && c.captionsVisible && caption != null)
            Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                    padding: EdgeInsets.only(bottom: insets.bottom),
                    child: Card(
                        color: Colors.black87,
                        child: InkWell(
                            onTap: () => showQriibMeetingTools(
                                context, session, c, panel: 'Subtitles'),
                            child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text(
                                    '${caption.speaker}: ${caption.inLanguage(c.language)}',
                                    style: const TextStyle(
                                        color: Colors.white))))))),
        ]);
      });
}

/// Shared web links and synchronized video/YouTube playback.
class QriibExternalContent extends StatefulWidget {
  const QriibExternalContent(
      {super.key,
      required this.controller,
      required this.uri,
      required this.media});
  final QriibMeetingFeatureController controller;
  final Uri uri;
  final bool media;
  @override
  State<QriibExternalContent> createState() => _ExternalState();
}

class _ExternalState extends State<QriibExternalContent> {
  VideoPlayerController? _video;
  YoutubePlayerController? _youtube;
  WebViewController? _web;
  StreamSubscription<Map<String, dynamic>>? _events;
  bool _failed = false, _hidden = false;
  Map<String, dynamic> _pending = {};
  @override
  void initState() {
    super.initState();
    if (widget.media) {
      final host = widget.uri.host.toLowerCase();
      final id = ['youtube.com', 'www.youtube.com', 'm.youtube.com', 'youtu.be']
              .contains(host)
          ? YoutubePlayer.convertUrlToId(widget.uri.toString())
          : null;
      if (id != null) {
        _youtube = YoutubePlayerController(
            initialVideoId: id,
            flags:
                const YoutubePlayerFlags(autoPlay: false, hideControls: true));
        _youtube!.addListener(_changed);
      } else {
        _video = VideoPlayerController.networkUrl(widget.uri);
        _video!.addListener(_changed);
        unawaited(_video!.initialize().catchError((Object _) {
          if (mounted) setState(() => _failed = true);
        }));
      }
      _events = widget.controller.externalEvents.stream.listen((event) {
        unawaited(_apply(event).catchError((Object _) {}));
      });
    } else {
      _web = WebViewController();
      unawaited(_loadWeb().catchError((Object _) {
        if (mounted) setState(() => _failed = true);
      }));
    }
  }

  Future<void> _loadWeb() async {
    await _web!.setJavaScriptMode(JavaScriptMode.unrestricted);
    await _web!.setNavigationDelegate(NavigationDelegate(
        onWebResourceError: (error) {
          if (mounted && error.isForMainFrame != false) {
            setState(() => _failed = true);
          }
        },
        onNavigationRequest: (request) => safeExternalUri(request.url) == null
            ? NavigationDecision.prevent
            : NavigationDecision.navigate));
    if (mounted) await _web!.loadRequest(widget.uri);
  }

  bool get _ready =>
      _video?.value.isInitialized == true || _youtube?.value.isReady == true;
  void _changed() {
    if (!mounted) return;
    setState(() {
      if (_video?.value.hasError == true || _youtube?.value.hasError == true) {
        _failed = true;
      }
    });
    if (_ready && _pending.isNotEmpty) {
      final pending = _pending;
      _pending = {};
      unawaited(_apply(pending).catchError((Object _) {}));
    }
  }

  Future<void> _apply(Map<String, dynamic> data) async {
    if (!_ready) {
      if (data.containsKey('seekTo')) _pending['seekTo'] = data['seekTo'];
      if (['play', 'pause'].contains(data['action'])) {
        _pending['action'] = data['action'];
      }
      return;
    }
    final rawSeconds = data['seekTo'];
    final seconds =
        rawSeconds is num ? rawSeconds : double.tryParse('$rawSeconds');
    if (seconds != null && seconds.isFinite && seconds >= 0) {
      final position = Duration(milliseconds: (seconds * 1000).round());
      await _video?.seekTo(position);
      _youtube?.seekTo(position);
    }
    if (data['action'] == 'play') {
      await _video?.play();
      _youtube?.play();
    }
    if (data['action'] == 'pause') {
      await _video?.pause();
      _youtube?.pause();
    }
  }

  Future<void> _command(String action, {double? seconds}) async {
    try {
      widget.controller.controlExternal(action, seconds: seconds);
      await _apply({'action': action, if (seconds != null) 'seekTo': seconds});
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(featureText(
                widget.controller, 'Playback action unavailable.'))));
      }
    }
  }

  @override
  void dispose() {
    unawaited(_events?.cancel());
    _video?.removeListener(_changed);
    unawaited(_video?.dispose());
    _youtube?.removeListener(_changed);
    _youtube?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hidden) {
      return Align(
          alignment: Alignment.topRight,
          child: IconButton.filled(
              tooltip: featureText(widget.controller, 'Open shared content'),
              icon: const Icon(Icons.open_in_full),
              onPressed: () => setState(() => _hidden = false)));
    }
    final position =
        _video?.value.position ?? _youtube?.value.position ?? Duration.zero;
    final duration =
        _video?.value.duration ?? _youtube?.metadata.duration ?? Duration.zero;
    final playing =
        _video?.value.isPlaying ?? _youtube?.value.isPlaying ?? false;
    return Material(
        color: Colors.black,
        child: Column(children: [
          Row(children: [
            if (_web != null) ...[
              IconButton(
                  onPressed: () async {
                    if (await _web!.canGoBack()) await _web!.goBack();
                  },
                  icon: const Icon(Icons.arrow_back)),
              IconButton(
                  onPressed: () => _web!.reload(),
                  icon: const Icon(Icons.refresh)),
            ],
            Expanded(
                child: Text(widget.uri.host,
                    style: const TextStyle(color: Colors.white))),
            IconButton(
                tooltip: featureText(widget.controller, 'Hide shared content'),
                onPressed: () => setState(() => _hidden = true),
                icon: const Icon(Icons.close)),
          ]),
          Expanded(
              child: _failed
                  ? Center(
                      child: Text(featureText(
                          widget.controller, 'Unable to load shared content.')))
                  : _web != null
                      ? WebViewWidget(controller: _web!)
                      : _youtube != null
                          ? IgnorePointer(
                              ignoring: !widget.controller.isModerator,
                              child: YoutubePlayer(controller: _youtube!))
                          : _video?.value.isInitialized == true
                              ? Center(
                                  child: AspectRatio(
                                      aspectRatio: _video!.value.aspectRatio,
                                      child: VideoPlayer(_video!)))
                              : const Center(
                                  child: CircularProgressIndicator())),
          if (widget.media && widget.controller.isModerator)
            Row(children: [
              IconButton(
                  onPressed: _ready && !_failed && widget.controller.canModerate
                      ? () => _command(playing ? 'pause' : 'play',
                          seconds: position.inMilliseconds / 1000)
                      : null,
                  icon: Icon(playing ? Icons.pause : Icons.play_arrow)),
              Expanded(
                  child: Slider(
                      value: position.inMilliseconds
                          .toDouble()
                          .clamp(0, duration.inMilliseconds.toDouble()),
                      max: duration.inMilliseconds > 0
                          ? duration.inMilliseconds.toDouble()
                          : 1,
                      onChanged:
                          _ready && !_failed && widget.controller.canModerate
                              ? (value) {}
                              : null,
                      onChangeEnd: (value) =>
                          _command('seekTo', seconds: value / 1000))),
            ]),
        ]));
  }
}
