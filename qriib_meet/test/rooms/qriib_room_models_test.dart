import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

void main() {
  test('room metadata writes the V4 metadata shape', () {
    const metadata = QriibRoomMetadata(
      roomTitle: 'Daily',
      welcomeMessage: 'Welcome',
      roomDuration: 60,
    );

    expect(metadata.toJson(), {
      'room_title': 'Daily',
      'welcome_message': 'Welcome',
      'room_features': {'room_duration': 60},
    });
  });

  test('user info writes its role in user metadata', () {
    const user = QriibUserInfo(
      name: 'Ada',
      role: 'attendee',
      isAdmin: false,
      isHidden: false,
    );

    expect(user.toJson(), {
      'name': 'Ada',
      'is_admin': false,
      'is_hidden': false,
      'user_metadata': {'role': 'attendee'},
    });
  });

  test('authenticated user info preserves exact identity and rejoin metadata',
      () {
    const user = QriibAuthenticatedUserInfo(
      name: 'Amina Hassan',
      externalUserId: ' employee-8271 ',
      userMetadata: QriibAuthenticatedUserMetadata(
        role: QriibAuthenticatedRole.moderator,
        recordWebcam: false,
        lockSettings: {'lock_microphone': false},
        profilePic: '',
        clearNonVerbal: true,
      ),
    );

    expect(user.toJson(), {
      'name': 'Amina Hassan',
      'external_user_id': ' employee-8271 ',
      'user_metadata': {
        'role': 'moderator',
        'lock_settings': {'lock_microphone': false},
        'record_webcam': false,
        'profile_pic': '',
        'non_verbal': null,
      },
    });
  });

  test('authenticated user info omits optional metadata and validates bounds',
      () {
    const omitted = QriibAuthenticatedUserInfo(
      name: 'Amina',
      externalUserId: 'u1',
      userMetadata: QriibAuthenticatedUserMetadata(
        role: QriibAuthenticatedRole.attendee,
      ),
    );
    expect(omitted.toJson(), {
      'name': 'Amina',
      'external_user_id': 'u1',
      'user_metadata': {'role': 'attendee'},
    });

    expect(
      () => QriibAuthenticatedUserInfo(
        name: 'Amina',
        externalUserId: '🎉' * 256,
      ).toJson(),
      throwsArgumentError,
    );
    expect(
      () => QriibAuthenticatedUserMetadata(preferredLang: 'a' * 36).toJson(),
      throwsArgumentError,
    );
    expect(
      () => const QriibAuthenticatedUserMetadata(
        nonVerbal: QriibNonVerbalStatus.away,
        clearNonVerbal: true,
      ).toJson(),
      throwsArgumentError,
    );
  });
}
