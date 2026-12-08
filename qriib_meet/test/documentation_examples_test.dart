import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_wiisaal.dart';

void main() {
  test('documented joining example matches its compilable source', () {
    final markdown = File('example/example.md').readAsLinesSync().join('\n');
    final snippet =
        RegExp(r'```dart\n([\s\S]*?)\n```').firstMatch(markdown)!.group(1)!;
    final source = File('example/lib/join_meeting_example.dart')
        .readAsLinesSync()
        .join('\n');
    expect(snippet.trim(), source.trim());
  });

  test('room models are available through the public library', () {
    const metadata = QriibRoomMetadata(roomTitle: 'Team meeting');
    const user = QriibUserInfo(name: 'Example participant');
    expect(metadata.toJson()['room_title'], 'Team meeting');
    expect(user.toJson()['name'], 'Example participant');
    expect(QriibInvitationRole.attendee.name, 'attendee');
  });
}
