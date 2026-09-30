import 'dart:convert';
import 'dart:io';

import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/project.dart';
import 'package:reading_good_code/domain/project_check.dart';

import '../snippets/output_runners.dart';

/// Fetches the text at [url]; null when it can't be fetched.
typedef FetchText = Future<String?> Function(Uri url);

/// The first line a licence file must have, for each allowed licence.
const Map<String, String> licenceHeadings = {
  'MIT': 'MIT License',
  'ISC': 'ISC License',
  'BSD-2-Clause': 'BSD 2-Clause License',
  'BSD-3-Clause': 'BSD 3-Clause License',
};

/// Every problem with [project] at its pinned commit: the offline rules,
/// the licence file, the fetched files, and every run stop's output from
/// [runners]. Empty when it is good. A runner whose tool isn't installed
/// throws [MissingTool] (see `tool/snippets/process.dart`).
Future<List<String>> verifyProject(
  Project project, {
  required FetchText fetch,
  required Map<CodeLanguage, Runner> runners,
}) async {
  final problems = [
    ...checkProject(project),
    ...checkLicence(project, await fetch(project.fileUrl(project.licenceFile))),
  ];
  final texts = <String, String>{};
  for (final path in project.files) {
    final url = project.fileUrl(path);
    final text = await fetch(url);
    if (text == null) {
      problems.add('$path: could not fetch $url');
    } else {
      texts[path] = text;
    }
  }
  // Running a project that is already broken only adds noise.
  if (problems.isNotEmpty) return List.unmodifiable(problems);
  if (project.driver case final driver?) texts[driver.path] = driver.source;
  problems.addAll(checkProjectFiles(project, texts));
  for (final stop in project.tour) {
    final run = stop.run;
    if (run == null) continue;
    final runner = runners[project.language];
    if (runner == null) {
      problems.add('${stop.id}: no runner for ${project.language.name}');
      continue;
    }
    problems
        .addAll(await _checkRun(stop.id, project.language, run, texts, runner));
  }
  return List.unmodifiable(problems);
}

/// The licence file's first line matches [Project.licence], and it
/// contains [Project.copyright] exactly.
List<String> checkLicence(Project project, String? text) {
  final file = project.licenceFile;
  if (text == null) return ['$file: could not fetch the licence file'];
  final firstLine = text
      .split('\n')
      .map((line) => line.trim())
      .firstWhere((line) => line.isNotEmpty, orElse: () => '');
  final heading = licenceHeadings[project.licence];
  return [
    if (heading != null && firstLine != heading)
      '$file: first line is "$firstLine"; ${project.licence} needs '
          '"$heading"',
    if (!text.contains(project.copyright))
      '$file: does not contain the copyright line "${project.copyright}"',
  ];
}

/// Lays [run] out for the single-source snippet runners and returns the
/// source to hand them. SQL: the run files joined in order. Python and
/// TypeScript: the other run files are written into [dir] at their paths
/// relative to the entry's folder, and the entry's text is returned; the
/// runner saves it as `main.py` or `main.ts` in [dir] and runs it there.
String programFor(
  CodeLanguage language,
  RecordedRun run,
  Map<String, String> texts,
  Directory dir,
) {
  if (language == CodeLanguage.sql) {
    return run.files.map((path) => texts[path]!).join('\n');
  }
  for (final path in run.files.take(run.files.length - 1)) {
    final file = File('${dir.path}/${run.relativePath(path)}');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(texts[path]!);
  }
  return texts[run.entry]!;
}

Future<List<String>> _checkRun(
  String stopId,
  CodeLanguage language,
  RecordedRun run,
  Map<String, String> texts,
  Runner runner,
) async {
  final dir = Directory.systemTemp.createTempSync('project_run_');
  try {
    final result = await runner(dir, programFor(language, run, texts, dir));
    if (result.exitCode == 0 && result.stdout == run.expectedOutput) {
      return const [];
    }
    return [
      '$stopId: the run printed something else (exit ${result.exitCode})\n'
          '  expected: ${jsonEncode(run.expectedOutput)}\n'
          '  actual:   ${jsonEncode(result.stdout)}\n'
          '  stderr:   ${result.stderr}',
    ];
  } finally {
    dir.deleteSync(recursive: true);
  }
}
