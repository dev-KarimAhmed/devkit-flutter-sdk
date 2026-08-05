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
}
