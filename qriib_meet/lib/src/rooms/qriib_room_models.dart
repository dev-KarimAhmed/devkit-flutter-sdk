/// Display metadata serialized into a Qriib create-room request.
///
/// Values are forwarded without local validation; service constraints apply.
class QriibRoomMetadata {
  /// Stores a title with optional welcome text and service-defined duration.
  ///
  /// Null optional values are omitted from [toJson].
  const QriibRoomMetadata({
    required this.roomTitle,
    this.welcomeMessage,
    this.roomDuration,
  });

  /// Title serialized as `room_title`.
  final String roomTitle;

  /// Welcome text serialized as `welcome_message`. Required for quick video rooms.
  final String? welcomeMessage;

  /// Optional value serialized as `room_features.room_duration`.
  ///
  /// Interpretation and allowed values are defined by the API. This facade
  /// does not convert units or enforce a local meeting timeout.
  final int? roomDuration;

  /// Builds an API payload, omitting unset optional fields.
  Map<String, dynamic> toJson() => {
        'room_title': roomTitle,
        if (welcomeMessage != null) 'welcome_message': welcomeMessage,
        if (roomDuration != null)
          'room_features': {'room_duration': roomDuration},
      };
}

/// Participant identity and requested attributes for the join-room endpoint.
///
/// The service decides whether the requested role and flags are permitted;
/// constructing this object does not grant privileges.
class QriibUserInfo {
  /// Stores a display name with optional role, administrator, and hidden flags.
  ///
  /// Null optional values are omitted, rather than sent as false or empty.
  const QriibUserInfo({
    required this.name,
    this.role,
    this.isAdmin,
    this.isHidden,
  });

  /// Participant name serialized as `name`.
  final String name;

  /// Free-form value serialized as `user_metadata.role`, when provided.
  ///
  /// This is separate from the invitation endpoint's [QriibInvitationRole].
  final String? role;

  /// Requested `is_admin` flag; null leaves the field out of the request.
  final bool? isAdmin;

  /// Requested `is_hidden` flag; null leaves the field out of the request.
  final bool? isHidden;

  /// Builds the join-room `user_info` payload without validating its values.
  /// Explicit false values are retained.
  Map<String, dynamic> toJson() => {
        'name': name,
        if (isAdmin != null) 'is_admin': isAdmin,
        if (isHidden != null) 'is_hidden': isHidden,
        if (role != null) 'user_metadata': {'role': role},
      };
}

/// Role values serialized by the invitation-link endpoint.
///
/// Actual invitation permissions are determined by the service.
enum QriibInvitationRole {
  /// Requests an invitation with the `admin` role.
  admin,

  /// Requests an invitation with the `attendee` role.
  attendee
}

/// Ordering sent as `ASC` or `DESC` to the past-rooms endpoint.
enum QriibPastRoomsOrder {
  /// Requests ascending ordering according to the service's sort criteria.
  asc,

  /// Requests descending ordering according to the service's sort criteria.
  desc
}

/// Access policy for a reusable protected invitation.
enum QriibProtectedInvitationAccessMode {
  accessControlledLink('access_controlled_link'),
  recipientRestrictedLink('recipient_restricted_link');

  const QriibProtectedInvitationAccessMode(this.wireValue);
  final String wireValue;
}

/// Role assigned when a protected invitation is created.
enum QriibProtectedInvitationRole { moderator, attendee }

/// Participant identity supplied by a trusted backend at redemption.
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
    if (externalUserId.trim().isEmpty || externalUserId.runes.length > 255) {
      throw ArgumentError(
          'externalUserId must contain 1–255 characters and be non-blank.');
    }
    if (name.trim().isEmpty || name.runes.length > 255) {
      throw ArgumentError(
          'name must contain 1–255 characters and be non-blank.');
    }
    const privilegeFields = {
      'role',
      'participant_role',
      'is_admin',
      'is_hidden'
    };
    if (userMetadata?.keys.any(privilegeFields.contains) ?? false) {
      throw ArgumentError('Redemption cannot override invitation privileges.');
    }
    return {
      'external_user_id': externalUserId,
      'name': name,
      if (userMetadata != null) 'user_metadata': userMetadata,
    };
  }
}

/// Supported role values for authenticated join and rejoin.
enum QriibAuthenticatedRole {
  /// Requests the `host` role.
  host,

  /// Requests the `moderator` role.
  moderator,

  /// Requests the `attendee` role.
  attendee,
}

/// Supported non-verbal status values for authenticated join and rejoin.
enum QriibNonVerbalStatus {
  /// Indicates `yes`.
  yes,

