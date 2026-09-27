// Enforces the Compass layering rule: UI code talks to view models and
// repositories, never to services (data sources) directly.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Iterable<File> _dartFiles(String path) => Directory(path)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'));

void main() {
  test('no file under lib/ui imports lib/data/services', () {
    final offenders = [
      for (final file in _dartFiles('lib/ui'))
        if (file.readAsStringSync().contains('data/services/')) file.path,
    ];

    expect(offenders, isEmpty, reason: 'UI must go through repositories');
  });

  test('no file under lib/ui/**/widgets imports a repository', () {
    final offenders = [
      for (final file in _dartFiles('lib/ui'))
        if (file.path.contains('/widgets/') &&
            file.readAsStringSync().contains('data/repositories/'))
          file.path,
    ];

    expect(offenders, isEmpty, reason: 'Widgets must go through view models');
  });

  test('lib/domain imports nothing from data or ui', () {
    final offenders = [
      for (final file in _dartFiles('lib/domain'))
        if (RegExp(r"import '.*(data|ui)/").hasMatch(file.readAsStringSync()))
          file.path,
    ];

    expect(offenders, isEmpty);
  });
}
