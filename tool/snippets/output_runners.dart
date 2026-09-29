import 'dart:io';

import 'package:reading_good_code/domain/models/lesson.dart';

import 'process.dart';

/// Runs one snippet in its own empty [dir] and returns what it printed.
typedef Runner = Future<ProcessResult> Function(Directory dir, String source);

/// The runner for every language whose snippets CI runs, all going through
/// [run]. C# builds in [csharp], one project reused for every snippet.
Map<CodeLanguage, Runner> outputRunners(RunProcess run, CSharpProject csharp) =>
    {
      CodeLanguage.dart: (dir, source) =>
          _runFile(run, dir, 'main.dart', source, 'dart', ['run']),
      CodeLanguage.python: (dir, source) =>
          _runFile(run, dir, 'main.py', source, 'python3', []),
      CodeLanguage.java: (dir, source) =>
          _runFile(run, dir, 'Main.java', source, 'java', []),
      CodeLanguage.typescript: (dir, source) =>
          _runFile(run, dir, 'main.ts', source, 'npx', ['--yes', 'tsx']),
      CodeLanguage.swift: (dir, source) =>
          _runFile(run, dir, 'main.swift', source, 'swift', []),
      CodeLanguage.rust: (dir, source) async {
        final file = File('${dir.path}/main.rs')..writeAsStringSync(source);
        final binary = '${dir.path}/main';
        final compile = await run('rustc', [file.path, '-o', binary]);
        return compile.exitCode == 0 ? run(binary, []) : compile;
      },
      CodeLanguage.csharp: (_, source) => csharp.run(source),
      // `sqlite3 :memory:` prints rows with `|` between columns. -bail stops
      // at the first error; -batch ignores any ~/.sqliterc prompt settings.
      CodeLanguage.sql: (_, source) =>
          run('sqlite3', ['-batch', '-bail', ':memory:'], stdin: source),
    };

Future<ProcessResult> _runFile(
  RunProcess run,
  Directory dir,
  String fileName,
  String source,
  String executable,
  List<String> args,
) {
  final file = File('${dir.path}/$fileName')..writeAsStringSync(source);
  return run(executable, [...args, file.path], workingDirectory: dir.path);
}

// Any installed 9.0.x SDK (feature band 100 or later), never 10 or newer.
const String _globalJson =
    '{"sdk": {"version": "9.0.100", "rollForward": "latestFeature"}}\n';

/// One .NET console project in [dir], created on the first snippet and
/// reused after that: each snippet replaces `Program.cs`, is built quietly
/// (so compiler warnings never reach stdout), then run with `dotnet run`.
class CSharpProject {
  CSharpProject(this._run, this.dir);

  final RunProcess _run;

  /// An empty folder the caller creates and deletes.
  final Directory dir;

  bool _isCreated = false;

  Future<ProcessResult> run(String source) async {
    if (!_isCreated) {
      // Every dotnet command runs in [dir], so this pins them all to the
      // .NET 9 SDK: a newer SDK on the machine would otherwise target a
      // newer framework and C# version.
      File('${dir.path}/global.json').writeAsStringSync(_globalJson);
      final created = await _run(
        'dotnet',
        ['new', 'console', '--force', '--output', dir.path],
        workingDirectory: dir.path,
      );
      if (created.exitCode != 0) return created;
      _isCreated = true;
    }
    File('${dir.path}/Program.cs').writeAsStringSync(source);
    final build = await _run(
      'dotnet',
      ['build', '--nologo', '--verbosity', 'quiet'],
      workingDirectory: dir.path,
    );
    if (build.exitCode != 0) return build;
    return _run('dotnet', ['run', '--no-build'], workingDirectory: dir.path);
  }
}