  /// Indicates `no`.
  no,

  /// Indicates `slower`.
  slower,

  /// Indicates `faster`.
  faster,

  /// Indicates `away`.
  away,

  /// Indicates `brb`.
  brb,
}

/// Optional metadata sent on authenticated join or selectively updated on rejoin.
///
/// Omitted fields are excluded from [toJson] so existing tool values are
/// preserved on rejoin. Set [clearNonVerbal] to `true` (with [nonVerbal]
/// null) to explicitly send `"non_verbal": null`, or pass `profilePic: ''`
/// to clear the profile picture.
class QriibAuthenticatedUserMetadata {
  /// Creates metadata overrides for authenticated join or rejoin.
  const QriibAuthenticatedUserMetadata({
    this.role,
    this.preferredLang,
    this.lockSettings,
    this.recordWebcam,
    this.isPresenter,
    this.raisedHand,
    this.waitForApproval,
    this.profilePic,
    this.nonVerbal,
    this.clearNonVerbal = false,
  });

  /// Requested participant role (`host`, `moderator`, or `attendee`).
  final QriibAuthenticatedRole? role;

  /// Non-blank preferred language code of at most 35 characters.
  final String? preferredLang;

  /// Boolean lock overrides keyed by lock setting name.
  final Map<String, bool>? lockSettings;

  /// Optional webcam recording flag override.
  final bool? recordWebcam;

  /// Optional presenter flag override.
  final bool? isPresenter;

  /// Optional raised-hand flag override.
  final bool? raisedHand;

  /// Optional waiting-room approval flag override.
  final bool? waitForApproval;

  /// Optional profile picture string; pass `""` to explicitly clear it.
  final String? profilePic;

  /// Optional non-verbal status; omit when preserving current tool state.
  final QriibNonVerbalStatus? nonVerbal;

  /// When `true`, explicitly serializes `"non_verbal": null` to clear status.
  final bool clearNonVerbal;

  /// Validates fields and serializes only explicitly supplied entries.
  Map<String, dynamic> toJson() {
    if (clearNonVerbal && nonVerbal != null) {
      throw ArgumentError(
          'Cannot set both nonVerbal and clearNonVerbal: true.');
    }
    if (preferredLang != null &&
        (preferredLang!.trim().isEmpty || preferredLang!.runes.length > 35)) {
      throw ArgumentError.value(
        preferredLang,
        'preferredLang',
        'Must be a non-blank string of at most 35 characters.',
      );
    }
    return <String, dynamic>{
      if (role != null) 'role': role!.name,
      if (preferredLang != null) 'preferred_lang': preferredLang,
      if (lockSettings != null)
        'lock_settings': Map<String, bool>.from(lockSettings!),
      if (recordWebcam != null) 'record_webcam': recordWebcam,
      if (isPresenter != null) 'is_presenter': isPresenter,
      if (raisedHand != null) 'raised_hand': raisedHand,
      if (waitForApproval != null) 'wait_for_approval': waitForApproval,
      if (profilePic != null) 'profile_pic': profilePic,
      if (nonVerbal != null)
        'non_verbal': nonVerbal!.name
      else if (clearNonVerbal)
        'non_verbal': null,
    };
  }
}

/// Verified identity payload for `POST /api/v4/rooms/join_authenticated`.
///
/// Populate [externalUserId] and any privileged metadata from a trusted backend
/// session rather than unverified client input.
class QriibAuthenticatedUserInfo {
  /// Creates an authenticated participant identity payload.
  const QriibAuthenticatedUserInfo({
    required this.name,
    required this.externalUserId,
    this.userMetadata,
  });

  /// Display name required on every join and rejoin.
  final String name;

  /// Stable non-blank user identifier (at most 255 characters), matched verbatim.
  final String externalUserId;

  /// Optional metadata applied on join or selectively updated on rejoin.
  final QriibAuthenticatedUserMetadata? userMetadata;

  /// Validates and builds the `user_info` JSON map without trimming identifiers.
  Map<String, dynamic> toJson() {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'Must be a non-blank string.');
    }
    if (externalUserId.trim().isEmpty || externalUserId.runes.length > 255) {
      throw ArgumentError.value(
        externalUserId,
        'externalUserId',
        'Must be a non-blank string of at most 255 characters.',
      );
    }
    return <String, dynamic>{
      'name': name,
      'external_user_id': externalUserId,
      if (userMetadata != null) 'user_metadata': userMetadata!.toJson(),
    };
  }
}
