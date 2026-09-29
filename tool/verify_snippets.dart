// Runs every code example that has an `expectedOutput` and fails if the real
// output differs. This is what makes "predict, then reveal" honest: the
// output shown in the app is the output the code actually produces. It also
// checks every find-the-mistake round against its validator (Python's json
// module for JSON, the W3C Nu HTML checker for HTML; see
// docs/contract.md).
//
// Usage: dart run tool/verify_snippets.dart [--only=dart,python,...]
// Toolchains that aren't installed are reported as skipped, and skips count
// as failures unless --allow-missing is passed (CI never passes it). HTML
// rounds need VNU_JAR set to the path of vnu.jar, and Java.
import 'dart:convert';
import 'dart:io';

import 'package:reading_good_code/domain/models/lesson.dart';

import 'snippets/mistake_checks.dart';
import 'snippets/output_runners.dart';
import 'snippets/process.dart';

enum _Outcome { ok, failed, skipped }

Future<void> main(List<String> args) async {
  final only = args
      .where((a) => a.startsWith('--only='))
      .expand((a) => a.substring('--only='.length).split(','))
      .toSet();
  final allowMissing = args.contains('--allow-missing');

  final csharpDir = Directory.systemTemp.createTempSync('csharp_');
  final runners =
      outputRunners(runProcess, CSharpProject(runProcess, csharpDir));
  final validators = {
    CodeLanguage.json: jsonValidator(runProcess),
    CodeLanguage.html:
        htmlValidator(runProcess, vnuJar: Platform.environment['VNU_JAR']),
  };

  final outcomes = <_Outcome>[];
  try {
    for (final lesson in _lessons()) {
      for (final section in lesson.sections) {
        final language = section.code?.language;
        if (language == null) continue;
        if (only.isNotEmpty && !only.contains(language.name)) continue;
        if (section.mistake != null) {
          outcomes.add(await _checkRound(section, validators[language]!));
        } else if (section.code!.expectedOutput != null) {
          outcomes.add(await _checkOutput(section, runners[language]));
        }
      }
    }
  } finally {
    csharpDir.deleteSync(recursive: true);
  }

  final failures = outcomes.where(
      (o) => o == _Outcome.failed || (o == _Outcome.skipped && !allowMissing));
  final checked = outcomes.where((o) => o != _Outcome.skipped).length;
  stdout.writeln('$checked snippet(s) checked, ${failures.length} failure(s)');
  exitCode = failures.isEmpty ? 0 : 1;
}

Iterable<Lesson> _lessons() => Directory('content/lessons')
    .listSync()
    .whereType<File>()
    .where((f) => f.path.endsWith('.json'))
    .map((f) => Lesson.fromJson(
        jsonDecode(f.readAsStringSync()) as Map<String, Object?>));

Future<_Outcome> _checkOutput(Section section, Runner? runner) async {
  final code = section.code!;
  final label = '${section.id} (${code.language.name})';
  if (runner == null) {
    stderr.writeln('FAIL $label: no runner for "${code.language.name}"');
    return _Outcome.failed;
  }
  final dir = Directory.systemTemp.createTempSync('snippet_');
  try {
    final result = await runner(dir, code.source);
    final expected = code.expectedOutput!;
    if (result.exitCode == 0 && result.stdout == expected) {
      stdout.writeln('ok   $label');
      return _Outcome.ok;
    }
    stderr
      ..writeln('FAIL $label, exit ${result.exitCode}')
      ..writeln('  expected: ${jsonEncode(expected)}')
      ..writeln('  actual:   ${jsonEncode(result.stdout)}')
      ..writeln('  stderr:   ${result.stderr}');
    return _Outcome.failed;
  } on MissingTool catch (e) {
    stderr.writeln('SKIP $label: $e');
    return _Outcome.skipped;
  } finally {
    dir.deleteSync(recursive: true);
  }
}

Future<_Outcome> _checkRound(Section section, Validator validate) async {
  final label = '${section.id} (${section.code!.language.name} round)';
  try {
    final problems = await checkRound(section, validate);
    if (problems.isEmpty) {
      stdout.writeln('ok   $label');
      return _Outcome.ok;
    }
    stderr.writeln('FAIL $label');
    for (final problem in problems) {
      stderr.writeln('  $problem');
    }
    return _Outcome.failed;
  } on MissingTool catch (e) {
    stderr.writeln('SKIP $label: $e');
    return _Outcome.skipped;
  }
}
