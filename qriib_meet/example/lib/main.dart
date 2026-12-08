import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

import 'demo_sessions.dart';
import 'final_link_inspector.dart';

// Optional compile-time defaults. Every value can also be typed in the app.
const _apiKey = String.fromEnvironment('QRIIB_API_KEY');
const _secretKey = String.fromEnvironment('QRIIB_SECRET_KEY');
const _projectId = String.fromEnvironment('QRIIB_PROJECT_ID');
const _finalLink = String.fromEnvironment('QRIIB_FINAL_LINK');
const _baseUrl = String.fromEnvironment(
  'QRIIB_BASE_URL',
  defaultValue: 'https://api.qriib.dev/api/v4',
);

final _navigatorKey = GlobalKey<NavigatorState>();

void main() => runApp(const QriibMeetExampleApp());

class QriibMeetExampleApp extends StatelessWidget {
  const QriibMeetExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Qriib Wiisaal Playground',
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6750A4)),
        useMaterial3: true,
      ),
      home: const PlaygroundPage(),
    );
  }
}

enum _ThemePreset { qriibDefault, ocean, sunset }

class _LogEntry {
  _LogEntry(this.title, this.body, {this.isError = false})
      : time = DateTime.now();

  final String title;
  final String body;
  final bool isError;
  final DateTime time;
}

/// One page that exercises every public API of `qriib_wiisaal`.
class PlaygroundPage extends StatefulWidget {
  const PlaygroundPage({super.key});

  @override
  State<PlaygroundPage> createState() => _PlaygroundPageState();
}

class _PlaygroundPageState extends State<PlaygroundPage> {
  // --- client ----------------------------------------------------------
  final _apiKeyCtrl = TextEditingController(text: _apiKey);
  final _secretKeyCtrl = TextEditingController(text: _secretKey);
  final _orgApiKeyCtrl = TextEditingController();
  final _orgSecretKeyCtrl = TextEditingController();
  final _baseUrlCtrl = TextEditingController(text: _baseUrl);
  bool _networkLogging = false;
  QriibMeetClient? _client;

  // --- rooms -----------------------------------------------------------
  final _projectIdCtrl = TextEditingController(text: _projectId);
  final _clientRoomIdCtrl = TextEditingController(text: newClientRoomId());
  final _roomIdCtrl = TextEditingController();
  final _roomTitleCtrl = TextEditingController(text: 'Playground room');
  final _welcomeCtrl = TextEditingController(text: 'Welcome to the demo!');
  final _durationCtrl = TextEditingController();
  final _nameCtrl = TextEditingController(text: 'Tester');
  final _moderatorIdCtrl = TextEditingController();
  final _maxParticipantsCtrl = TextEditingController(text: '10');
  final _emptyTimeoutCtrl = TextEditingController(text: '300');
  final _startAtCtrl = TextEditingController(
    text: DateTime.now()
        .toUtc()
        .add(const Duration(minutes: 10))
        .toIso8601String(),
  );
  final _roleCtrl = TextEditingController(text: 'attendee');
  bool _isAdmin = false;
  bool _isHidden = false;
  QriibInvitationRole _invitationRole = QriibInvitationRole.attendee;
  final _pastRoomIdsCtrl = TextEditingController();
  final _pastFromCtrl = TextEditingController(text: '0');
  final _pastLimitCtrl = TextEditingController(text: '10');
  QriibPastRoomsOrder _pastOrder = QriibPastRoomsOrder.desc;
  bool _busy = false;

  // --- helpers ---------------------------------------------------------
  final _responseJsonCtrl = TextEditingController(
    text: '{"data": {"final_link": "https://meet.example/?token=abc"}}',
  );

  // --- recordings ------------------------------------------------------
  final _recRoomIdCtrl = TextEditingController();
  final _recToolTokenCtrl = TextEditingController();
  QriibRecordingLayout _recLayout = QriibRecordingLayout.speaker;

  // --- meeting ---------------------------------------------------------
  final _finalLinkCtrl = TextEditingController(text: _finalLink);
  final _meetingTitleCtrl = TextEditingController(text: 'Playground meeting');
  final _userImageCtrl = TextEditingController();
  final _toolEndpointCtrl = TextEditingController();
  final _chatEndpointCtrl = TextEditingController();
  final _chatTokenCtrl = TextEditingController();
  final _pollEndpointCtrl = TextEditingController();
  final _pollTokenCtrl = TextEditingController();
  _ThemePreset _themePreset = _ThemePreset.qriibDefault;
  bool _showTopBar = true;
  bool _showParticipantNames = true;
  bool _showCameraControl = true;
  bool _showMicrophoneControl = true;
  bool _showScreenShareControl = true;
  bool _showRecordingControl = true;
  bool _showSwitchCameraControl = true;
  bool _showAudioDeviceControl = true;
  bool _showLeaveControl = true;
  bool _showParticipantsList = true;
  bool _showViewModeToggle = true;
  bool _showControlLabels = false;
  bool _compactMeetingUi = false;
  bool _showRaiseHandControl = true;
  bool _showMeetingTimer = true;
  bool _confirmLeave = true;
  bool _enableViewModeSwipe = true;
  bool _videoAvailable = true;
  QriibMeetingViewMode _initialViewMode = QriibMeetingViewMode.speaker;
  int? _autoHideSeconds = 5;
  bool _preJoinEnabled = false;
  bool _preJoinShowDeviceSelector = true;
  bool _customPreJoinBuilder = false;
  bool _customParticipantBuilder = false;
  bool _customTopBarBuilder = false;
  bool _customControlsBuilder = false;
  bool _customLeaveCallback = false;
  bool _demoRecordingAvailable = true;

  final List<_LogEntry> _log = [];

