import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/project.dart';

import '../../tool/projects/project_verifier.dart';
import '../../tool/snippets/output_runners.dart';
import '../testing/project_fixture.dart';
import 'fake_process.dart';

/// jsDelivr for the fixture project: its licence and files, by URL.
Map<String, String> _served({
  String licence = sampleLicence,
  Map<String, String> files = sampleProjectFiles,
}) =>
    {
      '${sampleProject.fileUrl('LICENSE')}': licence,
      for (final entry in files.entries)
        '${sampleProject.fileUrl(entry.key)}': entry.value,
    };

FetchText _fetchFrom(Map<String, String> served) =>
    (url) async => served['$url'];

const _recorded = 'Hello, Ada!\nHello, Grace!\n';

void main() {
  late Directory csharpDir;
  late Directory runDir;

  setUp(() {
    csharpDir = Directory.systemTemp.createTempSync('csharp_test_');
    runDir = Directory.systemTemp.createTempSync('project_test_');
  });

  tearDown(() {
    csharpDir.deleteSync(recursive: true);
    runDir.deleteSync(recursive: true);
  });

  Map<CodeLanguage, Runner> runners(FakeProcess fake) =>
      outputRunners(fake.run, CSharpProject(fake.run, csharpDir));

  test('a good project passes; its run sees greet.py beside main.py', () async {
    final written = <String, String>{};
    final fake = FakeProcess((call) {
      final dir = call.workingDirectory!;
      written['greet.py'] = File('$dir/greet.py').readAsStringSync();
      written['main.py'] = File('$dir/main.py').readAsStringSync();
      return processResult(_recorded);
    });

    final problems = await verifyProject(
      sampleProject,
      fetch: _fetchFrom(_served()),
      runners: runners(fake),
    );

    expect(problems, isEmpty);
    expect(fake.calls.single.executable, 'python3');
    expect(written, {'greet.py': sampleGreetPy, 'main.py': sampleMainPy});
  });

  test('output that differs from the recording fails that stop', () async {
    final fake = FakeProcess((_) => processResult('Hi\n'));

    final problems = await verifyProject(
      sampleProject,
      fetch: _fetchFrom(_served()),
      runners: runners(fake),
    );

    expect(problems.single,
        startsWith('sample-project.output: the run printed something else'));
  });

  test('a licence file that does not match fails', () async {
    final fake = FakeProcess((_) => processResult(_recorded));

    final problems = await verifyProject(
      sampleProject,
      fetch: _fetchFrom(_served(licence: 'Apache License\nVersion 2.0\n')),
      runners: runners(fake),
    );

    expect(problems, contains(contains('first line is "Apache License"')));
    expect(problems, contains(contains('does not contain the copyright line')));
  });

  test('a file that cannot be fetched fails before anything runs', () async {
    final fake = FakeProcess((_) => processResult(_recorded));

    final problems = await verifyProject(
      sampleProject,
      fetch: _fetchFrom(
          _served(files: {'src/main.py': sampleProjectFiles['src/main.py']!})),
      runners: runners(fake),
    );

    expect(problems, contains(contains('src/greet.py: could not fetch')));
    expect(fake.calls, isEmpty);
  });

  test('stop lines past the end of a fetched file fail', () async {
    final fake = FakeProcess((_) => processResult(_recorded));

    final problems = await verifyProject(
      sampleProject,
      fetch: _fetchFrom(_served(files: {
        ...sampleProjectFiles,
        'src/main.py': 'from greet import greet\n',
      })),
      runners: runners(fake),
    );

    expect(problems, contains(contains('go past line 1')));
  });

  test('programFor joins SQL run files in order', () {
    const run = RecordedRun(
      prompt: 'p',
      files: ['c/schema.sql', 'c/solution.sql'],
      expectedOutput: 'x\n',
    );

    final program = programFor(
      CodeLanguage.sql,
      run,
      {'c/schema.sql': 'CREATE TABLE t(x);', 'c/solution.sql': 'SELECT 1;'},
      runDir,
    );

    expect(program, 'CREATE TABLE t(x);\nSELECT 1;');
  });

  test('programFor lays TypeScript files out around the entry', () {
    const run = RecordedRun(
      prompt: 'p',
      files: ['src/index.ts', 'tour.ts'],
      expectedOutput: 'x\n',
    );

    final program = programFor(
      CodeLanguage.typescript,
      run,
      {
        'src/index.ts': 'export default 1;\n',
        'tour.ts': 'import x from "./src/index";\n'
      },
      runDir,
    );

    expect(program, 'import x from "./src/index";\n');
    expect(File('${runDir.path}/src/index.ts').readAsStringSync(),
        'export default 1;\n');
  });
}
