import '../../data/models/whiteboard_config_update_request.dart';
import '../../data/models/whiteboard_config_update_response.dart';
import '../../data/models/whiteboard_token_request.dart';
import '../../data/models/whiteboard_token_response.dart';

abstract class WhiteboardRepository {
  /// Generate whiteboard JWT token
  Future<WhiteboardTokenResponse> generateToken(
    WhiteboardTokenRequest request,
  );

  /// Update whiteboard configuration
  Future<WhiteboardConfigUpdateResponse> updateConfig(
    WhiteboardConfigUpdateRequest request,
  );

  /// Lock a specific user's whiteboard
  Future<void> lockUserWhiteboard({
    required String roomId,
    required String userIdentity,
  });

  /// Unlock a specific user's whiteboard
  Future<void> unlockUserWhiteboard({
    required String roomId,
    required String userIdentity,
  });

  /// Lock whiteboard for entire room
  Future<void> lockRoomWhiteboard(String roomId);

  /// Unlock whiteboard for entire room
  Future<void> unlockRoomWhiteboard(String roomId);
}
