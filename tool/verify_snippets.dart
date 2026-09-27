// Runs every code example that has an `expectedOutput` and fails if the real
// output differs. This is what makes "predict, then reveal" honest: the
// output shown in the app is the output the code actually produces.
//
// Usage: dart run tool/verify_snippets.dart [--only=dart,python,...]
// Toolchains that aren't installed are reported as skipped, and skips count
// as failures unless --allow-missing is passed (CI never passes it).
import 'dart:convert';
import 'dart:io';

typedef Runner = Future<ProcessResult> Function(Directory dir, String source);

final Map<String, Runner> _runners = {
  'dart': (dir, source) => _runFile(dir, 'main.dart', source, 'dart', ['run']),
  'python': (dir, source) => _runFile(dir, 'main.py', source, 'python3', []),
  'java': (dir, source) => _runFile(dir, 'Main.java', source, 'java', []),
  'typescript': (dir, source) =>
      _runFile(dir, 'main.ts', source, 'npx', ['--yes', 'tsx']),
  'swift': (dir, source) => _runFile(dir, 'main.swift', source, 'swift', []),
  'rust': (dir, source) async {
    final file = File('${dir.path}/main.rs')..writeAsStringSync(source);
    final binary = '${dir.path}/main';
    final compile = await Process.run('rustc', [file.path, '-o', binary]);
    return compile.exitCode == 0 ? Process.run(binary, []) : compile;
  },
};

Future<ProcessResult> _runFile(
  Directory dir,
  String fileName,
  String source,
  String executable,
  List<String> args,
) {
  final file = File('${dir.path}/$fileName')..writeAsStringSync(source);
  return Process.run(executable, [...args, file.path], workingDirectory: dir.path);
}

Future<void> main(List<String> args) async {
  final only = args
      .where((a) => a.startsWith('--only='))
      .expand((a) => a.substring('--only='.length).split(','))
      .toSet();
  final allowMissing = args.contains('--allow-missing');

  var failures = 0;
  var checked = 0;
  final lessonFiles = Directory('content/lessons')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.json'));

  for (final file in lessonFiles) {
    final lesson = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    for (final section in (lesson['sections']! as List).cast<Map<String, Object?>>()) {
      final code = section['code'] as Map<String, Object?>?;
      final expected = code?['expectedOutput'] as String?;
      if (code == null || expected == null) continue;

      final language = code['language']! as String;
      if (only.isNotEmpty && !only.contains(language)) continue;
      final runner = _runners[language];
      final id = section['id'];
      if (runner == null) {
        stderr.writeln('FAIL $id: no runner for "$language"');
        failures++;
        continue;
      }

      final dir = Directory.systemTemp.createTempSync('snippet_');
      try {
        final result = await runner(dir, code['source']! as String);
        checked++;
        if (result.exitCode == 0 && result.stdout == expected) {
          stdout.writeln('ok   $id ($language)');
        } else {
          failures++;
          stderr
            ..writeln('FAIL $id ($language), exit ${result.exitCode}')
            ..writeln('  expected: ${jsonEncode(expected)}')
            ..writeln('  actual:   ${jsonEncode(result.stdout)}')
            ..writeln('  stderr:   ${result.stderr}');
        }
      } on ProcessException catch (e) {
        stderr.writeln('SKIP $id: ${e.executable} is not installed');
        if (!allowMissing) failures++;
      } finally {
        dir.deleteSync(recursive: true);
      }
    }
  }

  stdout.writeln('$checked snippet(s) checked, $failures failure(s)');
  exitCode = failures == 0 ? 0 : 1;
}
