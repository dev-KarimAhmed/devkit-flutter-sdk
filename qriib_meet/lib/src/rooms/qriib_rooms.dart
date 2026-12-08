import '../http/qriib_api_transport.dart';
import 'qriib_room_models.dart';

/// Project-scoped Qriib room REST operations.
///
/// Obtain this facade from a client's `rooms` property. Every request requires
/// project credentials and returns the service's response map without unwrapping
/// a `data` envelope. Non-map responses are wrapped under `data`. Optional null
/// request values are omitted; service defaults and validation apply.
///
/// Request failures are reported as `QriibApiException` or its HTTP-specific
/// subclasses. Requests are not automatically retried. Creating or joining a
/// room through this REST facade does not open a meeting view or start media.
class QriibRooms {
  /// Creates a room facade backed by the supplied internal transport.
  ///
  /// Applications normally use the facade provided by `QriibMeetClient`.
  const QriibRooms(this._transport);

  final QriibApiTransport _transport;

  /// Creates a reusable invitation using trusted backend project credentials.
  Future<Map<String, dynamic>> createProtectedInvitation({
    required String projectId,
    required String roomId,
    required QriibProtectedInvitationAccessMode accessMode,
    required QriibProtectedInvitationRole participantRole,
    String? recipientExternalUserId,
    String? expiresAt,
    bool? oneTimeUsage,
  }) {
    if (projectId.trim().isEmpty || roomId.trim().isEmpty) {
      throw ArgumentError('projectId and roomId must be non-blank.');
    }
    if (accessMode ==
        QriibProtectedInvitationAccessMode.recipientRestrictedLink) {
      if (recipientExternalUserId == null ||
          recipientExternalUserId.trim().isEmpty ||
          recipientExternalUserId.runes.length > 255) {
        throw ArgumentError('A recipient ID of 1–255 characters is required.');
      }
    } else if (recipientExternalUserId != null) {
      throw ArgumentError(
          'A recipient ID is only valid for recipient-restricted invitations.');
    }
    if (oneTimeUsage == true) {
      throw ArgumentError('Protected invitations are reusable.');
    }
    if (expiresAt != null && expiresAt.trim().isEmpty) {
      throw ArgumentError('expiresAt must be non-blank when supplied.');
    }
    return _request('POST', '/rooms/create_protected_invitation', data: {
      'project_id': projectId,
      'room_id': roomId,
      'access_mode': accessMode.wireValue,
      'participant_role': participantRole.name,
      if (recipientExternalUserId != null)
        'recipient_external_user_id': recipientExternalUserId,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (oneTimeUsage != null) 'one_time_usage': oneTimeUsage,
    });
  }

  /// Exchanges an invitation for meeting credentials after backend authorization.
  Future<Map<String, dynamic>> redeemProtectedInvitation({
    required String projectId,
    required String roomId,
    required String token,
    required QriibProtectedInvitationUserInfo userInfo,
  }) {
    if (projectId.trim().isEmpty ||
        roomId.trim().isEmpty ||
        token.trim().isEmpty) {
      throw ArgumentError('projectId, roomId and token must be non-blank.');
    }
    return _request('POST', '/rooms/redeem_protected_invitation', data: {
      'project_id': projectId,
      'room_id': roomId,
      'token': token,
      'user_info': userInfo.toJson(),
    });
  }

  /// Requests an invitation link for [roomId] with the specified [role].
  ///
  /// The role is sent by name. Returns the raw response; the service controls
  /// access, link contents, and validity.
  Future<Map<String, dynamic>> createInvitationLink({
    required String roomId,
    required QriibInvitationRole role,
  }) =>
      _request('POST', '/rooms/create_invitation_link',
          data: {'room_id': roomId, 'role': role.name});

