import '../../data/datasources/whiteboard_remote_datasource.dart';
import '../../data/models/whiteboard_config_update_request.dart';
import '../../data/models/whiteboard_config_update_response.dart';
import '../../data/models/whiteboard_token_request.dart';
import '../../data/models/whiteboard_token_response.dart';
import '../../domain/repositories/whiteboard_repository.dart';

class WhiteboardRepositoryImpl implements WhiteboardRepository {
  final WhiteboardRemoteDataSource _remoteDataSource;

  WhiteboardRepositoryImpl({
    required WhiteboardRemoteDataSource remoteDataSource,
  }) : _remoteDataSource = remoteDataSource;

  @override
  Future<WhiteboardTokenResponse> generateToken(
    WhiteboardTokenRequest request,
  ) async {
    return _remoteDataSource.generateToken(request);
  }

  @override
  Future<WhiteboardConfigUpdateResponse> updateConfig(
    WhiteboardConfigUpdateRequest request,
  ) {
    return _remoteDataSource.updateConfig(request);
  }

  @override
  Future<void> lockUserWhiteboard({
    required String roomId,
    required String userIdentity,
  }) async {
    await updateConfig(
      WhiteboardConfigUpdateRequest(
        roomId: roomId,
        identity: userIdentity,
        config: WhiteboardConfig(canEdit: false),
      ),
    );
  }

  @override
  Future<void> unlockUserWhiteboard({
    required String roomId,
    required String userIdentity,
  }) async {
    await updateConfig(
      WhiteboardConfigUpdateRequest(
        roomId: roomId,
        identity: userIdentity,
        config: WhiteboardConfig(canEdit: true),
      ),
    );
  }

  @override
  Future<void> lockRoomWhiteboard(String roomId) async {
    await updateConfig(
      WhiteboardConfigUpdateRequest(
        roomId: roomId,
        config: WhiteboardConfig(canEdit: false),
      ),
    );
  }

  @override
  Future<void> unlockRoomWhiteboard(String roomId) async {
    await updateConfig(
      WhiteboardConfigUpdateRequest(
        roomId: roomId,
        config: WhiteboardConfig(canEdit: true),
      ),
    );
  }
}