  @override
  void dispose() {
    _client?.close();
    for (final controller in [
      _apiKeyCtrl,
      _secretKeyCtrl,
      _orgApiKeyCtrl,
      _orgSecretKeyCtrl,
      _baseUrlCtrl,
      _projectIdCtrl,
      _clientRoomIdCtrl,
      _roomIdCtrl,
      _roomTitleCtrl,
      _welcomeCtrl,
      _durationCtrl,
      _nameCtrl,
      _moderatorIdCtrl,
      _maxParticipantsCtrl,
      _emptyTimeoutCtrl,
      _startAtCtrl,
      _roleCtrl,
      _pastRoomIdsCtrl,
      _pastFromCtrl,
      _pastLimitCtrl,
      _responseJsonCtrl,
      _recRoomIdCtrl,
      _recToolTokenCtrl,
      _finalLinkCtrl,
      _meetingTitleCtrl,
      _userImageCtrl,
      _toolEndpointCtrl,
      _chatEndpointCtrl,
      _chatTokenCtrl,
      _pollEndpointCtrl,
      _pollTokenCtrl,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  // ======================================================================
  // Logging
  // ======================================================================

  void _addLog(String title, Object? body, {bool isError = false}) {
    if (!mounted) return;
    // Session callbacks can fire while a route is being disposed; defer the
    // rebuild until the current frame is done.
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      scheduler.addPostFrameCallback(
        (_) => _addLog(title, body, isError: isError),
      );
      return;
    }
    setState(() {
      _log.insert(0, _LogEntry(title, _pretty(body), isError: isError));
      if (_log.length > 100) _log.removeLast();
    });
  }

  /// Short-lived tokens and links are masked before they reach the log.
  static const _sensitiveKeys = {
    'final_link',
    'token',
    'tool_token',
    'livkit_token',
    'chat_token',
    'poll_token',
  };

  Object? _redact(Object? value) {
    if (value is Map) {
      return {
        for (final entry in value.entries)
          entry.key.toString():
              _sensitiveKeys.contains(entry.key) && entry.value is String
                  ? '<redacted ${(entry.value as String).length} chars>'
                  : _redact(entry.value),
      };
    }
    if (value is List) return value.map(_redact).toList();
    return value;
  }

  String _pretty(Object? value) {
    if (value == null) return '';
    if (value is String) return value;
    try {
      return const JsonEncoder.withIndent('  ').convert(_redact(value));
    } catch (_) {
      return value.toString();
    }
  }

  void _logError(String title, Object error) {
    final body = switch (error) {
      QriibApiException(:final message, :final statusCode, :final response) =>
        '${error.runtimeType}\nmessage: $message\nstatusCode: $statusCode'
            '${response == null ? '' : '\nresponse: ${_pretty(response)}'}',
      QriibMeetException(:final message) => '${error.runtimeType}\n$message',
      _ => '${error.runtimeType}\n$error',
    };
    _addLog(title, body, isError: true);
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ======================================================================
  // Client
  // ======================================================================

  void _createClient() {
    _client?.close();
    _client = null;
    final baseUrl = _baseUrlCtrl.text.trim();
    try {
      final hasOrg = _orgApiKeyCtrl.text.trim().isNotEmpty &&
          _orgSecretKeyCtrl.text.trim().isNotEmpty;
      final hasProject = _apiKeyCtrl.text.trim().isNotEmpty &&
          _secretKeyCtrl.text.trim().isNotEmpty;
      if (hasOrg) {
        _client = QriibMeetClient.withCredentials(
          organization: QriibOrganizationCredentials(
            apiKey: _orgApiKeyCtrl.text.trim(),
            secretKey: _orgSecretKeyCtrl.text.trim(),
          ),
          project: hasProject
              ? QriibProjectCredentials(
                  apiKey: _apiKeyCtrl.text.trim(),
                  secretKey: _secretKeyCtrl.text.trim(),
                )
              : null,
          baseUrl: baseUrl.isEmpty ? null : baseUrl,
          enableNetworkLogging: _networkLogging,
        );
        _addLog('QriibMeetClient.withCredentials', 'Client created.');
      } else {
        _client = QriibMeetClient.withProjectCredentials(
          apiKey: _apiKeyCtrl.text.trim(),
          secretKey: _secretKeyCtrl.text.trim(),
          baseUrl: baseUrl.isEmpty ? null : baseUrl,
          enableNetworkLogging: _networkLogging,
        );
        _addLog('QriibMeetClient.withProjectCredentials', 'Client created.');
      }
    } catch (error) {
      _logError('Create client', error);
    }
    setState(() {});
  }

  void _closeClient() {
    _client?.close();
    setState(() => _client = null);
    _addLog('QriibMeetClient.close()', 'Client closed.');
  }

  // ======================================================================
  // Rooms
  // ======================================================================

  Object? _numberOrNull(TextEditingController controller) {
    final text = controller.text.trim();
    if (text.isEmpty) return null;
    return int.tryParse(text) ?? text;
  }

  String? _textOrNull(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  QriibRoomMetadata get _metadata => QriibRoomMetadata(
        roomTitle: _roomTitleCtrl.text.trim(),
        welcomeMessage: _textOrNull(_welcomeCtrl),
        roomDuration: int.tryParse(_durationCtrl.text.trim()),
      );

  QriibUserInfo get _userInfo => QriibUserInfo(
        name: _nameCtrl.text.trim(),
        role: _textOrNull(_roleCtrl),
        isAdmin: _isAdmin,
        isHidden: _isHidden,
      );

  /// Runs a room API call, logs the result, and harvests `final_link` and a
  /// room id from the response so follow-up calls are one tap away.
  Future<void> _run(
    String title,
    Future<Map<String, dynamic>> Function(QriibRooms rooms) call, {
    bool rotateClientRoomId = false,
  }) async {
    final client = _client;
    if (client == null) {
      _snack('Create a client first.');
      return;
    }
    setState(() => _busy = true);
    try {
      final response = await call(client.rooms);
      _addLog(title, response);
      final link = finalLinkFromResponse(response);
      final roomId = _roomIdFrom(response);
      setState(() {
        if (link != null) _finalLinkCtrl.text = link;
        if (roomId != null) {
          _roomIdCtrl.text = roomId;
          _recRoomIdCtrl.text = roomId;
        }
        if (rotateClientRoomId) _clientRoomIdCtrl.text = newClientRoomId();
      });
      if (link != null) {
        _snack('final_link received - ready to join.');
        _inspectFinalLink();
      }
    } catch (error) {
      _logError(title, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _roomIdFrom(Map<String, dynamic> response) {
    final data = response['data'] is Map ? response['data'] as Map : response;
    for (final candidate in [
      data['room_id'],
      data['id'],
      if (data['room'] is Map) (data['room'] as Map)['id'],
      if (data['room'] is Map) (data['room'] as Map)['room_id'],
    ]) {
      if (candidate is String && candidate.isNotEmpty) return candidate;
    }
    return null;
  }

  bool _requireRoomId() {
    if (_roomIdCtrl.text.trim().isNotEmpty) return true;
    _snack('Enter a room ID first.');
    return false;
  }

  Future<void> _confirmEndRoom() async {
    if (!_requireRoomId()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End room?'),
        content:
            Text('This ends room ${_roomIdCtrl.text.trim()} for everyone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('End room'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run('rooms.endRoom', (r) => r.endRoom(_roomIdCtrl.text.trim()));
  }

  // ======================================================================
  // Helpers
  // ======================================================================

  void _testFinalLinkFromResponse() {
    try {
      final decoded = jsonDecode(_responseJsonCtrl.text);
      if (decoded is! Map) {
        throw const FormatException('Expected a JSON object');
      }
      final link = finalLinkFromResponse(Map<String, dynamic>.from(decoded));
      _addLog(
        'finalLinkFromResponse',
        link == null
            ? 'null (no usable final_link)'
            : 'Found a final_link (${link.length} chars).',
      );
    } catch (error) {
      _logError('finalLinkFromResponse', error);
    }
  }

  /// Decodes the current final_link and logs which claims it carries (names
  /// only). A found `tool_token` and room id are copied into the Recordings
  /// section so the recording endpoint can be called with the real token.
  void _inspectFinalLink() {
    final link = _finalLinkCtrl.text.trim();
    if (link.isEmpty) {
      _snack('Create/join a room first so a final_link is filled in.');
      return;
    }
    try {
      final report = inspectFinalLink(link);
      _addLog('final_link claims', report.toLog());
      setState(() {
        final toolToken = report.toolToken;
        if (toolToken != null) _recToolTokenCtrl.text = toolToken;
        final roomId = report.roomId;
        if (roomId != null && _recRoomIdCtrl.text.trim().isEmpty) {
          _recRoomIdCtrl.text = roomId;
        }
      });
      if (report.toolToken == null) {
        _addLog(
          'final_link claims',
          'No tool_token in this final_link, so recording cannot be '
              'authorized. The backend must add tool_token to the link JWT.',
          isError: true,
        );
      }
    } catch (error) {
      _logError('final_link claims', error);
    }
  }

  // ======================================================================
  // Recordings
  // ======================================================================

  Future<void> _recording(bool start) async {
    final roomId = _recRoomIdCtrl.text.trim();
    final toolToken = _recToolTokenCtrl.text.trim();
    if (roomId.isEmpty || toolToken.isEmpty) {
      _snack('Room ID and tool token are required.');
      return;
    }
    final title = 'QriibRecordings.${start ? 'start' : 'stop'}';
    QriibRecordings? recordings;
    setState(() => _busy = true);
    try {
      recordings = QriibRecordings(
        baseUrl: _baseUrlCtrl.text.trim(),
        apiKey: _apiKeyCtrl.text.trim(),
        secretKey: _secretKeyCtrl.text.trim(),
      );
      final response = start
          ? await recordings.start(
              roomId: roomId, toolToken: toolToken, layout: _recLayout)
          : await recordings.stop(roomId: roomId, toolToken: toolToken);
      _addLog(title, response);
    } catch (error) {
      _logError(title, error);
    } finally {
      recordings?.close();
      if (mounted) setState(() => _busy = false);
    }
  }

  // ======================================================================
  // Meeting configuration
  // ======================================================================

  QriibMeetingTheme get _theme => switch (_themePreset) {
        _ThemePreset.qriibDefault => const QriibMeetingTheme(),
        _ThemePreset.ocean => const QriibMeetingTheme(
            backgroundColor: Color(0xFF041C2C),
            surfaceColor: Color(0xE60B3A53),
            primaryColor: Color(0xFF29B6F6),
            dangerColor: Color(0xFFEF5350),
            tileColor: Color(0xFF0A2A3D),
            speakingColor: Color(0xFF4DD0E1),
            participantNameStyle: TextStyle(
              color: Color(0xFFE1F5FE),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            topBarTextStyle: TextStyle(
              color: Color(0xFFE1F5FE),
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        _ThemePreset.sunset => const QriibMeetingTheme(
            backgroundColor: Color(0xFF2B1320),
            surfaceColor: Color(0xE64A1F33),
            primaryColor: Color(0xFFFF8A65),
            dangerColor: Color(0xFFD50000),
            tileColor: Color(0xFF3D1A2C),
            speakingColor: Color(0xFFFFD54F),
            cameraOnIcon: Icons.photo_camera,
            cameraOffIcon: Icons.no_photography,
            microphoneOnIcon: Icons.record_voice_over,
            microphoneOffIcon: Icons.voice_over_off,
            screenShareOnIcon: Icons.cancel_presentation,
            screenShareOffIcon: Icons.present_to_all,
            recordingOnIcon: Icons.stop,
            recordingOffIcon: Icons.radio_button_checked,
            switchCameraIcon: Icons.flip_camera_android,
            leaveIcon: Icons.logout,
            galleryViewIcon: Icons.apps,
            speakerViewIcon: Icons.account_box,
            participantsIcon: Icons.groups,
          ),
      };

  QriibMeetingConfiguration _buildConfiguration() {
    final theme = _theme;
    final chatToken = _chatTokenCtrl.text.trim();
    final pollToken = _pollTokenCtrl.text.trim();
    return QriibMeetingConfiguration(
      trustedToolTokenRenewalEndpoint: _toolEndpointCtrl.text.trim().isEmpty
          ? null
          : Uri.parse(_toolEndpointCtrl.text.trim()),
      chat: _chatEndpointCtrl.text.trim().isEmpty
          ? null
          : QriibServiceConfiguration(
              serviceUrl: Uri.parse(_chatEndpointCtrl.text.trim()),
              tokenProvider: () async => chatToken),
      polls: _pollEndpointCtrl.text.trim().isEmpty
          ? null
          : QriibServiceConfiguration(
              serviceUrl: Uri.parse(_pollEndpointCtrl.text.trim()),
              tokenProvider: () async => pollToken),
      onEvent: (event) =>
          _addLog('meeting event', '${event.channel.name}: ${event.name}'),
      theme: theme,
      ui: QriibMeetingUi(
        showControlLabels: _showControlLabels,
        controlSize: _compactMeetingUi ? 48 : 56,
        controlIconSize: _compactMeetingUi ? 24 : 28,
        tileRadius: _compactMeetingUi ? 12 : 24,
      ),
      showRaiseHandControl: _showRaiseHandControl,
      // Customize default labels and the safe recording error message without
      // replacing the entire controls bar. Supply localized values as needed.
      texts: const QriibMeetingTexts(
        record: 'Record',
        stopRecording: 'Stop Recording',
        recordingError: 'Recording request could not be confirmed.',
      ),
      onRecordingCommandRequested: (enabled) =>
          _addLog('recording command requested', 'start: $enabled'),
      onRecordingCommandAccepted: (enabled) =>
          _addLog('recording command accepted', 'start: $enabled'),
      onRecordingCommandFailed: (enabled) =>
          _addLog('recording command failed', 'start: $enabled', isError: true),
      // These callbacks are delivered by SDK-created sessions; the offline demo
      // uses a fake session and does not claim to observe a backend.
      onRecordingStatusChanged: (status) =>
          _addLog('observed room recording status', status.name),
      onRecordingConfirmationTimeout: (enabled) =>
          _addLog('recording status unconfirmed', 'start: $enabled'),
      title: _meetingTitleCtrl.text.trim().isEmpty
          ? 'Meeting'
          : _meetingTitleCtrl.text.trim(),
      showTopBar: _showTopBar,
      showParticipantNames: _showParticipantNames,
      showCameraControl: _showCameraControl,
      showMicrophoneControl: _showMicrophoneControl,
      showScreenShareControl: _showScreenShareControl,
      showRecordingControl: _showRecordingControl,
      showSwitchCameraControl: _showSwitchCameraControl,
      showAudioDeviceControl: _showAudioDeviceControl,
      showLeaveControl: _showLeaveControl,
      showParticipantsList: _showParticipantsList,
      showViewModeToggle: _showViewModeToggle,
      showMeetingTimer: _showMeetingTimer,
      confirmLeave: _confirmLeave,
      initialViewMode: _initialViewMode,
      enableViewModeSwipe: _enableViewModeSwipe,
      controlsAutoHideDelay: _autoHideSeconds == null
          ? null
          : Duration(seconds: _autoHideSeconds!),
      videoAvailable: _videoAvailable,
      preJoin: QriibPreJoinConfiguration(
        enabled: _preJoinEnabled,
        theme: theme,
        title: _meetingTitleCtrl.text.trim().isEmpty
            ? null
            : _meetingTitleCtrl.text.trim(),
        showDeviceSelector: _preJoinShowDeviceSelector,
        builder: _customPreJoinBuilder ? _preJoinBuilder : null,
      ),
      participantBuilder:
          _customParticipantBuilder ? _participantBuilder : null,
      topBarBuilder: _customTopBarBuilder ? _topBarBuilder : null,
      controlsBuilder: _customControlsBuilder ? _controlsBuilder : null,
      onCameraChanged: (session, enabled) =>
          _addLog('onCameraChanged', 'enabled: $enabled'),
      onMicrophoneChanged: (session, enabled) =>
          _addLog('onMicrophoneChanged', 'enabled: $enabled'),
      onScreenShareChanged: (session, enabled) =>
          _addLog('onScreenShareChanged', 'enabled: $enabled'),
      onLeaveRequested: _customLeaveCallback ? _onLeaveRequested : null,
    );
  }

  Future<bool> _onLeaveRequested(QriibMeetingSession session) async {
    _addLog('onLeaveRequested', 'Custom leave callback invoked.');
    final dialogContext = _navigatorKey.currentContext;
    if (dialogContext == null) return true;
    final allowed = await showDialog<bool>(
      context: dialogContext,
      builder: (context) => AlertDialog(
        title: const Text('Custom leave callback'),
        content: const Text('onLeaveRequested decides. Leave the meeting?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    _addLog('onLeaveRequested', 'returned ${allowed ?? false}');
    return allowed ?? false;
  }

  // --- custom builders ---------------------------------------------------

  Widget _participantBuilder(
    BuildContext context,
    QriibMeetingParticipant participant,
    Widget video,
    QriibMeetingSession session,
  ) {
    final theme = _theme;
    final showVideo = _videoAvailable && participant.isCameraEnabled;
    return Container(
      decoration: BoxDecoration(
        color: theme.tileColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: participant.isSpeaking ? theme.speakingColor : Colors.white24,
          width: participant.isSpeaking ? 3 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (showVideo)
            video
          else
            Center(
              child: CircleAvatar(
                radius: 30,
                backgroundColor: theme.primaryColor,
                child: Text(
                  participant.label.isEmpty
                      ? '?'
                      : participant.label.characters.first.toUpperCase(),
                  style: const TextStyle(fontSize: 24, color: Colors.white),
                ),
              ),
            ),
          Positioned(
            left: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'CUSTOM · ${participant.label}'
                '${participant.isLocal ? ' (you)' : ''}',
                style: theme.participantNameStyle,
              ),
            ),
          ),
          Positioned(
            right: 8,
            bottom: 8,
            child: Row(
              children: [
                _quality(participant.connectionQuality),
                const SizedBox(width: 4),
                Icon(
                  participant.isMicrophoneEnabled ? Icons.mic : Icons.mic_off,
                  size: 18,
                  color: participant.isMicrophoneEnabled
                      ? Colors.white
                      : theme.dangerColor,
                ),
                if (participant.isScreenSharing) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.screen_share, size: 18, color: Colors.white),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quality(QriibConnectionQuality quality) {
    final (icon, color) = switch (quality) {
      QriibConnectionQuality.excellent => (
          Icons.signal_cellular_4_bar,
          Colors.greenAccent
        ),
      QriibConnectionQuality.good => (
          Icons.signal_cellular_alt,
          Colors.lightGreen
        ),
      QriibConnectionQuality.poor => (
          Icons.signal_cellular_alt_1_bar,
          Colors.orange
        ),
      QriibConnectionQuality.lost => (
          Icons.signal_cellular_off,
          Colors.redAccent
        ),
      QriibConnectionQuality.unknown => (
          Icons.signal_cellular_null,
          Colors.grey
        ),
    };
    return Icon(icon, size: 18, color: color);
  }

  Widget _topBarBuilder(
    BuildContext context,
    QriibMeetingState state,
    QriibMeetingSession session,
  ) {
    final theme = _theme;
    return Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.surfaceColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(theme.participantsIcon, color: Colors.white),
          const SizedBox(width: 6),
          Text('${state.participants.length}', style: theme.topBarTextStyle),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'CUSTOM TOP BAR · ${_meetingTitleCtrl.text}',
              style: theme.topBarTextStyle,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (state.isRecording)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.dangerColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text('REC', style: TextStyle(color: Colors.white)),
            ),
          IconButton(
            tooltip: 'Leave',
            onPressed: () => _leaveFromCustomUi(context, session),
            icon: Icon(theme.leaveIcon, color: theme.dangerColor),
          ),
        ],
      ),
    );
  }

  /// Custom controls must leave the session themselves, then close the view.
  Future<void> _leaveFromCustomUi(
    BuildContext context,
    QriibMeetingSession session,
  ) async {
    final navigator = Navigator.of(context);
    await session.leave();
    navigator.pop();
  }

  Widget _controlsBuilder(
    BuildContext context,
    QriibMeetingState state,
    QriibMeetingSession session,
  ) {
    final theme = _theme;
    Widget button({
      required String tooltip,
      required IconData icon,
      required VoidCallback? onPressed,
      bool active = true,
    }) =>
        IconButton.filled(
          tooltip: tooltip,
          onPressed: onPressed,
          style: IconButton.styleFrom(
            backgroundColor: active ? theme.primaryColor : Colors.white24,
            disabledBackgroundColor: Colors.white10,
          ),
          icon: Icon(icon, color: Colors.white),
        );

    Future<void> guarded(Future<void> Function() action, String name) async {
      try {
        await action();
      } catch (error) {
        _logError(name, error);
      }
    }

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.surfaceColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          button(
            tooltip: 'Microphone',
            icon: state.microphoneEnabled
                ? theme.microphoneOnIcon
                : theme.microphoneOffIcon,
            active: state.microphoneEnabled,
            onPressed: () => guarded(
              () => session.setMicrophoneEnabled(!state.microphoneEnabled),
              'setMicrophoneEnabled',
            ),
          ),
          button(
            tooltip: _videoAvailable ? 'Camera' : 'Video is unavailable',
            icon: state.cameraEnabled && _videoAvailable
                ? theme.cameraOnIcon
                : theme.cameraOffIcon,
            active: state.cameraEnabled && _videoAvailable,
            onPressed: _videoAvailable
                ? () => guarded(
                      () => session.setCameraEnabled(!state.cameraEnabled),
                      'setCameraEnabled',
                    )
                : null,
          ),
          if (state.canSwitchCameraPosition)
            button(
              tooltip: 'Switch camera',
              icon: theme.switchCameraIcon,
              onPressed: state.cameraEnabled
                  ? () => guarded(session.switchCamera, 'switchCamera')
                  : null,
            ),
          button(
            tooltip: 'Screen share',
            icon: state.screenShareEnabled
                ? theme.screenShareOnIcon
                : theme.screenShareOffIcon,
            active: state.screenShareEnabled,
            onPressed: () => guarded(
              () => session.setScreenShareEnabled(!state.screenShareEnabled),
              'setScreenShareEnabled',
            ),
          ),
          if (state.canControlRecording)
            button(
              tooltip: state.isRecording ? 'Stop recording' : 'Record',
              icon: state.isRecording
                  ? theme.recordingOnIcon
                  : theme.recordingOffIcon,
              active: state.isRecording,
              onPressed: state.recordingActionInProgress
                  ? null
                  : () => guarded(
                        () => session.setRecordingEnabled(!state.isRecording),
                        'setRecordingEnabled',
                      ),
            ),
          if (state.canToggleSpeakerphone)
            button(
              tooltip: 'Speakerphone',
              icon: state.speakerOn ? Icons.volume_up : Icons.hearing,
              active: state.speakerOn,
              onPressed: () => guarded(
                () => session.setSpeakerphoneOn(!state.speakerOn),
                'setSpeakerphoneOn',
              ),
            ),
          if (state.canSelectSpecificDevice)
            button(
              tooltip: 'Audio devices',
              icon: Icons.headset_mic,
              onPressed: () => _showDeviceSheet(context, session),
            ),
          button(
            tooltip: 'Leave',
            icon: theme.leaveIcon,
            onPressed: () => _leaveFromCustomUi(context, session),
          ),
        ],
      ),
    );
  }

  Future<void> _showDeviceSheet(
    BuildContext context,
    QriibMeetingSession session,
  ) =>
      showModalBottomSheet<void>(
        context: context,
        builder: (context) => ValueListenableBuilder<QriibMeetingState>(
          valueListenable: session.state,
          builder: (context, state, _) => ListView(
            shrinkWrap: true,
            children: [
              const ListTile(title: Text('Microphone (custom sheet)')),
              for (final device in state.audioInputs)
                ListTile(
                  title: Text(device.label),
                  trailing: device.id == state.selectedAudioInputId
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => session.selectAudioInput(device),
                ),
              const ListTile(title: Text('Speaker (custom sheet)')),
              for (final device in state.audioOutputs)
                ListTile(
                  title: Text(device.label),
                  trailing: device.id == state.selectedAudioOutputId
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => session.selectAudioOutput(device),
                ),
            ],
          ),
        ),
      );

  Widget _preJoinBuilder(
    BuildContext context,
    QriibPreJoinState state,
    QriibPreJoinSession session,
    VoidCallback onJoin,
  ) {
    final theme = _theme;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
              Expanded(
                child: Text('CUSTOM LOBBY', style: theme.topBarTextStyle),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: state.cameraEnabled
                  ? session.previewVideoView()
                  : ColoredBox(
                      color: theme.tileColor,
                      child: Center(
                        child: Icon(theme.cameraOffIcon,
                            size: 64, color: Colors.white54),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            title: const Text('Camera', style: TextStyle(color: Colors.white)),
            value: state.cameraEnabled,
            onChanged: session.setCameraEnabled,
          ),
          SwitchListTile(
            title:
                const Text('Microphone', style: TextStyle(color: Colors.white)),
            value: state.microphoneEnabled,
            onChanged: session.setMicrophoneEnabled,
          ),
          if (state.canToggleSpeakerphone)
            SwitchListTile(
              title: const Text('Speakerphone',
                  style: TextStyle(color: Colors.white)),
              value: state.speakerOn,
              onChanged: session.setSpeakerphoneOn,
            ),
          if (state.canSelectSpecificDevice) ...[
            Wrap(
              spacing: 6,
              children: [
                for (final device in state.audioInputs)
                  ChoiceChip(
                    label: Text(device.label),
                    selected: device.id == state.selectedAudioInputId,
                    onSelected: (_) => session.selectAudioInput(device),
                  ),
              ],
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final device in state.audioOutputs)
                  ChoiceChip(
                    label: Text(device.label),
                    selected: device.id == state.selectedAudioOutputId,
                    onSelected: (_) => session.selectAudioOutput(device),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: theme.primaryColor,
              ),
              onPressed: onJoin,
              child: const Text('Join (custom)'),
            ),
          ),
        ],
      ),
    );
  }

  // ======================================================================
  // Meeting entry points
  // ======================================================================

  Future<void> _joinRealMeeting() async {
    final client = _client;
    final link = _finalLinkCtrl.text.trim();
    if (client == null) {
      _snack('Create a client first.');
      return;
    }
    if (link.isEmpty) {
      _snack('Provide a fresh final_link (create/join a room first).');
      return;
    }
    setState(() => _busy = true);
    try {
      _addLog('meetings.join', 'Joining...');
      await client.meetings.join(
        context: context,
        finalLink: link,
        userName: _textOrNull(_nameCtrl),
        userImage: _textOrNull(_userImageCtrl),
        configuration: _buildConfiguration(),
        onDisconnected: () => _addLog('onDisconnected', 'Meeting closed.'),
      );
      // A final_link is short-lived; never reuse it.
      _finalLinkCtrl.clear();
    } catch (error) {
      _logError('meetings.join', error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Opens the real [QriibMeetingView] (and optionally [QriibPreJoinView])
  /// backed by offline demo sessions, so the whole UI can be tested without
  /// credentials, permissions, or a server.
  Future<void> _openDemoMeeting() async {
    final configuration = _buildConfiguration();
    var camera = true;
    var microphone = true;

    if (configuration.preJoin.enabled) {
      final result = await _openDemoPreJoin(configuration);
      if (result == null) {
        _addLog('Demo pre-join', 'Cancelled - join aborted.');
        return;
      }
      camera = result.cameraEnabled;
      microphone = result.microphoneEnabled;
    }
    if (!mounted) return;

    final session = DemoMeetingSession(
      cameraEnabled: camera && _videoAvailable,
      microphoneEnabled: microphone,
      recordingAvailable: _demoRecordingAvailable,
      onEvent: (event) => _addLog('demo session', event),
    );
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => QriibMeetingView(
          session: session,
          configuration: configuration,
        ),
      ),
    );
    _addLog('Demo meeting', 'Meeting view closed.');
  }

  Future<QriibPreJoinResult?> _openDemoPreJoin(
    QriibMeetingConfiguration configuration,
  ) async {
    final session = DemoPreJoinSession(
      onEvent: (event) => _addLog('demo pre-join', event),
    );
    final result = await Navigator.of(context).push<QriibPreJoinResult>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => QriibPreJoinView(
          session: session,
          roomTitle: configuration.preJoin.title ?? configuration.title,
          configuration: configuration.preJoin,
        ),
      ),
    );
    await session.dispose();
    if (result != null) {
      _addLog(
        'QriibPreJoinResult',
        'cameraEnabled: ${result.cameraEnabled}\n'
            'microphoneEnabled: ${result.microphoneEnabled}',
      );
    }
    return result;
  }

  Future<void> _previewPreJoinOnly() async {
    await _openDemoPreJoin(
      _buildConfiguration().preJoin.enabled
          ? _buildConfiguration()
          : QriibMeetingConfiguration(
              title: _buildConfiguration().title,
              preJoin: QriibPreJoinConfiguration(
                enabled: true,
                theme: _theme,
                showDeviceSelector: _preJoinShowDeviceSelector,
                builder: _customPreJoinBuilder ? _preJoinBuilder : null,
              ),
            ),
    );
  }

  // ======================================================================
  // UI
  // ======================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Qriib Wiisaal Playground'),
        actions: [
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _clientSection(),
            _helpersSection(),
            _roomsSection(),
            _recordingsSection(),
            _meetingConfigSection(),
            _meetingLaunchSection(),
            _logSection(),
          ],
        ),
      ),
    );
  }

  Widget _section({
    required String title,
    required IconData icon,
    String? subtitle,
    bool initiallyExpanded = false,
    required List<Widget> children,
  }) =>
      Card(
        margin: const EdgeInsets.symmetric(vertical: 6),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle),
          initiallyExpanded: initiallyExpanded,
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );

  Widget _field(
    TextEditingController controller,
    String label, {
    bool obscure = false,
    TextInputType? keyboardType,
    Widget? suffix,
  }) =>
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            labelText: label,
            isDense: true,
            border: const OutlineInputBorder(),
            suffixIcon: suffix,
          ),
        ),
      );

