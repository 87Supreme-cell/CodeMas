import 'dart:convert';
import 'dart:io';

/// Runs [executable] and collects what it printed, feeding it [stdin] when
/// given. The verifier uses [runProcess]; tests pass a fake.
typedef RunProcess = Future<ProcessResult> Function(
  String executable,
  List<String> arguments, {
  String? workingDirectory,
  String? stdin,
});

/// A tool a check needs isn't installed or configured. The verifier reports
/// it as skipped rather than failed (and CI, which never passes
/// `--allow-missing`, counts skips as failures).
class MissingTool implements Exception {
  const MissingTool(this.name, {this.fix});

  final String name;

  /// How to provide the tool, when installing it isn't enough.
  final String? fix;

  @override
  String toString() => '$name is not installed${fix == null ? '' : '; $fix'}';
}

/// The real [RunProcess]. Throws [MissingTool] when [executable] can't be
/// started.
Future<ProcessResult> runProcess(
  String executable,
  List<String> arguments, {
  String? workingDirectory,
  String? stdin,
}) async {
  try {
    if (stdin == null) {
      return await Process.run(
        executable,
        arguments,
        workingDirectory: workingDirectory,
      );
    }
    final process = await Process.start(
      executable,
      arguments,
      workingDirectory: workingDirectory,
    );
    // Read both streams while writing, so a chatty program never blocks.
    final out = process.stdout.transform(utf8.decoder).join();
    final err = process.stderr.transform(utf8.decoder).join();
    process.stdin.write(stdin);
    await process.stdin.close();
    return ProcessResult(
      process.pid,
      await process.exitCode,
      await out,
      await err,
    );
  } on ProcessException catch (e) {
    throw MissingTool(e.executable);
  }
}
