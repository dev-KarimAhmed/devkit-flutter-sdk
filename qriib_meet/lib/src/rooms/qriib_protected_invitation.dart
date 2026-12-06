/// Access rules applied by Devkit when a protected invitation is redeemed.
enum QriibProtectedInvitationAccessMode {
  accessControlledLink('access_controlled_link'),
  recipientRestrictedLink('recipient_restricted_link');

  const QriibProtectedInvitationAccessMode(this.wireValue);
  final String wireValue;
}

enum QriibProtectedInvitationRole { moderator, attendee }

/// Identity supplied by the application's verified session, with no role override.
class QriibProtectedInvitationUserInfo {
  const QriibProtectedInvitationUserInfo({
    required this.externalUserId,
    required this.name,
    this.userMetadata,
  });

  final String externalUserId;
  final String name;
  final Map<String, dynamic>? userMetadata;

  Map<String, dynamic> toJson() {
    _nonblank(externalUserId, 'externalUserId', maxLength: 255);
    _nonblank(name, 'name', maxLength: 255);
    for (final key in ['role', 'participant_role', 'is_admin', 'is_hidden']) {
      if (userMetadata?.containsKey(key) ?? false) {
        throw ArgumentError('Redemption cannot override privileges.');
      }
    }
    return {
      'external_user_id': externalUserId,
      'name': name,
      if (userMetadata != null) 'user_metadata': userMetadata,
    };
  }
}

void _nonblank(String value, String field, {int? maxLength}) {
  if (value.trim().isEmpty ||
      (maxLength != null && value.runes.length > maxLength)) {
    throw ArgumentError('$field must be non-blank'
        '${maxLength == null ? '.' : ' and at most $maxLength characters.'}');
  }
}

Map<String, dynamic> createProtectedInvitationBody({
  required String projectId,
  required String roomId,
  required QriibProtectedInvitationAccessMode accessMode,
  required QriibProtectedInvitationRole participantRole,
  String? recipientExternalUserId,
  String? expiresAt,
  bool? oneTimeUsage,
}) {
  _nonblank(projectId, 'projectId');
  _nonblank(roomId, 'roomId');
  if (accessMode ==
      QriibProtectedInvitationAccessMode.recipientRestrictedLink) {
    if (recipientExternalUserId == null) {
      throw ArgumentError('recipientExternalUserId is required.');
    }
    _nonblank(recipientExternalUserId, 'recipientExternalUserId',
        maxLength: 255);
  } else if (recipientExternalUserId != null) {
    throw ArgumentError(
        'Do not supply a recipient for access_controlled_link.');
  }
  if (oneTimeUsage == true) {
    throw ArgumentError('Protected invitations are reusable.');
  }
  if (expiresAt != null) _nonblank(expiresAt, 'expiresAt');
  return {
    'project_id': projectId,
    'room_id': roomId,
    'access_mode': accessMode.wireValue,
    'participant_role': participantRole.name,
    if (recipientExternalUserId != null)
      'recipient_external_user_id': recipientExternalUserId,
    if (expiresAt != null) 'expires_at': expiresAt,
    if (oneTimeUsage != null) 'one_time_usage': oneTimeUsage,
  };
}

Map<String, dynamic> redeemProtectedInvitationBody({
  required String projectId,
  required String roomId,
  required String token,
  required QriibProtectedInvitationUserInfo userInfo,
}) {
  _nonblank(projectId, 'projectId');
  _nonblank(roomId, 'roomId');
  _nonblank(token, 'token');
  return {
    'project_id': projectId,
    'room_id': roomId,
    'token': token,
    'user_info': userInfo.toJson(),
  };
}
