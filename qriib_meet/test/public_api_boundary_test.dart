import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('production library has no VCloud package import', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));

    for (final file in files) {
      expect(
        file.readAsStringSync(),
        isNot(contains('package:vcloud')),
        reason: file.path,
      );
    }
  });

  test('public library exposes Qriib APIs without the retired tool', () {
    final publicLibrary = File('lib/qriib_meet.dart').readAsStringSync();

    expect(publicLibrary, isNot(contains('meet_tool')));
    expect(publicLibrary.toLowerCase(), isNot(contains('qriibkit')));
    expect(publicLibrary.toLowerCase(), isNot(contains('livekit')));
    expect(publicLibrary.toLowerCase(), isNot(contains('webrtc')));
  });

  test('production sources do not import the retired meeting tool', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));

    for (final file in files) {
      expect(
        file.readAsStringSync(),
        isNot(contains('package:meet_tool')),
        reason: file.path,
      );
    }
  });

  test('published manifest has no local package dependency', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();

    expect(pubspec, isNot(contains('path: ../')));
    expect(pubspec, isNot(contains('git:')));
    expect(pubspec, isNot(contains('meet_tool:')));
  });
}
