import 'meeting_locale.dart';
import '../http/sdk_version.dart';
import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/widgets.dart';
import 'qriib_meeting_events.dart';
import 'qriib_native_session.dart';
import '../services/qriib_service_connection.dart';

/// Feature presentation switches. Services still enforce authorization.
class QriibMeetingFeatures {
  const QriibMeetingFeatures({
    this.enabled = true,
    this.moderation = true,
    this.externalContent = true,
    this.subtitles = true,
    this.livestream = true,
    this.advancedChat = true,
    this.pictureInPicture = true,
    this.carMode = true,
    this.systemInterruptions = true,
    this.useIOSBroadcastExtension = false,
    this.livestreamEndpoint,
    this.languageCode = 'en',
    this.labels = const {},
    this.joinMuted = false,
    this.joinCameraOff = false,
    this.initialSettings,
    this.persistSettings = true,
    this.onSettingsChanged,
    this.panelBuilder,
    this.onSystemSessionReady,
    this.onSystemSessionChanged,
  });
  final bool enabled,
      moderation,
      externalContent,
      subtitles,
      livestream,
      advancedChat,
      pictureInPicture,
      carMode,
      systemInterruptions,
      useIOSBroadcastExtension,
      joinMuted,
      joinCameraOff;

  /// Trusted HTTPS service root implementing /live-stream/start and /stop.
  final Uri? livestreamEndpoint;
  final String languageCode;
  final void Function(QriibSystemSessionControls)? onSystemSessionReady;
  final void Function(QriibSystemSessionState)? onSystemSessionChanged;

  /// Override any English feature label, including labels in other locales.
  final Map<String, String> labels;

  /// Application-owned persisted settings. No credentials are stored here.
  final Map<String, Object?>? initialSettings;

  /// Persist only UI preferences, never tokens or meeting content.
  final bool persistSettings;
  Future<QriibMeetingFeatures> loadSettings() async {
    if (!enabled || !persistSettings || initialSettings != null) return this;
    Map<String, Object?> settings = {};
    try {
      final prefs = await SharedPreferences.getInstance();
      settings = meetingJson(prefs.getString('qriib_wiisaal.meeting_preferences') ??
          prefs.getString('qriib_wesal.meeting_preferences'));
    } catch (_) {}
    return QriibMeetingFeatures(
        enabled: enabled,
        moderation: moderation,
        externalContent: externalContent,
        subtitles: subtitles,
        livestream: livestream,
        advancedChat: advancedChat,
        pictureInPicture: pictureInPicture,
        carMode: carMode,
        systemInterruptions: systemInterruptions,
        useIOSBroadcastExtension: useIOSBroadcastExtension,
        livestreamEndpoint: livestreamEndpoint,
        languageCode: languageCode,
        labels: labels,
        joinMuted: joinMuted,
        joinCameraOff: joinCameraOff,
        initialSettings: settings,
        persistSettings: persistSettings,
        onSettingsChanged: onSettingsChanged,
        panelBuilder: panelBuilder,
        onSystemSessionReady: onSystemSessionReady,
        onSystemSessionChanged: onSystemSessionChanged);
  }

  final void Function(Map<String, Object?> settings)? onSettingsChanged;

  /// Decorate/replace a feature panel, preserving its controller and default UI.
  final Widget Function(
      BuildContext context,
      String panel,
      QriibMeetingFeatureController controller,
      Widget defaultChild)? panelBuilder;
}

/// Optional capability implemented by SDK-created meeting sessions.
abstract interface class QriibMeetingFeatureServices {
  QriibMeetingFeatureController get features;
  QriibSystemSessionCoordinator get systemSession;
}

Map<String, dynamic> meetingJson(Object? value) {
  try {
    for (var i = 0; i < 2 && value is String; i++) {
      value = jsonDecode(value);
    }
    return value is Map ? Map<String, dynamic>.from(value) : {};
  } catch (_) {
    return {};
  }
}