  /// Requests an audio room with application-supplied [clientRoomId].
  ///
  /// [projectId] is sent as provided; it is not inferred from credentials.
  /// [metadata], [name], and [moderatorId] are forwarded to the service.
  /// [maxParticipants] and [emptyTimeout] must be JSON-encodable API values;
  /// their accepted types, ranges, and interpretation are service-defined.
  /// Null options are omitted. No local duration or participant limit is set.
  Future<Map<String, dynamic>> createQuickAudioRoom({
    required String projectId,
    required String clientRoomId,
    required QriibRoomMetadata metadata,
    String? name,
    String? moderatorId,
    Object? maxParticipants,
    Object? emptyTimeout,
  }) =>
      _createRoom('/rooms/create_quick_audio_room', projectId, clientRoomId,
          metadata, name, moderatorId, maxParticipants, emptyTimeout);

  /// Requests a video room with application-supplied [clientRoomId].
  /// [metadata] must include a non-blank welcome message.
  ///
  /// [projectId] is sent as provided; it is not inferred from credentials.
  /// [metadata], [name], and [moderatorId] are forwarded to the service.
  /// [maxParticipants] and [emptyTimeout] must be JSON-encodable API values;
  /// their accepted types, ranges, and interpretation are service-defined.
  /// Null options are omitted. This does not start local video capture.
  Future<Map<String, dynamic>> createQuickVideoRoom({
    required String projectId,
    required String clientRoomId,
    required QriibRoomMetadata metadata,
    String? name,
    String? moderatorId,
    Object? maxParticipants,
    Object? emptyTimeout,
  }) {
    if (metadata.welcomeMessage?.trim().isEmpty ?? true) {
      throw ArgumentError(
          'metadata.welcome_message must be a non-blank string for a quick video room.');
    }
    return _createRoom(
        '/rooms/create_quick_video_room',
        projectId,
        clientRoomId,
        metadata,
        name,
        moderatorId,
        maxParticipants,
        emptyTimeout);
  }

  /// Requests a scheduled audio room for [projectId] and [clientRoomId].
  ///
  /// [startAt] is forwarded unchanged; supply the format and time-zone
  /// representation required by the API. No local schedule is created.
  /// [metadata] is serialized with [QriibRoomMetadata.toJson]. Optional
  /// [maxParticipants] and [emptyTimeout] must be JSON-encodable API values;
  /// the facade does not validate or convert them. Null values are omitted.
  Future<Map<String, dynamic>> createScheduledAudioRoom({
    required String projectId,
    required String clientRoomId,
    required String startAt,
    required QriibRoomMetadata metadata,
    Object? maxParticipants,
    Object? emptyTimeout,
  }) =>
      _createRoom('/rooms/create_schedule_audio_room', projectId, clientRoomId,
          metadata, null, null, maxParticipants, emptyTimeout,
          startAt: startAt);

  /// Requests a scheduled video room for [projectId] and [clientRoomId].
  ///
  /// [startAt] is forwarded unchanged; supply the format and time-zone
  /// representation required by the API. No local schedule is created.
  /// [metadata] is serialized with [QriibRoomMetadata.toJson]. Optional
  /// [maxParticipants] and [emptyTimeout] must be JSON-encodable API values;
  /// the facade does not validate or convert them. Null values are omitted.
  Future<Map<String, dynamic>> createScheduledVideoRoom({
    required String projectId,
    required String clientRoomId,
    required String startAt,
    required QriibRoomMetadata metadata,
    Object? maxParticipants,
    Object? emptyTimeout,
  }) =>
      _createRoom('/rooms/create_schedule_video_room', projectId, clientRoomId,
          metadata, null, null, maxParticipants, emptyTimeout,
          startAt: startAt);

  /// Requests that the service end [roomId] and returns its response.
  ///
  /// This is a room-level API action, not a local meeting-session leave call.
  Future<Map<String, dynamic>> endRoom(String roomId) =>
      _request('POST', '/rooms/end_room', data: {'room_id': roomId});

