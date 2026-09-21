import '../repositories/whiteboard_repository.dart';

/// Service class for whiteboard operations
class WhiteboardService {
  final WhiteboardRepository _repository;

  WhiteboardService(this._repository);

  /// Lock a specific user's whiteboard
  Future<void> lockUserWhiteboard({
    required String roomId,
    required String userIdentity,
  }) async {
    await _repository.lockUserWhiteboard(
      roomId: roomId,
      userIdentity: userIdentity,
    );
  }

  /// Unlock a specific user's whiteboard
  Future<void> unlockUserWhiteboard({
    required String roomId,
    required String userIdentity,
  }) async {
    await _repository.unlockUserWhiteboard(
      roomId: roomId,
      userIdentity: userIdentity,
    );
  }

  /// Lock whiteboard for entire room
  Future<void> lockRoomWhiteboard(String roomId) async {
    await _repository.lockRoomWhiteboard(roomId);
  }

  /// Unlock whiteboard for entire room
  Future<void> unlockRoomWhiteboard(String roomId) async {
    await _repository.unlockRoomWhiteboard(roomId);
  }
}
