import 'package:flutter_test/flutter_test.dart';
import 'package:qriib_wiisaal/qriib_meet.dart' as old;
import 'package:qriib_wiisaal/qriib_wiisaal.dart' as canonical;

void main() {
  test('legacy barrel exports the canonical API types', () {
    expect(old.QriibMeetClient, same(canonical.QriibMeetClient));
    expect(old.QriibMeetingConfiguration,
        same(canonical.QriibMeetingConfiguration));
    expect(old.QriibMeetingSession, same(canonical.QriibMeetingSession));
    expect(old.QriibRooms, same(canonical.QriibRooms));
  });
}