  Widget _actions(List<(String, VoidCallback?)> actions) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, onPressed) in actions)
              OutlinedButton(
                onPressed: _busy ? null : onPressed,
                child: Text(label),
              ),
          ],
        ),
      );

  Widget _subheader(String text) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 2),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );

  Widget _toggle(String label, bool value, ValueChanged<bool> onChanged) =>
      SwitchListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        value: value,
        onChanged: (v) => setState(() => onChanged(v)),
      );

  Widget _clientSection() => _section(
        title: '1. Client',
        icon: Icons.key,
        subtitle: _client == null ? 'Not created' : 'Client ready',
        initiallyExpanded: true,
        children: [
          _field(_apiKeyCtrl, 'Project API key'),
          _field(_secretKeyCtrl, 'Project secret key', obscure: true),
          _field(_baseUrlCtrl, 'Base URL (empty = SDK default)'),
          _subheader('Optional organization credentials (withCredentials)'),
          _field(_orgApiKeyCtrl, 'Organization API key'),
          _field(_orgSecretKeyCtrl, 'Organization secret key', obscure: true),
          _toggle('enableNetworkLogging', _networkLogging,
              (v) => _networkLogging = v),
          _actions([
            (
              _client == null ? 'Create client' : 'Recreate client',
              _createClient
            ),
            ('close()', _client == null ? null : _closeClient),
          ]),
        ],
      );

  Widget _helpersSection() => _section(
        title: '2. Helpers',
        icon: Icons.build,
        subtitle: 'newClientRoomId · finalLinkFromResponse',
        children: [
          _actions([
            (
              'newClientRoomId()',
              () => _addLog('newClientRoomId()', newClientRoomId()),
            ),
          ]),
          _field(_responseJsonCtrl, 'Response JSON'),
          _actions([
            ('finalLinkFromResponse()', _testFinalLinkFromResponse),
          ]),
        ],
      );

  Widget _roomsSection() => _section(
        title: '3. Rooms API',
        icon: Icons.meeting_room,
        subtitle: 'client.rooms.* (12 operations)',
        children: [
          _field(_projectIdCtrl, 'projectId'),
          _field(
            _clientRoomIdCtrl,
            'clientRoomId',
            suffix: IconButton(
              tooltip: 'newClientRoomId()',
              icon: const Icon(Icons.refresh),
              onPressed: () =>
                  setState(() => _clientRoomIdCtrl.text = newClientRoomId()),
            ),
          ),
          _field(_roomIdCtrl, 'roomId (auto-filled from responses)'),
          _subheader('Metadata (QriibRoomMetadata)'),
          _field(_roomTitleCtrl, 'roomTitle'),
          _field(_welcomeCtrl, 'welcomeMessage (required for quick video)'),
          _field(_durationCtrl, 'roomDuration (optional)',
              keyboardType: TextInputType.number),
          _subheader('Room settings'),
          _field(_nameCtrl, 'name / participant name'),
          _field(_moderatorIdCtrl, 'moderatorId (optional)'),
          _field(_maxParticipantsCtrl, 'maxParticipants',
              keyboardType: TextInputType.number),
          _field(_emptyTimeoutCtrl, 'emptyTimeout (seconds)',
              keyboardType: TextInputType.number),
          _field(_startAtCtrl, 'startAt (ISO-8601, scheduled rooms)'),
          _subheader('Quick rooms'),
          _actions([
            (
              'createQuickVideoRoom',
              () => _run(
                    'rooms.createQuickVideoRoom',
                    (r) => r.createQuickVideoRoom(
                      projectId: _projectIdCtrl.text.trim(),
                      clientRoomId: _clientRoomIdCtrl.text.trim(),
                      metadata: _metadata,
                      name: _textOrNull(_nameCtrl),
                      moderatorId: _textOrNull(_moderatorIdCtrl),
                      maxParticipants: _numberOrNull(_maxParticipantsCtrl),
                      emptyTimeout: _numberOrNull(_emptyTimeoutCtrl),
                    ),
                    rotateClientRoomId: true,
                  ).then((_) => setState(() => _videoAvailable = true)),
            ),
            (
              'createQuickAudioRoom',
              () => _run(
                    'rooms.createQuickAudioRoom',
                    (r) => r.createQuickAudioRoom(
                      projectId: _projectIdCtrl.text.trim(),
                      clientRoomId: _clientRoomIdCtrl.text.trim(),
                      metadata: _metadata,
                      name: _textOrNull(_nameCtrl),
                      moderatorId: _textOrNull(_moderatorIdCtrl),
                      maxParticipants: _numberOrNull(_maxParticipantsCtrl),
                      emptyTimeout: _numberOrNull(_emptyTimeoutCtrl),
                    ),
                    rotateClientRoomId: true,
                  ).then((_) => setState(() => _videoAvailable = false)),
            ),
          ]),
          _subheader('Scheduled rooms'),
          _actions([
            (
              'createScheduledVideoRoom',
              () => _run(
                    'rooms.createScheduledVideoRoom',
                    (r) => r.createScheduledVideoRoom(
                      projectId: _projectIdCtrl.text.trim(),
                      clientRoomId: _clientRoomIdCtrl.text.trim(),
                      startAt: _startAtCtrl.text.trim(),
                      metadata: _metadata,
                      maxParticipants: _numberOrNull(_maxParticipantsCtrl),
                      emptyTimeout: _numberOrNull(_emptyTimeoutCtrl),
                    ),
                    rotateClientRoomId: true,
                  ).then((_) => setState(() => _videoAvailable = true)),
            ),
            (
              'createScheduledAudioRoom',
              () => _run(
                    'rooms.createScheduledAudioRoom',
                    (r) => r.createScheduledAudioRoom(
                      projectId: _projectIdCtrl.text.trim(),
                      clientRoomId: _clientRoomIdCtrl.text.trim(),
                      startAt: _startAtCtrl.text.trim(),
                      metadata: _metadata,
                      maxParticipants: _numberOrNull(_maxParticipantsCtrl),
                      emptyTimeout: _numberOrNull(_emptyTimeoutCtrl),
                    ),
                    rotateClientRoomId: true,
                  ).then((_) => setState(() => _videoAvailable = false)),
            ),
            (
              'startScheduledRoom',
              () {
                if (!_requireRoomId()) return;
                _run(
                  'rooms.startScheduledRoom',
                  (r) => r.startScheduledRoom(
                    _roomIdCtrl.text.trim(),
                    name: _textOrNull(_nameCtrl),
                  ),
                );
              },
            ),
          ]),
          _subheader('Join (QriibUserInfo)'),
          _field(_roleCtrl, 'role (user_metadata.role)'),
          _toggle('isAdmin', _isAdmin, (v) => _isAdmin = v),
          _toggle('isHidden', _isHidden, (v) => _isHidden = v),
          _actions([
            (
              'joinRoom',
              () {
                if (!_requireRoomId()) return;
                _run(
                  'rooms.joinRoom',
                  (r) => r.joinRoom(
                    roomId: _roomIdCtrl.text.trim(),
                    userInfo: _userInfo,
                  ),
                );
              },
            ),
          ]),
          _subheader('Invitation link'),
          SegmentedButton<QriibInvitationRole>(
            segments: [
              for (final role in QriibInvitationRole.values)
                ButtonSegment(value: role, label: Text(role.name)),
            ],
            selected: {_invitationRole},
            onSelectionChanged: (value) =>
                setState(() => _invitationRole = value.first),
          ),
          _actions([
            (
              'createInvitationLink',
              () {
                if (!_requireRoomId()) return;
                _run(
                  'rooms.createInvitationLink',
                  (r) => r.createInvitationLink(
                    roomId: _roomIdCtrl.text.trim(),
                    role: _invitationRole,
                  ),
                );
              },
            ),
          ]),
          _subheader('Inspect'),
          _actions([
            (
              'getRoomStatus',
              () {
                if (!_requireRoomId()) return;
                _run('rooms.getRoomStatus',
                    (r) => r.getRoomStatus(_roomIdCtrl.text.trim()));
              },
            ),
            (
              'getActiveRoomInfo',
              () {
                if (!_requireRoomId()) return;
                _run('rooms.getActiveRoomInfo',
                    (r) => r.getActiveRoomInfo(_roomIdCtrl.text.trim()));
              },
            ),
            (
              'getActiveRoomsInfo',
              () => _run(
                  'rooms.getActiveRoomsInfo', (r) => r.getActiveRoomsInfo()),
            ),
          ]),
          _subheader('Past rooms'),
          _field(_pastRoomIdsCtrl, 'roomIds (comma separated, optional)'),
          Row(
            children: [
              Expanded(
                child: _field(_pastFromCtrl, 'from',
                    keyboardType: TextInputType.number),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _field(_pastLimitCtrl, 'limit',
                    keyboardType: TextInputType.number),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SegmentedButton<QriibPastRoomsOrder>(
            segments: [
              for (final order in QriibPastRoomsOrder.values)
                ButtonSegment(value: order, label: Text(order.name)),
            ],
            selected: {_pastOrder},
            onSelectionChanged: (value) =>
                setState(() => _pastOrder = value.first),
          ),
          _actions([
            (
              'fetchPastRooms',
              () {
                final ids = _pastRoomIdsCtrl.text
                    .split(',')
                    .map((id) => id.trim())
                    .where((id) => id.isNotEmpty)
                    .toList();
                _run(
                  'rooms.fetchPastRooms',
                  (r) => r.fetchPastRooms(
                    projectId: _projectIdCtrl.text.trim(),
                    roomIds: ids.isEmpty ? null : ids,
                    from: int.tryParse(_pastFromCtrl.text.trim()),
                    limit: int.tryParse(_pastLimitCtrl.text.trim()),
                    orderBy: _pastOrder,
                  ),
                );
              },
            ),
          ]),
          _subheader('Danger zone'),
          _actions([('endRoom', _confirmEndRoom)]),
        ],
      );

  Widget _recordingsSection() => _section(
        title: '4. Recordings API',
        icon: Icons.fiber_manual_record,
        subtitle: 'QriibRecordings start / stop (uses /api/v5)',
        children: [
          const Text(
            'Inside a meeting the Record button does this automatically. '
            'Here you can call the service directly with a tool token. '
            '"Read tool_token from final_link" fills it from the current link.',
          ),
          _field(_recRoomIdCtrl, 'roomId'),
          _field(_recToolTokenCtrl, 'toolToken', obscure: true),
          _actions([('Read tool_token from final_link', _inspectFinalLink)]),
          const SizedBox(height: 8),
          SegmentedButton<QriibRecordingLayout>(
            segments: [
              for (final layout in QriibRecordingLayout.values)
                ButtonSegment(value: layout, label: Text(layout.name)),
            ],
            selected: {_recLayout},
            onSelectionChanged: (value) =>
                setState(() => _recLayout = value.first),
          ),
          _actions([
            ('start', () => _recording(true)),
            ('stop', () => _recording(false)),
          ]),
        ],
      );

  Widget _meetingConfigSection() => _section(
        title: '5. Meeting configuration',
        icon: Icons.tune,
        subtitle: 'QriibMeetingConfiguration · theme · builders · pre-join',
        children: [
          _field(_meetingTitleCtrl, 'title'),
          _subheader('Chat, events and renewal'),
          const Text(
              'Optional deployment endpoints and backend-issued service tokens.'),
          _field(_toolEndpointCtrl, 'Tool WebSocket URL (wss://)'),
          _field(_chatEndpointCtrl, 'Chat service URL (https://)'),
          _field(_chatTokenCtrl, 'Chat token', obscure: true),
          _field(_pollEndpointCtrl, 'Poll service URL (https://)'),
          _field(_pollTokenCtrl, 'Poll token', obscure: true),
          _subheader('Theme (QriibMeetingTheme)'),
          SegmentedButton<_ThemePreset>(
            segments: const [
              ButtonSegment(
                  value: _ThemePreset.qriibDefault, label: Text('Default')),
              ButtonSegment(value: _ThemePreset.ocean, label: Text('Ocean')),
              ButtonSegment(
                  value: _ThemePreset.sunset, label: Text('Sunset + icons')),
            ],
            selected: {_themePreset},
            onSelectionChanged: (value) =>
                setState(() => _themePreset = value.first),
          ),
          _subheader('Layout'),
          _toggle('Show dock labels', _showControlLabels,
              (v) => _showControlLabels = v),
          _toggle('Compact controls and tiles', _compactMeetingUi,
              (v) => _compactMeetingUi = v),
          SegmentedButton<QriibMeetingViewMode>(
            segments: [
              for (final mode in QriibMeetingViewMode.values)
                ButtonSegment(value: mode, label: Text(mode.name)),
            ],
            selected: {_initialViewMode},
            onSelectionChanged: (value) =>
                setState(() => _initialViewMode = value.first),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(child: Text('controlsAutoHideDelay')),
              DropdownButton<int?>(
                value: _autoHideSeconds,
                items: const [
                  DropdownMenuItem(value: null, child: Text('null (always)')),
                  DropdownMenuItem(value: 3, child: Text('3 s')),
                  DropdownMenuItem(value: 5, child: Text('5 s')),
                  DropdownMenuItem(value: 10, child: Text('10 s')),
                ],
                onChanged: (value) => setState(() => _autoHideSeconds = value),
              ),
            ],
          ),
          _toggle('enableViewModeSwipe', _enableViewModeSwipe,
              (v) => _enableViewModeSwipe = v),
          _toggle('videoAvailable (false = audio-only)', _videoAvailable,
              (v) => _videoAvailable = v),
          _subheader('Visibility flags'),
          _toggle('showRaiseHandControl', _showRaiseHandControl,
              (v) => _showRaiseHandControl = v),
          _toggle('showTopBar', _showTopBar, (v) => _showTopBar = v),
          _toggle('showParticipantNames', _showParticipantNames,
              (v) => _showParticipantNames = v),
          _toggle('showCameraControl', _showCameraControl,
              (v) => _showCameraControl = v),
          _toggle('showMicrophoneControl', _showMicrophoneControl,
              (v) => _showMicrophoneControl = v),
          _toggle('showScreenShareControl', _showScreenShareControl,
              (v) => _showScreenShareControl = v),
          _toggle('showRecordingControl', _showRecordingControl,
              (v) => _showRecordingControl = v),
          _toggle('showSwitchCameraControl', _showSwitchCameraControl,
              (v) => _showSwitchCameraControl = v),
          _toggle('showAudioDeviceControl', _showAudioDeviceControl,
              (v) => _showAudioDeviceControl = v),
          _toggle('showLeaveControl', _showLeaveControl,
              (v) => _showLeaveControl = v),
          _toggle('showParticipantsList', _showParticipantsList,
              (v) => _showParticipantsList = v),
          _toggle('showViewModeToggle', _showViewModeToggle,
              (v) => _showViewModeToggle = v),
          _toggle('showMeetingTimer', _showMeetingTimer,
              (v) => _showMeetingTimer = v),
          _toggle('confirmLeave', _confirmLeave, (v) => _confirmLeave = v),
          _subheader('Pre-join (QriibPreJoinConfiguration)'),
          _toggle(
              'preJoin.enabled', _preJoinEnabled, (v) => _preJoinEnabled = v),
          _toggle('preJoin.showDeviceSelector', _preJoinShowDeviceSelector,
              (v) => _preJoinShowDeviceSelector = v),
          _toggle('preJoin.builder (custom lobby)', _customPreJoinBuilder,
              (v) => _customPreJoinBuilder = v),
          _subheader('Replace regions & callbacks'),
          _toggle('participantBuilder', _customParticipantBuilder,
              (v) => _customParticipantBuilder = v),
          _toggle('topBarBuilder', _customTopBarBuilder,
              (v) => _customTopBarBuilder = v),
          _toggle('controlsBuilder', _customControlsBuilder,
              (v) => _customControlsBuilder = v),
          _toggle('onLeaveRequested (custom dialog)', _customLeaveCallback,
              (v) => _customLeaveCallback = v),
          const Text(
            'onCameraChanged / onMicrophoneChanged / onScreenShareChanged '
            'are always wired to the log below.',
          ),
        ],
      );

  Widget _meetingLaunchSection() => _section(
        title: '6. Meetings',
        icon: Icons.video_call,
        subtitle: 'Offline demo views or a real meetings.join',
        initiallyExpanded: true,
        children: [
          _subheader('Offline demo (no server needed)'),
          const Text(
            'Opens the real QriibMeetingView / QriibPreJoinView with fake '
            'sessions: 4 remote participants, rotating speaker, mic/camera '
            'badges and every connection quality.',
          ),
          _toggle('Demo meeting can record (canControlRecording)',
              _demoRecordingAvailable, (v) => _demoRecordingAvailable = v),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: _openDemoMeeting,
            icon: const Icon(Icons.play_circle_outline),
            label: const Text('Open demo meeting'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _previewPreJoinOnly,
            icon: const Icon(Icons.door_front_door_outlined),
            label: const Text('Open demo pre-join only'),
          ),
          _subheader('Real meeting (client.meetings.join)'),
          const Text(
            'Provide project credentials and a fresh final_link in the app or '
            'via QRIIB_API_KEY, QRIIB_SECRET_KEY, and QRIIB_FINAL_LINK '
            'dart-defines for trusted development only.',
          ),
          _field(_finalLinkCtrl, 'final_link (auto-filled, never logged)',
              obscure: true),
          _field(_userImageCtrl, 'userImage URL (optional)'),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _busy ? null : _joinRealMeeting,
            icon: const Icon(Icons.video_call_outlined),
            label: const Text('Join meeting'),
          ),
        ],
      );

  Widget _logSection() {
    final colors = Theme.of(context).colorScheme;
    return _section(
      title: '7. Log',
      icon: Icons.terminal,
      subtitle: '${_log.length} entries (tokens redacted)',
      initiallyExpanded: true,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _log.isEmpty ? null : () => setState(_log.clear),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Clear'),
          ),
        ),
        if (_log.isEmpty) const Text('No calls yet.'),
        for (final entry in _log)
          Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: entry.isError
                  ? colors.errorContainer
                  : colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${entry.time.toIso8601String().substring(11, 19)}  '
                  '${entry.title}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                if (entry.body.isNotEmpty)
                  SelectableText(
                    entry.body,
                    style:
                        const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
