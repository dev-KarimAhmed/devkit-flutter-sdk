import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

bool _hasLocalPathDependency(String pubspec) {
  final document = loadYaml(pubspec);
  if (document is! YamlMap) return false;

  return const [
    'dependencies',
    'dev_dependencies',
    'dependency_overrides',
  ].any((section) {
    final dependencies = document[section];
    if (dependencies is! YamlMap) return false;

    return dependencies.values.any(
      (source) => source is YamlMap && source.containsKey('path'),
    );
  });
}

bool _hasGitDependency(String pubspec) {
  final document = loadYaml(pubspec);
  if (document is! YamlMap) return false;

  return const [
    'dependencies',
    'dev_dependencies',
    'dependency_overrides',
  ].any((section) {
    final dependencies = document[section];
    if (dependencies is! YamlMap) return false;

    return dependencies.values.any(
      (source) => source is YamlMap && source.containsKey('git'),
    );
  });
}

Set<String> _dependencyNames(String pubspec) {
  final document = loadYaml(pubspec);
  if (document is! YamlMap) return const {};

  return {
    for (final section in const [
      'dependencies',
      'dev_dependencies',
      'dependency_overrides',
    ])
      if (document[section] case final YamlMap dependencies)
        ...dependencies.keys.map((name) => name.toString()),
  };
}

List<File> _dartFilesUnder(String path) {
  final directory = Directory(path);
  if (!directory.existsSync()) return const [];

  return directory
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .toList();
}

void main() {
  test('dependency policy permits the hosted path package', () {
    const hostedPathDependency = '''
dependencies:
  path: ^1.9.1
''';

    expect(_hasLocalPathDependency(hostedPathDependency), isFalse);
  });

  test('dependency policy rejects a four-space-indented path source', () {
    const localPathDependency = '''
dependencies:
  qriibkit:
    path: ../qriibkit
''';

    expect(_hasLocalPathDependency(localPathDependency), isTrue);
  });

  test('dependency policy rejects a quoted local path source', () {
    const quotedLocalPathDependency = '''
dependencies:
    qriibkit:
        "path": ../qriibkit
''';

    expect(_hasLocalPathDependency(quotedLocalPathDependency), isTrue);
  });

  test('dependency policy rejects a Git source', () {
    const gitDependency = '''
dependencies:
  media_engine:
    git: https://example.invalid/media_engine.git
''';

    expect(_hasGitDependency(gitDependency), isTrue);
  });

  test('published manifest uses no forbidden dependency package or source', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final dependencyNames = _dependencyNames(pubspec);

    expect(dependencyNames, isNot(contains('livekit_client')));
    expect(dependencyNames, isNot(contains('vcloud')));
    expect(_hasLocalPathDependency(pubspec), isFalse);
    expect(_hasGitDependency(pubspec), isFalse);
    expect(pubspec, contains('flutter_webrtc:'));
  });

  test('Flutter minimum matches the pinned Android surface callback API', () {
    final pubspec =
        loadYaml(File('pubspec.yaml').readAsStringSync()) as YamlMap;
    final environment = pubspec['environment'] as YamlMap;
    final dependencies = pubspec['dependencies'] as YamlMap;

    // onSurfaceCleanup was introduced in Flutter 3.29. Keep this contract
    // explicit until a native-tested dependency migration replaces it.
    expect(environment['flutter'], '>=3.29.0');
    expect(dependencies['flutter_webrtc'], '>=1.2.1 <1.3.0');
    expect(File('README.md').readAsStringSync(), contains('Flutter >=3.29.0'));
  });

  test('package Dart sources contain no forbidden package imports', () {
    final source = [
      ..._dartFilesUnder('lib'),
      ..._dartFilesUnder('test'),
      ..._dartFilesUnder('example/lib'),
      ..._dartFilesUnder('example/test'),
    ].map((file) => file.readAsStringSync()).join('\n');

    expect(source, isNot(matches(RegExp(r'package:(livekit_client|vcloud)/'))));
  });

  test(
      'example is present and imports qriib_wiisaal only through its public barrel',
      () {
    final exampleFiles = _dartFilesUnder('example/lib');
    final qriibImports = <RegExpMatch>[];

    expect(exampleFiles, isNotEmpty,
        reason: 'Generate the Flutter example host.');
    for (final file in exampleFiles) {
      final source = file.readAsStringSync();
      final fileQriibImports = RegExp(
        r'''import\s+['"]package:qriib_wiisaal/([^'"]+)['"]''',
      ).allMatches(source).toList();
      qriibImports.addAll(fileQriibImports);

      for (final import in fileQriibImports) {
        expect(
          import.group(1),
          'qriib_wiisaal.dart',
          reason: '${file.path} must use only the public package barrel.',
        );
      }
      expect(
        source,
        isNot(matches(
            RegExp(r'package:(flutter_webrtc|livekit_client|vcloud)/'))),
      );
    }
    expect(qriibImports, isNotEmpty, reason: 'Exercise the qriib_wiisaal API.');
  });

  test('example resolves qriib_wiisaal without a path or Git dependency', () {
    final pubspec = File('example/pubspec.yaml').readAsStringSync();

    expect(_dependencyNames(pubspec), contains('qriib_wiisaal'));
    expect(_hasLocalPathDependency(pubspec), isFalse);
    expect(_hasGitDependency(pubspec), isFalse);
  });

  test('example iOS host enables camera and microphone permissions', () {
    final podfile = File('example/ios/Podfile').readAsStringSync();

    expect(podfile, contains('PERMISSION_CAMERA=1'));
    expect(podfile, contains('PERMISSION_MICROPHONE=1'));
  });
}