  /// Fetches past-room information for [projectId].
  ///
  /// [roomIds], [from], and [limit] are forwarded without interpreting or
  /// validating the API's filtering and pagination semantics. [orderBy] is
  /// sent as `ASC` or `DESC`. Null options are omitted. This performs one
  /// request; it does not automatically fetch subsequent pages.
  Future<Map<String, dynamic>> fetchPastRooms({
    required String projectId,
    List<String>? roomIds,
    int? from,
    int? limit,
    QriibPastRoomsOrder? orderBy,
  }) =>
      _request('POST', '/rooms/fetch_past_rooms', data: {
        'project_id': projectId,
        if (roomIds != null) 'room_ids': roomIds,
        if (from != null) 'from': from,
        if (limit != null) 'limit': limit,
        if (orderBy != null) 'order_by': orderBy.name.toUpperCase(),
      });

  /// Fetches the service's active-room information for [roomId].
  Future<Map<String, dynamic>> getActiveRoomInfo(String roomId) =>
      _request('GET', '/rooms/get_active_room_info',
          query: {'room_id': roomId});

  /// Fetches active-room information using the configured project credentials.
  Future<Map<String, dynamic>> getActiveRoomsInfo() =>
      _request('GET', '/rooms/get_active_rooms_info');

  /// Requests room access using [roomId] and serialized [userInfo].
  ///
  /// Returns the service response without opening UI or connecting media.
  /// Extract the returned link with `finalLinkFromResponse` and pass it to
  /// `QriibMeetings.join` to enter the meeting experience.
  Future<Map<String, dynamic>> joinRoom({
    required String roomId,
    required QriibUserInfo userInfo,
  }) =>
      _request('POST', '/rooms/join_room',
          data: {'room_id': roomId, 'user_info': userInfo.toJson()});

  /// Issues or reissues meeting credentials for an authenticated participant.
  ///
  /// Rejoining with the same `externalUserId` in the same room preserves
  /// `participant_id`. Security note: this endpoint is intended for trusted
  /// backend callers; do not embed project secrets or trust unverified client
  /// identity/role inputs in distributed apps.
  Future<Map<String, dynamic>> joinAuthenticated({
    required String projectId,
    required String roomId,
    required QriibAuthenticatedUserInfo userInfo,
  }) {
    if (projectId.trim().isEmpty) {
      throw ArgumentError.value(
          projectId, 'projectId', 'Must be a non-blank string.');
    }
    if (roomId.trim().isEmpty) {
      throw ArgumentError.value(
          roomId, 'roomId', 'Must be a non-blank string.');
    }
    return _request('POST', '/rooms/join_authenticated', data: {
      'project_id': projectId,
      'room_id': roomId,
      'user_info': userInfo.toJson(),
    });
  }

  /// Fetches the service-defined status response for [roomId].
  Future<Map<String, dynamic>> getRoomStatus(String roomId) =>
      _request('GET', '/rooms/room_status', query: {'room_id': roomId});

  /// Requests that the service start [roomId], optionally sending [name].
  ///
  /// A null [name] is omitted. This does not itself connect a local participant.
  Future<Map<String, dynamic>> startScheduledRoom(String roomId,
          {String? name}) =>
      _request('POST', '/rooms/start_schedule_room',
          data: {'room_id': roomId, if (name != null) 'name': name});

  Future<Map<String, dynamic>> _createRoom(
    String path,
    String projectId,
    String clientRoomId,
    QriibRoomMetadata metadata,
    String? name,
    String? moderatorId,
    Object? maxParticipants,
    Object? emptyTimeout, {
    String? startAt,
  }) =>
      _request('POST', path, data: {
        'project_id': projectId,
        if (name != null) 'name': name,
        'client_room_id': clientRoomId,
        if (moderatorId != null) 'moderator_id': moderatorId,
        if (maxParticipants != null) 'max_participants': maxParticipants,
        if (startAt != null) 'start_at': startAt,
        if (emptyTimeout != null) 'empty_timeout': emptyTimeout,
        'metadata': metadata.toJson(),
      });

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? data,
  }) =>
      _transport.request(
        scope: QriibCredentialScope.project,
        method: method,
        path: path,
        queryParameters: query,
        data: data,
      );
}
