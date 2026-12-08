import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';
import 'package:qriib_wiisaal/src/http/sdk_version.dart';

void main() {
  test('release metadata agrees across package, example and native pod', () {
    final package =
        loadYaml(File('pubspec.yaml').readAsStringSync()) as YamlMap;
    final example =
        loadYaml(File('example/pubspec.yaml').readAsStringSync()) as YamlMap;
    final version = package['version'] as String;
    expect(qriibSdkHeader, 'qriib_meet-flutter/$version');
    expect(version, '1.0.0');
    expect((example['dependencies'] as YamlMap)['qriib_wiisaal'], '^$version');
    expect(File('ios/qriib_wiisaal.podspec').readAsStringSync(),
        contains("spec.version = '$version'"));
    expect(File('CHANGELOG.md').readAsLinesSync().first, '## $version');
  });

  test('release documentation has no unresolved merge markers', () {
    final files = [
      File('README.md'),
      File('CHANGELOG.md'),
      File('example/README.md'),
      ...Directory('doc').listSync().whereType<File>(),
    ];
    for (final file in files) {
      expect(
          file.readAsStringSync(),
          isNot(
              matches(RegExp(r'^(<<<<<<<|=======|>>>>>>>)', multiLine: true))),
          reason: file.path);
    }
  });

  test('public guides exclude internal workflow details and have valid fences',
      () {
    final files = [
      File('README.md'),
      File('CHANGELOG.md'),
      File('example/README.md'),
      ...Directory('doc').listSync().whereType<File>(),
    ];
    for (final file in files) {
      final text = file.readAsStringSync();
      for (final internalText in [
        'without-whiteboard',
        'package-quality.md',
        'Until 0.3.0 is published',
      ]) {
        expect(text, isNot(contains(internalText)), reason: file.path);
      }
      var insideFence = false;
      for (final line in text.split('\n')) {
        if (!line.startsWith('```')) continue;
        if (insideFence) {
          expect(line.trim(), '```',
              reason: '${file.path}: invalid closing fence');
        }
        insideFence = !insideFence;
      }
      expect(insideFence, isFalse, reason: '${file.path}: unclosed code fence');
    }
    expect(File('README.md').readAsLinesSync().join('\n'),
        contains('```yaml\ndependencies:\n  qriib_wiisaal: ^1.0.0\n```'));
    expect(File('doc/package-quality.md').existsSync(), isFalse);
    expect(File('.pubignore').readAsLinesSync(), contains('/maintenance/'));
  });

  test('README local links resolve and user guides are publishable', () {
    final readme = File('README.md').readAsStringSync();
    for (final match in RegExp(r'\]\(([^)]+)\)').allMatches(readme)) {
      final link = match.group(1)!;
      if (link.contains('://') || link.startsWith('#')) continue;
      expect(FileSystemEntity.typeSync(link.split('#').first),
          isNot(FileSystemEntityType.notFound),
          reason: link);
    }
    expect(readme, contains('doc/troubleshooting.md#'));
    expect(File('.pubignore').readAsStringSync().split('\n'),
        isNot(contains('/doc/')));
  });
}