/// Server-observed participant metadata; unknown roles never grant moderation.
class QriibManagedParticipant {
  QriibManagedParticipant(
      {required this.id,
      required this.name,
      required this.isLocal,
      this.sid = '',
      Map<String, dynamic> metadata = const {}})
      : metadata = Map.unmodifiable(metadata);
  final String id, name, sid;
  final bool isLocal;
  final Map<String, dynamic> metadata;
  String get role => metadata['is_temp_host'] == true
      ? 'host'
      : metadata['role'] is String
          ? metadata['role'] as String
          : 'attendee';
  bool get waiting => metadata['wait_for_approval'] == true;
  bool get hidden => metadata['is_hidden'] == true;
  bool get canReclaimHost => metadata['reclaim_host'] == true;
}

/// Caption text supplied by the meeting service, with language variants.
class QriibCaption {
  QriibCaption(this.speaker, Map<String, String> text, this.isFinal, {this.id})
      : text = Map.unmodifiable(text);
  final String? id;
  final String speaker;
  final Map<String, String> text;
  final bool isFinal;
  String inLanguage(String language) =>
      text[language] ?? text['en'] ?? text.values.firstOrNull ?? '';
}

/// Coordinates server-authoritative moderation, external content and captions.
/// Requests complete when sent/accepted, not when the server state changes.
class QriibMeetingFeatureController extends ChangeNotifier {
  QriibMeetingFeatureController(
      {required this.configuration,
      required this.localUserId,
      required this.roomId,
      required this.roomSid,
      required Stream<QriibMeetingEvent> events,
      required void Function(int, Map<int, Object>) sendCommand,
      required void Function(QriibToolMessageType, String) sendMessage,
      required String? Function() toolToken,
      Dio? http})
      : _sendCommand = sendCommand,
        _sendMessage = sendMessage,
        _toolToken = toolToken,
        _http = http ??
            Dio(BaseOptions(connectTimeout: const Duration(seconds: 15))),
        _ownsHttp = http == null,
        language = configuration.languageCode,
        joinMuted = configuration.joinMuted,
        joinCameraOff = configuration.joinCameraOff {
    final settings = configuration.initialSettings ?? const {};
    language = settings['language'] is String
        ? settings['language'] as String
        : language;
    joinMuted = settings['joinMuted'] is bool
        ? settings['joinMuted'] as bool
        : joinMuted;
    joinCameraOff = settings['joinCameraOff'] is bool
        ? settings['joinCameraOff'] as bool
        : joinCameraOff;
    chatPreviews = settings['chatPreviews'] is bool
        ? settings['chatPreviews'] as bool
        : true;
    joinLeaveNotices = settings['joinLeaveNotices'] is bool
        ? settings['joinLeaveNotices'] as bool
        : true;
    if (!['ar', 'en'].contains(language)) language = 'en';
    _subscription = events.listen(receive);
  }
  final QriibMeetingFeatures configuration;
  final String localUserId, roomId, roomSid;
  final void Function(int, Map<int, Object>) _sendCommand;
  final void Function(QriibToolMessageType, String) _sendMessage;
  final String? Function() _toolToken;
  final Dio _http;
  final bool _ownsHttp;
  final _cancel = CancelToken();
  StreamSubscription<QriibMeetingEvent>? _subscription;
  final Map<String, QriibManagedParticipant> _people = {};
  Map<String, dynamic> _room = {};
  final List<QriibCaption> _captions = [];
  bool _mediaDisconnected = false;
  Future<void> _settingsWrite = Future.value();
  final externalEvents = StreamController<Map<String, dynamic>>.broadcast();
  bool connected = false,
      reconnecting = false,
      carMode = false,
      captionsVisible = false,
      chatPreviews = true,
      joinLeaveNotices = true,
      joinMuted,
      joinCameraOff,
      disposed = false;
  String language;
  bool get isArabic => isArabicMeetingLocale(language);
  QriibCaption? interimCaption;
  List<QriibManagedParticipant> get participants =>
      List.unmodifiable(_people.values);
  List<QriibCaption> get captions => List.unmodifiable(_captions);
  QriibManagedParticipant? get local => _people[localUserId];
  bool get isModerator => ['host', 'moderator'].contains(local?.role);
  bool get canSendCommands =>
      configuration.enabled &&
      !disposed &&
      connected &&
      !reconnecting &&
      !_mediaDisconnected &&
      !waiting &&
      roomId.isNotEmpty &&
      localUserId.isNotEmpty;
  bool get canModerate => canSendCommands && isModerator;
  bool get canReclaimHost => canSendCommands && local?.canReclaimHost == true;
  bool get waiting => local?.waiting ?? false;
  String? get waitingMessage =>
      meetingJson(roomFeatures['waiting_room_features'])['waiting_room_msg']
          ?.toString();
  Map<String, dynamic> get roomFeatures => meetingJson(_room['room_features']);
  List<Map<String, dynamic>> get streams => (_room['stream_list'] is List)
      ? (_room['stream_list'] as List).map(meetingJson).toList()
      : const [];
  Uri? get externalMedia => _external('external_media_player_features', 'url');
  Uri? get externalLink => _external('display_external_link_features', 'link');
  Uri? _external(String key, String urlKey) {
    final value = meetingJson(roomFeatures[key]);
    return value['is_active'] == true ? safeExternalUri(value[urlKey]) : null;
  }

