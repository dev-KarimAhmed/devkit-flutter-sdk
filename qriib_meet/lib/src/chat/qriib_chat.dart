import '../http/sdk_version.dart';
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../meetings/qriib_meeting_events.dart';
import '../services/qriib_service_connection.dart';

class QriibChatAttachment {
  const QriibChatAttachment(
      {required this.name, required this.mimeType, required this.url});
  final String name, mimeType, url;
  factory QriibChatAttachment.fromJson(Map<String, dynamic> json) =>
      QriibChatAttachment(
          name: json['name'] as String,
          mimeType: json['mimeType'] as String,
          url: json['url'] as String);
  Map<String, String> toJson() =>
      {'name': name, 'mimeType': mimeType, 'url': url};
}

class QriibChatMessage {
  QriibChatMessage(
      {required this.id,
      required this.roomId,
      required this.userId,
      required this.userName,
      required this.content,
      required this.timestamp,
      this.targetId = 'all',
      List<QriibChatAttachment> attachments = const []})
      : attachments = List.unmodifiable(attachments);
  final String id, roomId, userId, userName, content, targetId;
  final int timestamp;
  final List<QriibChatAttachment> attachments;
  factory QriibChatMessage.fromJson(Map<String, dynamic> json) =>
      QriibChatMessage(
          id: json['id'] as String,
          roomId: json['roomId'] as String,
          userId: json['userId'] as String,
          userName: json['userName'] as String? ?? '',
          content: json['content'] as String,
          timestamp: (json['timestamp'] as num).toInt(),
          targetId: json['targetId'] as String? ?? 'all',
          attachments: (json['attachments'] as List? ?? [])
              .map((value) => QriibChatAttachment.fromJson(
                  Map<String, dynamic>.from(value as Map)))
              .toList());
}

class QriibChatParticipant {
  const QriibChatParticipant({required this.userId, required this.userName});
  final String userId, userName;
  factory QriibChatParticipant.fromJson(Map<String, dynamic> json) =>
      QriibChatParticipant(
          userId: json['userId'] as String,
          userName: json['userName'] as String? ?? '');
}

class QriibChatState {
  QriibChatState(
      {this.connected = false,
      List<QriibChatMessage> messages = const [],
      List<QriibChatParticipant> participants = const []})
      : messages = List.unmodifiable(messages),
        participants = List.unmodifiable(participants);
  final bool connected;

  /// Public history and private conversations delivered to this user only.
  final List<QriibChatMessage> messages;
  final List<QriibChatParticipant> participants;
}

