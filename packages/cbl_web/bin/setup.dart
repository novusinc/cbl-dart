// ignore_for_file: avoid_print

import 'dart:io';

import 'package:yaml/yaml.dart';

/// Installation script for the Couchbase Lite JavaScript library.
///
/// Run with: `dart run cbl_web:setup`
///
/// Reads edition from the user's pubspec.yaml:
/// ```yaml
/// hooks:
///   user_defines:
///     cbl:
///       edition: community  # or 'enterprise'
/// ```
void main(List<String> args) async {
  print('Couchbase Lite Web Setup');
  print('=======================\n');

  // 1. Find and parse pubspec.yaml.
  final pubspecFile = _findPubspec();
  if (pubspecFile == null) {
    print('Error: Could not find pubspec.yaml.');
    exit(1);
  }

  final pubspec = loadYaml(pubspecFile.readAsStringSync()) as YamlMap;
  final edition = _readEdition(pubspec);
  print('Edition: $edition');

  // 2. Determine the npm package name.
  final npmPackage = edition == 'enterprise'
      ? '@couchbase/lite-js-ee'
      : '@couchbase/lite-js';
  print('NPM package: $npmPackage\n');

  // 3. Install via npm.
  print('Installing $npmPackage...');
  final npmResult = await Process.run(
    'npm',
    ['install', '--no-save', npmPackage],
    runInShell: true,
  );

  if (npmResult.exitCode != 0) {
    print('Error: npm install failed:');
    print(npmResult.stderr);
    print('\nMake sure npm is installed and available in your PATH.');
    exit(1);
  }

  // 4. Copy JS/WASM files to web/ directory.
  final webDir = Directory('web');
  if (!webDir.existsSync()) {
    webDir.createSync(recursive: true);
  }

  final nodeModulesDir = Directory('node_modules/$npmPackage/dist');
  if (!nodeModulesDir.existsSync()) {
    print('Error: Could not find dist directory in $npmPackage.');
    exit(1);
  }

  var copiedFiles = 0;
  for (final entity in nodeModulesDir.listSync()) {
    if (entity is File) {
      final name = entity.uri.pathSegments.last;
      if (name.endsWith('.js') || name.endsWith('.wasm')) {
        entity.copySync('${webDir.path}/$name');
        print('  Copied: $name');
        copiedFiles++;
      }
    }
  }

  if (copiedFiles == 0) {
    print('Warning: No JS/WASM files found in $npmPackage.');
  }

  print('\nSetup complete! $copiedFiles files copied to web/.');
  print('You can now run your Flutter web app with Couchbase Lite support.');
}

File? _findPubspec() {
  var dir = Directory.current;
  while (true) {
    final pubspec = File('${dir.path}/pubspec.yaml');
    if (pubspec.existsSync()) return pubspec;
    final parent = dir.parent;
    if (parent.path == dir.path) return null;
    dir = parent;
  }
}

String _readEdition(YamlMap pubspec) {
  try {
    final hooks = pubspec['hooks'] as YamlMap?;
    final userDefines = hooks?['user_defines'] as YamlMap?;
    final cbl = userDefines?['cbl'] as YamlMap?;
    final edition = cbl?['edition'] as String?;
    return edition ?? 'community';
  } catch (_) {
    return 'community';
  }
}