  static const _lockKeys = {
    'mic': 'lock_microphone',
    'webcam': 'lock_webcam',
    'screenShare': 'lock_screen_sharing',
    'chat': 'lock_chat',
    'sendChatMsg': 'lock_chat_send_message',
    'chatFile': 'lock_chat_file_share',
    'privateChat': 'lock_private_chat',
    'raiseHand': 'lock_raise_hand',
    'changeDisplayName': 'lock_change_display_name',
    'recording': 'lock_recording',
    'viewOtherParticipants': 'lock_view_other_participants',
    'viewOtherWebcams': 'lock_view_other_webcams'
  };

  /// Room defaults and individual locks both apply to attendees.
  bool locked(String service) {
    if (!configuration.enabled) return false;
    if (waiting) return true;
    final chat = meetingJson(roomFeatures['chat_features']);
    if (service == 'chat' && chat['allow_chat'] == false) return true;
    if (service == 'chatFile' && chat['allow_file_upload'] == false) {
      return true;
    }
    if (service == 'recording' &&
        meetingJson(roomFeatures['recording_features'])['is_allow'] == false) {
      return true;
    }
    if (isModerator) return false;
    final key = _lockKeys[service];
    if (key == null) return false;
    return meetingJson(local?.metadata['lock_settings'])[key] == true ||
        meetingJson(_room['default_lock_settings'])[key] == true ||
        (service == 'webcam' && roomFeatures['allow_webcams'] == false) ||
        (service == 'screenShare' &&
            roomFeatures['allow_screen_share'] == false) ||
        (service == 'raiseHand' && roomFeatures['allow_raise_hand'] == false) ||
        (service == 'viewOtherParticipants' &&
            roomFeatures['allow_view_other_users_list'] == false) ||
        (service == 'viewOtherWebcams' &&
            roomFeatures['allow_view_other_webcams'] == false);
  }

  bool canManage(QriibManagedParticipant person) =>
      canModerate &&
      person.id != localUserId &&
      person.role != 'host' &&
      (local?.role == 'host' || person.role != 'moderator');

  bool canSetPermissions(String id) => id == 'all'
      ? canModerate
      : _people[id] != null && canManage(_people[id]!);

  /// The server's explicit lock for this target, without optimistic changes.
  bool permissionLocked(String id, String service) {
    final key = _lockKeys[service];
    return key != null &&
        meetingJson(id == 'all'
                ? _room['default_lock_settings']
                : _people[id]?.metadata['lock_settings'])[key] ==
            true;
  }

  /// Seeds metadata captured immediately after media connection.
  void seed(Iterable<QriibMeetingEvent> snapshots) {
    for (final event in snapshots) {
      receive(event);
    }
  }

