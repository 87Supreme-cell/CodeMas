import 'dart:io';

/// One call a [FakeProcess] received.
typedef ProcessCall = ({
  String executable,
  List<String> arguments,
  String? workingDirectory,
  String? stdin,
});

/// Stands in for `runProcess` (pass [run]): records every call and answers
/// with [respond], which may read files the code under test just wrote.
class FakeProcess {
  FakeProcess(this.respond);

  final ProcessResult Function(ProcessCall call) respond;
  final List<ProcessCall> calls = [];

  Future<ProcessResult> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    String? stdin,
  }) async {
    final call = (
      executable: executable,
      arguments: arguments,
      workingDirectory: workingDirectory,
      stdin: stdin,
    );
    calls.add(call);
    return respond(call);
  }
}

/// A finished process that printed [stdout] and exited with [exitCode].
ProcessResult processResult(
  String stdout, {
  int exitCode = 0,
  String stderr = '',
}) =>
    ProcessResult(0, exitCode, stdout, stderr);
