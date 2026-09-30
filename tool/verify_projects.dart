// Checks every project in content/projects against its pinned commit on
// jsDelivr: the licence file, the files and their line ranges, the size
// limits, and that every run stop prints exactly its recorded output (with
// the lesson snippet runners). The contract test checks the rest offline.
//
// Usage: dart run tool/verify_projects.dart [--allow-missing]
// A missing toolchain is reported as skipped, and skips count as failures
// unless --allow-missing is passed (CI never passes it).
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:reading_good_code/domain/models/project.dart';

import 'projects/project_verifier.dart';
import 'snippets/output_runners.dart';
import 'snippets/process.dart';

const Duration _fetchTimeout = Duration(seconds: 30);

Future<void> main(List<String> args) async {
  final allowMissing = args.contains('--allow-missing');
  final client = http.Client();
  final csharpDir = Directory.systemTemp.createTempSync('csharp_');
  final runners =
      outputRunners(runProcess, CSharpProject(runProcess, csharpDir));
  var checked = 0;
  var failures = 0;
  try {
    for (final file in _projectFiles()) {
      final label = file.path;
      try {
        final project = Project.fromJson(
            jsonDecode(file.readAsStringSync()) as Map<String, Object?>);
        final problems = await verifyProject(
          project,
          fetch: (url) => _fetch(client, url),
          runners: runners,
        );
        checked++;
        if (problems.isEmpty) {
          stdout.writeln('ok   $label');
          continue;
        }
        failures++;
        stderr.writeln('FAIL $label');
        for (final problem in problems) {
          stderr.writeln('  $problem');
        }
      } on MissingTool catch (e) {
        stderr.writeln('SKIP $label: $e');
        if (!allowMissing) failures++;
      } on FormatException catch (e) {
        failures++;
        stderr.writeln('FAIL $label: $e');
      }
    }
  } finally {
    client.close();
    csharpDir.deleteSync(recursive: true);
  }
  stdout.writeln('$checked project(s) checked, $failures failure(s)');
  exitCode = failures == 0 ? 0 : 1;
}

Iterable<File> _projectFiles() {
  final dir = Directory('content/projects');
  if (!dir.existsSync()) return const [];
  return dir
      .listSync()
      .whereType<File>()
      .where((file) => file.path.endsWith('.json'));
}

Future<String?> _fetch(http.Client client, Uri url) async {
  try {
    final response = await client.get(url).timeout(_fetchTimeout);
    return response.statusCode == 200 ? utf8.decode(response.bodyBytes) : null;
  } on Exception {
    return null;
  }
}