  void receive(QriibMeetingEvent event) {
    if (disposed) return;
    if (event.channel == QriibEventChannel.renewal) {
      connected = event.name == 'connected' ||
          (connected &&
              !['connecting', 'reconnecting', 'unavailable']
                  .contains(event.name));
      if (event.name == 'disconnected') connected = false;
    }
    if (event.channel == QriibEventChannel.media) {
      if (['RoomConnectedEvent', 'RoomMetadataChangedEvent']
          .contains(event.name)) {
        _room = meetingJson(event.data['metadata']);
      }
      if (event.name == 'RoomReconnectingEvent') reconnecting = true;
      if (['RoomConnectedEvent', 'RoomReconnectedEvent'].contains(event.name)) {
        reconnecting = false;
        _mediaDisconnected = false;
      }
      if (event.name == 'RoomDisconnectedEvent') {
        _mediaDisconnected = true;
        reconnecting = false;
      }
      final p = meetingJson(event.data['participant']);
      final id = p['id'];
      if (id is String) {
        if (event.name == 'ParticipantDisconnectedEvent') {
          _people.remove(id);
        } else {
          _people[id] = QriibManagedParticipant(
              id: id,
              name: p['name'] is String ? p['name'] as String : id,
              isLocal: p['isLocal'] == true,
              sid: p['sid'] is String ? p['sid'] as String : '',
              metadata: meetingJson(p['metadata']));
        }
      }
      if (event.name == 'TranscriptionEvent') {
        final segments = event.data['segments'];
        if (segments is List) {
          for (final item in segments) {
            final segment = meetingJson(item);
            _caption(QriibCaption(
                p['name']?.toString() ?? '',
                {
                  segment['language'] is String &&
                              (segment['language'] as String).isNotEmpty
                          ? segment['language'] as String
                          : 'en':
                      segment['text'] is String ? segment['text'] as String : ''
                },
                segment['isFinal'] == true,
                id: segment['id'] is String &&
                        (segment['id'] as String).isNotEmpty
                    ? '${p['id'] ?? ''}:${segment['id']}'
                    : null));
          }
        }
      }
    }
    if (event is QriibToolMessageEvent) {
      final data = meetingJson(event.message);
      if (event.type == QriibToolMessageType.speechSubtitleText) {
        final result = meetingJson(data['result']);
        _caption(QriibCaption(
            data['from']?.toString() ?? '',
            result.map((k, v) => MapEntry(k, v.toString())),
            data['type'] == 'final'));
      }
      if (event.type == QriibToolMessageType.externalMediaPlayer) {
        externalEvents.add(Map.unmodifiable(data));
      }
    }
    notifyListeners();
  }

  void _caption(QriibCaption caption) {
    if (caption.text.values.every((text) => text.trim().isEmpty)) return;
    final existing = caption.id == null
        ? -1
        : _captions.indexWhere((item) => item.id == caption.id);
    if (caption.isFinal) {
      if (existing < 0) {
        _captions.add(caption);
      } else {
        _captions[existing] = caption;
      }
      if (_captions.length > 500) _captions.removeAt(0);
      if (interimCaption?.id == caption.id) interimCaption = null;
    } else if (existing < 0) {
      interimCaption = caption;
    }
  }

  void _ready({bool admin = false}) {
    if (!canSendCommands || (admin && !isModerator)) {
      throw const QriibServiceException('This action is not available.');
    }
  }

  void _target(String id) {
    _ready(admin: true);
    final person = _people[id];
    if (person == null || !canManage(person)) {
      throw const QriibServiceException('This participant cannot be managed.');
    }
  }

  void mute(String id, {bool muted = true}) {
    if (id == 'all') {
      _ready(admin: true);
    } else {
      _target(id);
    }
    _sendCommand(1, {1: roomSid, 2: roomId, 3: id, 5: muted, 6: localUserId});
  }

  void remove(String id, {bool block = false}) {
    _target(id);
    _sendCommand(
        2, {1: roomSid, 2: roomId, 3: id, 4: 'Removed by moderator', 5: block});
  }

  void approve(String id) {
    _target(id);
    if (_people[id]?.waiting != true) {
      throw const QriibServiceException(
          'Participant is not waiting for admission.');
    }
    _sendCommand(8, {1: roomId, 2: id});
  }

  void rename(String id, String name) {
    if (id == localUserId) {
      _ready();
      if (locked('changeDisplayName')) {
        throw const QriibServiceException('Name is locked.');
      }
    } else {
      _target(id);
    }
    if (name.trim().isEmpty || name.length > 128) {
      throw ArgumentError('Invalid name');
    }
    _sendCommand(12, {1: roomId, 2: name.trim(), 3: id});
  }

