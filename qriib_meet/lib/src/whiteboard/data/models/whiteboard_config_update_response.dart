class WhiteboardConfigUpdateResponse {
  final bool success;
  final String? targetedRoom;
  final String? targetedUser;

  WhiteboardConfigUpdateResponse({
    required this.success,
    this.targetedRoom,
    this.targetedUser,
  });

  factory WhiteboardConfigUpdateResponse.fromJson(Map<String, dynamic> json) {
    return WhiteboardConfigUpdateResponse(
      success: json['success'] as bool? ?? false,
      targetedRoom: json['targetedRoom'] as String?,
      targetedUser: json['targetedUser'] as String?,
    );
  }
}
