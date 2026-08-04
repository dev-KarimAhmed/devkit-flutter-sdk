import 'package:vcloud/vcloud.dart';

/// Thin facade over the V.cloud room resource.
class QriibRooms {
  const QriibRooms(this.delegate);

  final RoomsResource delegate;

  Future<Map<String, dynamic>> createInvitationLink({
    required String roomId,
    required V4InvitationRole role,
  }) =>
      delegate.createInvitationLink(roomId: roomId, role: role);

  Future<Map<String, dynamic>> createQuickAudioRoom({
    required String projectId,
    required String clientRoomId,
    required V4RoomMetadata metadata,
    String? name,
    String? moderatorId,
    Object? maxParticipants,
    Object? emptyTimeout,
  }) =>
      delegate.createQuickAudioRoom(
        projectId: projectId,
        clientRoomId: clientRoomId,
        metadata: metadata,
        name: name,
        moderatorId: moderatorId,
        maxParticipants: maxParticipants,
        emptyTimeout: emptyTimeout,
      );

  Future<Map<String, dynamic>> createQuickVideoRoom({
    required String projectId,
    required String clientRoomId,
    required V4RoomMetadata metadata,
    String? name,
    String? moderatorId,
    Object? maxParticipants,
    Object? emptyTimeout,
  }) =>
      delegate.createQuickVideoRoom(
        projectId: projectId,
        clientRoomId: clientRoomId,
        metadata: metadata,
        name: name,
        moderatorId: moderatorId,
        maxParticipants: maxParticipants,
        emptyTimeout: emptyTimeout,
      );

  Future<Map<String, dynamic>> createScheduledAudioRoom({
    required String projectId,
    required String clientRoomId,
    required String startAt,
    required V4RoomMetadata metadata,
    Object? maxParticipants,
    Object? emptyTimeout,
  }) =>
      delegate.createScheduledAudioRoom(
        projectId: projectId,
        clientRoomId: clientRoomId,
        startAt: startAt,
        metadata: metadata,
        maxParticipants: maxParticipants,
        emptyTimeout: emptyTimeout,
      );

  Future<Map<String, dynamic>> createScheduledVideoRoom({
    required String projectId,
    required String clientRoomId,
    required String startAt,
    required V4RoomMetadata metadata,
    Object? maxParticipants,
    Object? emptyTimeout,
  }) =>
      delegate.createScheduledVideoRoom(
        projectId: projectId,
        clientRoomId: clientRoomId,
        startAt: startAt,
        metadata: metadata,
        maxParticipants: maxParticipants,
        emptyTimeout: emptyTimeout,
      );

  Future<Map<String, dynamic>> endRoom(String roomId) =>
      delegate.endRoom(roomId);

  Future<EndRoomResponse> endRoomResponse(String roomId) =>
      delegate.endRoomResponse(roomId);

  Future<Map<String, dynamic>> fetchPastRooms({
    List<String>? roomIds,
    int? from,
    int? limit,
    V4PastRoomsOrder? orderBy,
  }) =>
      delegate.fetchPastRooms(
        roomIds: roomIds,
        from: from,
        limit: limit,
        orderBy: orderBy,
      );

  Future<Map<String, dynamic>> getActiveRoomInfo(String roomId) =>
      delegate.getActiveRoomInfo(roomId);

  Future<Map<String, dynamic>> getActiveRoomsInfo() =>
      delegate.getActiveRoomsInfo();

  Future<Map<String, dynamic>> joinRoom({
    required String roomId,
    required V4UserInfo userInfo,
  }) =>
      delegate.joinRoom(roomId: roomId, userInfo: userInfo);

  Future<JoinRoomResponse> joinRoomResponse({
    required String roomId,
    required V4UserInfo userInfo,
  }) =>
      delegate.joinRoomResponse(roomId: roomId, userInfo: userInfo);

  Future<Map<String, dynamic>> getRoomStatus(String roomId) =>
      delegate.getRoomStatus(roomId);

  Future<Map<String, dynamic>> startScheduledRoom(String roomId,
          {String? name}) =>
      delegate.startScheduledRoom(roomId, name: name);

  Future<StartScheduledRoomResponse> startScheduledRoomResponse(
    String roomId, {
    String? name,
  }) =>
      delegate.startScheduledRoomResponse(roomId, name: name);
}
