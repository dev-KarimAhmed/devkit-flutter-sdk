/// Metadata supplied when creating a room.
class QriibRoomMetadata {
  const QriibRoomMetadata({
    required this.roomTitle,
    this.welcomeMessage,
    this.roomDuration,
  });

  final String roomTitle;
  final String? welcomeMessage;
  final int? roomDuration;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'room_title': roomTitle,
        if (welcomeMessage != null) 'welcome_message': welcomeMessage,
        if (roomDuration != null)
          'room_features': <String, dynamic>{'room_duration': roomDuration},
      };
}

/// Participant data used to join a room.
class QriibUserInfo {
  const QriibUserInfo({
    required this.name,
    this.role,
    this.isAdmin,
    this.isHidden,
  });

  final String name;
  final String? role;
  final bool? isAdmin;
  final bool? isHidden;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        if (isAdmin != null) 'is_admin': isAdmin,
        if (isHidden != null) 'is_hidden': isHidden,
        if (role != null) 'user_metadata': <String, dynamic>{'role': role},
      };
}

enum QriibInvitationRole { host, moderator, attendee }

enum QriibPastRoomsOrder { asc, desc }
