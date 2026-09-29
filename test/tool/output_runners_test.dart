import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

import '../../tool/snippets/output_runners.dart';
import 'fake_process.dart';

void main() {
  late Directory snippetDir;
  late Directory projectDir;

  setUp(() {
    snippetDir = Directory.systemTemp.createTempSync('snippet_test_');
    projectDir = Directory.systemTemp.createTempSync('csharp_test_');
  });

  tearDown(() {
    snippetDir.deleteSync(recursive: true);
    projectDir.deleteSync(recursive: true);
  });

  Runner runnerFor(CodeLanguage language, FakeProcess fake) =>
      outputRunners(fake.run, CSharpProject(fake.run, projectDir))[language]!;

  test('python still writes main.py and runs python3 on it', () async {
    final fake = FakeProcess((_) => processResult('hi\n'));

    final result =
        await runnerFor(CodeLanguage.python, fake)(snippetDir, "print('hi')");

    expect(result.stdout, 'hi\n');
    final call = fake.calls.single;
    expect(call.executable, 'python3');
    expect(call.arguments, ['${snippetDir.path}/main.py']);
    expect(
        File('${snippetDir.path}/main.py').readAsStringSync(), "print('hi')");
  });

  test('sql runs sqlite3 on an in-memory database with the snippet on stdin',
      () async {
    final fake = FakeProcess((_) => processResult('1|Ada\n'));
    const source = "CREATE TABLE t(id, name);\n"
        "INSERT INTO t VALUES (1, 'Ada');\n"
        'SELECT * FROM t;';

    final result = await runnerFor(CodeLanguage.sql, fake)(snippetDir, source);

    expect(result.stdout, '1|Ada\n');
    final call = fake.calls.single;
    expect(call.executable, 'sqlite3');
    expect(call.arguments, ['-batch', '-bail', ':memory:']);
    expect(call.stdin, source);
  });

  group('csharp', () {
    test('creates one project, then builds and runs each Program.cs', () async {
      final programs = <String>[];
      final fake = FakeProcess((call) {
        if (call.arguments.first == 'run') {
          programs
              .add(File('${projectDir.path}/Program.cs').readAsStringSync());
          return processResult('out ${programs.length}\n');
        }
        return processResult('');
      });
      final runner = runnerFor(CodeLanguage.csharp, fake);

      final first = await runner(snippetDir, 'Console.WriteLine(1);');
      final second = await runner(snippetDir, 'Console.WriteLine(2);');

      expect(first.stdout, 'out 1\n');
      expect(second.stdout, 'out 2\n');
      expect(programs, ['Console.WriteLine(1);', 'Console.WriteLine(2);']);
      expect(fake.calls.map((c) => [c.executable, ...c.arguments]), [
        ['dotnet', 'new', 'console', '--force', '--output', projectDir.path],
        ['dotnet', 'build', '--nologo', '--verbosity', 'quiet'],
        ['dotnet', 'run', '--no-build'],
        ['dotnet', 'build', '--nologo', '--verbosity', 'quiet'],
        ['dotnet', 'run', '--no-build'],
      ]);
      expect(fake.calls.map((c) => c.workingDirectory),
          everyElement(projectDir.path));
    });

    test('pins the .NET 9 SDK with a global.json before dotnet new', () async {
      String? globalJson;
      final fake = FakeProcess((call) {
        if (call.arguments.first == 'new') {
          final file = File('${projectDir.path}/global.json');
          globalJson = file.existsSync() ? file.readAsStringSync() : null;
        }
        return processResult('');
      });

      await runnerFor(CodeLanguage.csharp, fake)(snippetDir, 'x');

      expect(globalJson, isNotNull);
      final sdk = (jsonDecode(globalJson!) as Map<String, Object?>)['sdk']!
          as Map<String, Object?>;
      expect(sdk['version'], startsWith('9.0.'));
      expect(sdk['rollForward'], 'latestFeature');
    });

    test('a build error is the result, and nothing runs', () async {
      final fake = FakeProcess((call) => call.arguments.first == 'build'
          ? processResult('Program.cs(1,1): error CS1002', exitCode: 1)
          : processResult(''));

      final result =
          await runnerFor(CodeLanguage.csharp, fake)(snippetDir, 'oops');

      expect(result.exitCode, 1);
      expect(result.stdout, contains('CS1002'));
      expect(fake.calls.map((c) => c.arguments.first), ['new', 'build']);
    });

    test('a failed dotnet new is the result, and is tried again next time',
        () async {
      var attempts = 0;
      final fake = FakeProcess((call) {
        if (call.arguments.first == 'new') attempts++;
        return call.arguments.first == 'new' && attempts == 1
            ? processResult('', exitCode: 1, stderr: 'no template')
            : processResult('');
      });
      final runner = runnerFor(CodeLanguage.csharp, fake);

      final first = await runner(snippetDir, 'x');
      await runner(snippetDir, 'x');

      expect(first.exitCode, 1);
      expect(attempts, 2);
    });
  });

  test('html and json have no output runner: their rounds are validated', () {
    final runners = outputRunners(
      FakeProcess((_) => processResult('')).run,
      CSharpProject(FakeProcess((_) => processResult('')).run, projectDir),
    );

    expect(runners.keys, isNot(contains(CodeLanguage.html)));
    expect(runners.keys, isNot(contains(CodeLanguage.json)));
  });
}
