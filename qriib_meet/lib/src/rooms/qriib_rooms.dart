import '../http/qriib_api_transport.dart';
import 'qriib_room_models.dart';
import 'qriib_protected_invitation.dart';

/// Project-scoped room operations.
class QriibRooms {
  const QriibRooms(this._transport);

  final QriibApiTransport _transport;

  /// Creates a reusable invitation token, not meeting credentials.
  /// Requires trusted execution with project credentials; never embed secrets in apps.
  /// The server validates expiry syntax, timezone and future time using its clock.
  Future<Map<String, dynamic>> createProtectedInvitation({
    required String projectId,
    required String roomId,
    required QriibProtectedInvitationAccessMode accessMode,
    required QriibProtectedInvitationRole participantRole,
    String? recipientExternalUserId,
    String? expiresAt,
    bool? oneTimeUsage,
  }) async {
    final body = createProtectedInvitationBody(
      projectId: projectId, roomId: roomId, accessMode: accessMode,
      participantRole: participantRole,
      recipientExternalUserId: recipientExternalUserId,
      expiresAt: expiresAt, oneTimeUsage: oneTimeUsage,
    );
    return _request('POST', '/rooms/create_protected_invitation', data: body);
  }

  /// Redeems a token for an independently authenticated and authorized user.
  /// Project credentials must remain in a trusted environment.
  Future<Map<String, dynamic>> redeemProtectedInvitation({
    required String projectId,
    required String roomId,
    required String token,
    required QriibProtectedInvitationUserInfo userInfo,
  }) async {
    final body = redeemProtectedInvitationBody(
      projectId: projectId, roomId: roomId, token: token, userInfo: userInfo,
    );
    return _request('POST', '/rooms/redeem_protected_invitation', data: body);
  }

  Future<Map<String, dynamic>> createInvitationLink({
    required String roomId,
    required QriibInvitationRole role,
  }) =>
      _request('POST', '/rooms/create_invitation_link', data: {
        'room_id': roomId,
        'role': role.name,
      });

  Future<Map<String, dynamic>> createQuickAudioRoom({
    required String projectId,
    required String clientRoomId,
    required QriibRoomMetadata metadata,
    String? name,
    String? moderatorId,
    Object? maxParticipants,
    Object? emptyTimeout,
  }) =>
      _createRoom(
        '/rooms/create_quick_audio_room',
        projectId,
        clientRoomId,
        metadata,
        name,
        maxParticipants,
        emptyTimeout,
        moderatorId: moderatorId,
      );

  Future<Map<String, dynamic>> createQuickVideoRoom({
    required String projectId,
    required String clientRoomId,
    required QriibRoomMetadata metadata,
     String? name,
     String? moderatorId,
    Object? maxParticipants,
    Object? emptyTimeout,
  }) =>
      _createRoom(
        '/rooms/create_quick_video_room',
        projectId,
        clientRoomId,
        metadata,
        name,
        maxParticipants,
        emptyTimeout,
        moderatorId: moderatorId,
      );

  Future<Map<String, dynamic>> createScheduledAudioRoom({
    required String projectId,
    required String clientRoomId,
    required String startAt,
    required QriibRoomMetadata metadata,
    Object? maxParticipants,
    Object? emptyTimeout,
  }) =>
      _createRoom(
        '/rooms/create_schedule_audio_room',
        projectId,
        clientRoomId,
        metadata,
        null,
        maxParticipants,
        emptyTimeout,
        startAt: startAt,
      );

  Future<Map<String, dynamic>> createScheduledVideoRoom({
    required String projectId,
    required String clientRoomId,
    required String startAt,
    required QriibRoomMetadata metadata,
    Object? maxParticipants,
    Object? emptyTimeout,
  }) =>
      _createRoom(
        '/rooms/create_schedule_video_room',
        projectId,
        clientRoomId,
        metadata,
        null,
        maxParticipants,
        emptyTimeout,
        startAt: startAt,
      );

  Future<Map<String, dynamic>> endRoom(String roomId) =>
      _request('POST', '/rooms/end_room', data: {'room_id': roomId});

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

  Future<Map<String, dynamic>> getActiveRoomInfo(String roomId) =>
      _request('GET', '/rooms/get_active_room_info',
          query: {'room_id': roomId});

  Future<Map<String, dynamic>> getActiveRoomsInfo() =>
      _request('GET', '/rooms/get_active_rooms_info');

  Future<Map<String, dynamic>> joinRoom({
    required String roomId,
    required QriibUserInfo userInfo,
  }) =>
      _request('POST', '/rooms/join_room', data: {
        'room_id': roomId,
        'user_info': userInfo.toJson(),
      });

  Future<Map<String, dynamic>> getRoomStatus(String roomId) =>
      _request('GET', '/rooms/room_status', query: {'room_id': roomId});

  Future<Map<String, dynamic>> startScheduledRoom(String roomId,
          {String? name}) =>
      _request('POST', '/rooms/start_schedule_room', data: {
        'room_id': roomId,
        if (name != null) 'name': name,
      });

  Future<Map<String, dynamic>> _createRoom(
    String path,
    String projectId,
    String clientRoomId,
    QriibRoomMetadata metadata,
    String? name,
    Object? maxParticipants,
    Object? emptyTimeout, {
    String? startAt,
    String? moderatorId,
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