  /// Promotes/demotes a presenter through the reference switch-presenter command.
  void setPresenter(String id, bool enabled) {
    _target(id);
    _sendCommand(5, {1: enabled ? 0 : 1, 2: id, 3: roomId, 4: localUserId});
  }

  /// Moderator requests lowering another participant's hand.
  void lowerHand(String id) {
    _target(id);
    _sendCommand(3, {
      1: roomId,
      2: roomSid,
      3: id,
      4: _people[id]!.sid,
      5: 2,
      6: id,
      7: localUserId
    });
  }

  void changeRole(String id, String role) {
    _target(id);
    if (!['moderator', 'presenter', 'attendee'].contains(role) ||
        (role == 'moderator' && local?.role != 'host')) {
      throw const QriibServiceException('Role is not available.');
    }
    _sendCommand(
        11, {1: roomId, 2: id, 3: role, 4: local!.role, 5: localUserId});
  }

  void setLocked(String id, String service, bool value) {
    if (id == 'all') {
      _ready(admin: true);
    } else {
      _target(id);
    }
    if (!const [
      'mic',
      'webcam',
      'screenShare',
      'chat',
      'sendChatMsg',
      'chatFile',
      'privateChat',
      'raiseHand',
      'changeDisplayName',
      'recording',
      'viewOtherParticipants',
      'viewOtherWebcams'
    ].contains(service)) {
      throw ArgumentError('Invalid service');
    }
    _sendCommand(10, {
      1: roomSid,
      2: roomId,
      3: id,
      4: service,
      5: value ? 'lock' : 'unlock',
      6: localUserId
    });
  }

  void reclaimHost() {
    _ready();
    if (local?.canReclaimHost != true) {
      throw const QriibServiceException('Host reclaim unavailable.');
    }
    _sendCommand(3, {1: roomId, 5: 27, 6: 'true', 7: localUserId});
  }

  void endMeeting() {
    _ready(admin: true);
    _sendCommand(4, {1: roomId});
  }

  bool canShareExternal({required bool media}) =>
      canModerate &&
      meetingJson(roomFeatures[media
                  ? 'external_media_player_features'
                  : 'display_external_link_features'])[
              media ? 'allowed_external_media_player' : 'is_allow'] !=
          false;

  void shareExternal(Uri? uri, {required bool media}) {
    _ready(admin: true);
    final policy = meetingJson(roomFeatures[media
        ? 'external_media_player_features'
        : 'display_external_link_features']);
    if (uri != null &&
        policy[media ? 'allowed_external_media_player' : 'is_allow'] == false) {
      throw const QriibServiceException('Sharing is disabled for this room.');
    }
    if (uri != null && safeExternalUri(uri.toString()) == null) {
      throw ArgumentError('A public HTTP(S) URL is required');
    }
    _sendCommand(media ? 6 : 7, {
      1: uri == null ? 1 : 0,
      2: uri?.toString() ?? '',
      4: roomId,
      5: localUserId
    });
  }

  void controlExternal(String action, {double? seconds}) {
    _ready(admin: true);
    if (!['play', 'pause', 'seekTo'].contains(action) ||
        (action == 'seekTo' && seconds == null) ||
        (seconds != null && (!seconds.isFinite || seconds < 0))) {
      throw ArgumentError('Invalid playback action');
    }
    _sendMessage(QriibToolMessageType.externalMediaPlayer,
        jsonEncode({'action': action, if (seconds != null) 'seekTo': seconds}));
  }

  bool get canLivestream =>
      configuration.enabled &&
      configuration.livestream &&
      canModerate &&
      _validLivestreamEndpoint &&
      _toolToken()?.isNotEmpty == true &&
      roomFeatures['allow_rtmp'] != false;

  bool get _validLivestreamEndpoint {
    final endpoint = configuration.livestreamEndpoint;
    return endpoint != null &&
        endpoint.scheme == 'https' &&
        endpoint.host.isNotEmpty &&
        endpoint.userInfo.isEmpty &&
        !endpoint.hasQuery &&
        !endpoint.hasFragment;
  }