/// Chat v2 protocol: history, public/private messages, participants, attachment
/// upload and token renewal. A send is confirmed only by a server new-message.
class QriibChatClient {
  QriibChatClient(
      {required QriibServiceConfiguration configuration,
      void Function(QriibMeetingEvent)? onEvent,
      QriibServiceTransportFactory? transportFactory,
      Dio? dio})
      : _configuration = configuration,
        _events = MeetingEventHub(onEvent),
        _dio = dio ??
            Dio(BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 30),
                sendTimeout: const Duration(seconds: 30))),
        _ownsDio = dio == null {
    _connection = ServiceConnection(
        configuration: configuration,
        channel: QriibEventChannel.chat,
        eventNames: eventNames,
        onData: _receive,
        onEvent: _events.add,
        onConnectionChanged: (_) => _publish(),
        transportFactory: transportFactory);
  }
  static const eventNames = [
    'initial-messages',
    'participants-list',
    'user-joined',
    'user-left',
    'new-message'
  ];
  final QriibServiceConfiguration _configuration;
  final MeetingEventHub _events;
  final Dio _dio;
  final bool _ownsDio;
  final _state = ValueNotifier(QriibChatState());
  final _credentialAvailable = ValueNotifier(false);
  final _messages = <String, QriibChatMessage>{};
  final _participants = <String, QriibChatParticipant>{};
  final _uploads = <CancelToken>{};
  late final ServiceConnection _connection;

  /// Session policy checks before message transmission or uploads.
  bool Function(String service)? isLocked;
  void _authorize(String service) {
    if (isLocked?.call('chat') == true || isLocked?.call(service) == true) {
      throw const QriibServiceException(
          'Chat action is locked by the meeting.');
    }
  }

  bool _disposed = false;
  ValueListenable<QriibChatState> get state => _state;

  /// Whether a chat credential has been obtained, including while offline.
  ValueListenable<bool> get credentialAvailable => _credentialAvailable;

  Stream<QriibMeetingEvent> get events => _events.stream;
  Future<void> connect() async {
    try {
      await _connection.connect();
    } finally {
      if (!_disposed) _credentialAvailable.value = _connection.token != null;
    }
  }

  void renewToken() => _connection.renewToken();

  void sendMessage(
      {String content = '',
      String targetId = 'all',
      List<QriibChatAttachment> attachments = const []}) {
    _authorize('sendChatMsg');
    if (targetId != 'all') _authorize('privateChat');
    if (attachments.isNotEmpty) _authorize('chatFile');
    if ((content.trim().isEmpty && attachments.isEmpty) || targetId.isEmpty) {
      throw ArgumentError('A message or attachment and recipient are required');
    }
    _connection.send('send-message', {
      'content': content,
      'targetId': targetId,
      if (attachments.isNotEmpty)
        'attachments': attachments.map((a) => a.toJson()).toList()
    });
  }

  void _receive(String name, Object? data) {
    Map<String, dynamic> object(Object? value) =>
        Map<String, dynamic>.from(value as Map);
    switch (name) {
      case 'initial-messages':
        final payload = object(data);
        final received = <QriibChatMessage>[];
        for (final value in payload['public'] as List? ?? []) {
          received.add(QriibChatMessage.fromJson(object(value)));
        }
        for (final conversation in (payload['private'] as Map? ?? {}).values) {
          for (final value in conversation as List) {
            received.add(QriibChatMessage.fromJson(object(value)));
          }
        }
        for (final message in received) {
          _messages[message.id] = message;
        }
      case 'new-message':
        final message = QriibChatMessage.fromJson(object(data));
        _messages[message.id] = message;
      case 'participants-list':
        final participants = (data as List)
            .map((value) => QriibChatParticipant.fromJson(object(value)))
            .toList();
        _participants.clear();
        for (final participant in participants) {
          _participants[participant.userId] = participant;
        }
      case 'user-joined':
        final participant = QriibChatParticipant.fromJson(object(data));
        _participants[participant.userId] = participant;
      case 'user-left':
        final userId = data is String ? data : object(data)['userId'] as String;
        _participants.remove(userId);
    }
    _publish();
  }

  void _publish() {
    if (_disposed) return;
    final messages = _messages.values.toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    _state.value = QriibChatState(
        connected: _connection.connected,
        messages: messages,
        participants: _participants.values.toList());
  }

  /// Uploads bytes using the chat service's presigned URL flow. The storage
  /// PUT receives no chat authorization header. Call sendMessage afterwards.
  Future<QriibChatAttachment> uploadAttachment(
      {required String filename,
      required String mimeType,
      required Uint8List bytes}) async {
    _authorize('chatFile');
    if (_disposed || !_connection.connected || _connection.token == null) {
      throw const QriibServiceException('Chat is not connected.');
    }
    if (filename.trim().isEmpty || mimeType.trim().isEmpty || bytes.isEmpty) {
      throw ArgumentError(
          'Filename, MIME type and nonempty bytes are required');
    }
    final cancel = CancelToken();
    _uploads.add(cancel);
    try {
      final base =
          _configuration.serviceUrl.toString().replaceFirst(RegExp(r'/$'), '');
      final response = await _dio.post<Object?>('$base/upload/presigned-url',
          data: {
            'filename': filename,
            'mimeType': mimeType,
            'fileSize': bytes.length
          },
          options: Options(headers: {
            'X-Qriib-SDK': qriibSdkHeader,
            'Authorization': 'Bearer ${_connection.token}'
          }, followRedirects: false),
          cancelToken: cancel);
      if (response.statusCode != 201) throw const FormatException();
      final data = (response.data as Map)['data'] as Map;
      final upload = Uri.parse(data['uploadURL'] as String);
      final view = Uri.parse(data['viewURL'] as String);
      if (!_safeUrl(upload) || !_safeUrl(view)) throw const FormatException();
      if (_disposed) throw const FormatException();
      await _dio.put<Object?>(upload.toString(),
          data: bytes,
          options: Options(headers: {
            'Authorization': null,
            'Content-Type': mimeType,
            'Content-Length': bytes.length
          }, followRedirects: false),
          cancelToken: cancel);
      if (_disposed) throw const FormatException();
      return QriibChatAttachment(
          name: filename, mimeType: mimeType, url: view.toString());
    } catch (_) {
      throw const QriibServiceException('Unable to upload chat attachment.');
    } finally {
      _uploads.remove(cancel);
    }
  }

  static bool _safeUrl(Uri uri) =>
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty &&
      !uri.hasFragment;

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _connection.dispose();
    for (final upload in _uploads) {
      upload.cancel();
    }
    if (_ownsDio) _dio.close(force: true);
    _events.close();
    _credentialAvailable.dispose();
    _state.dispose();
    _messages.clear();
    _participants.clear();
  }
}