  Future<Map<String, dynamic>> startLivestream(List<String> outputs) => _live(
      'start', {'meetingId': roomId, 'outputs': outputs, 'layout': 'speaker'});
  Future<Map<String, dynamic>> stopLivestream(List<String> ids) =>
      _live('stop', {'meetingId': roomId, 'egressIds': ids});
  Future<Map<String, dynamic>> _live(
      String action, Map<String, Object> body) async {
    _ready(admin: true);
    final endpoint = configuration.livestreamEndpoint;
    if (!canLivestream ||
        endpoint == null ||
        endpoint.scheme != 'https' ||
        endpoint.host.isEmpty ||
        endpoint.userInfo.isNotEmpty ||
        endpoint.hasQuery ||
        endpoint.hasFragment) {
      throw const QriibServiceException('Livestream service is unavailable.');
    }
    final values =
        body[action == 'start' ? 'outputs' : 'egressIds'] as List<String>;
    if (values.isEmpty || values.any((v) => v.trim().isEmpty)) {
      throw ArgumentError('Empty targets');
    }
    if (action == 'start' &&
        values.any((v) =>
            !['rtmp', 'rtmps'].contains(Uri.tryParse(v)?.scheme) ||
            Uri.tryParse(v)?.host.isNotEmpty != true)) {
      throw ArgumentError('RTMP(S) output required');
    }
    try {
      final response = await _http.post<Object?>(
          '${endpoint.toString().replaceAll(RegExp(r'/+$'), '')}/live-stream/$action',
          data: body,
          cancelToken: _cancel,
          options: Options(
              sendTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 20),
              followRedirects: false,
              headers: {
                'X-Qriib-SDK': qriibSdkHeader,
                'Authorization': 'Bearer ${_toolToken()}'
              }));
      if (response.statusCode != 202) {
        throw const QriibServiceException('Request not accepted.');
      }
      return meetingJson(response.data);
    } catch (_) {
      throw const QriibServiceException('Livestream request failed.');
    }
  }

  void updateSettings(
      {String? language,
      bool? carMode,
      bool? captionsVisible,
      bool? chatPreviews,
      bool? joinLeaveNotices,
      bool? joinMuted,
      bool? joinCameraOff}) {
    if (disposed) return;
    if (language != null && !['ar', 'en'].contains(language)) {
      throw ArgumentError('Unsupported language');
    }
    this.language = language ?? this.language;
    this.carMode = carMode ?? this.carMode;
    this.captionsVisible = captionsVisible ?? this.captionsVisible;
    this.chatPreviews = chatPreviews ?? this.chatPreviews;
    this.joinLeaveNotices = joinLeaveNotices ?? this.joinLeaveNotices;
    this.joinMuted = joinMuted ?? this.joinMuted;
    this.joinCameraOff = joinCameraOff ?? this.joinCameraOff;
    notifyListeners();
    final settings = <String, Object?>{
      'language': this.language,
      'chatPreviews': this.chatPreviews,
      'joinLeaveNotices': this.joinLeaveNotices,
      'joinMuted': this.joinMuted,
      'joinCameraOff': this.joinCameraOff
    };
    try {
      configuration.onSettingsChanged?.call(Map.unmodifiable(settings));
    } catch (_) {}
    if (configuration.persistSettings) {
      _settingsWrite = _settingsWrite.then((_) => _saveSettings(settings));
    }
  }

  Future<void> _saveSettings(Map<String, Object?> values) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          'qriib_wiisaal.meeting_preferences', jsonEncode(values));
    } catch (_) {}
  }

  @override
  void dispose() {
    if (disposed) return;
    disposed = true;
    unawaited(_subscription?.cancel());
    _cancel.cancel();
    if (_ownsHttp) _http.close(force: true);
    unawaited(externalEvents.close());
    super.dispose();
  }
}

/// Prevents non-web navigation and embedded URL credentials.
Uri? safeExternalUri(Object? value) {
  if (value is! String) return null;
  final uri = Uri.tryParse(value.trim());
  if (uri == null ||
      !['https', 'http'].contains(uri.scheme) ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    return null;
  }
  return uri;
}
