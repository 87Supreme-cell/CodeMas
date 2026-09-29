import 'dart:convert';
import 'dart:io';

import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/planted_mistake.dart';

import 'process.dart';

/// One error a validator reported: its 1-based line and its message.
class ValidatorError {
  const ValidatorError(this.line, this.message);

  final int line;
  final String message;

  @override
  String toString() => 'line $line: $message';
}

/// Checks a whole snippet and returns every error found; empty when valid.
typedef Validator = Future<List<ValidatorError>> Function(String source);

// Parses stdin with Python's json module and prints the first error as
// JSON, so the verifier needn't read Python's own wording of the location.
// Python accepts NaN, Infinity and -Infinity, which JSON doesn't, so
// parse_constant rejects them. Everything before the first constant parsed,
// so the strings there are well formed and the pattern finds the constant
// itself, not text inside a string.
const String _jsonScript = r'''
import json, re, sys

class ConstantError(Exception):
    pass

def _reject_constant(name):
    raise ConstantError(name)

source = sys.stdin.read()
try:
    json.loads(source, parse_constant=_reject_constant)
except json.JSONDecodeError as error:
    print(json.dumps({"line": error.lineno, "message": error.msg}))
except ConstantError as error:
    tokens = re.finditer(r'"(?:[^"\\]|\\.)*"|-?Infinity|NaN', source)
    found = next(t for t in tokens if not t.group().startswith('"'))
    print(json.dumps({
        "line": source.count("\n", 0, found.start()) + 1,
        "message": "JSON has no constant " + str(error),
    }))
else:
    print(json.dumps({"line": None, "message": None}))
''';

/// JSON rounds: Python's json module, which stops at the first error.
Validator jsonValidator(RunProcess run) => (source) async {
      final result = await run('python3', ['-c', _jsonScript], stdin: source);
      if (result.exitCode != 0) {
        throw StateError('python3 failed: ${result.stderr}');
      }
      final report =
          jsonDecode(result.stdout as String) as Map<String, Object?>;
      final line = report['line'] as int?;
      return line == null
          ? const []
          : [ValidatorError(line, report['message']! as String)];
    };

/// HTML rounds: the W3C Nu HTML checker, `java -jar` [vnuJar]. Throws
/// [MissingTool] when [vnuJar] is null or not a file, so a machine without
/// it skips HTML rounds instead of failing them.
Validator htmlValidator(RunProcess run, {required String? vnuJar}) =>
    (source) async {
      final jar = vnuJar;
      if (jar == null || !File(jar).existsSync()) {
        throw const MissingTool('vnu.jar', fix: 'set VNU_JAR to its path');
      }
      final dir = Directory.systemTemp.createTempSync('vnu_');
      try {
        final page = File('${dir.path}/round.html')..writeAsStringSync(source);
        final result = await run('java', [
          '-jar',
          jar,
          '--errors-only',
          '--format',
          'json',
          '--stdout',
          '--exit-zero-always',
          page.path,
        ]);
        if (result.exitCode != 0) {
          throw StateError('vnu.jar failed: ${result.stderr}');
        }
        return _vnuErrors(result.stdout as String);
      } finally {
        dir.deleteSync(recursive: true);
      }
    };

/// Errors from the Nu checker's JSON report. A message about the document
/// as a whole (no line, e.g. an I/O problem) counts as an error on line 0.
List<ValidatorError> _vnuErrors(String report) {
  final json = jsonDecode(report) as Map<String, Object?>;
  final messages =
      (json['messages']! as List<Object?>).cast<Map<String, Object?>>();
  return [
    for (final message in messages)
      if (message['type'] != 'info')
        ValidatorError(
          (message['lastLine'] as int?) ?? 0,
          message['message']! as String,
        ),
  ];
}

/// Every way [section]'s round fails CI, checked with [validate]; empty
/// when it passes. A validator round's snippet must have an error on the
/// mistake's line that contains `validatorMessage` (and, for HTML, no error
/// on any other line: the Nu checker reports every error, while Python's
/// JSON parser stops at the first); a review round's snippet must be valid
/// (its only mistake is readability); every `fixed` must be valid.
///
/// A validator that fails to run (a [StateError], e.g. `java` present
/// without a runtime) is reported as a problem; a [MissingTool] propagates,
/// so the caller can skip the round.
Future<List<String>> checkRound(Section section, Validator validate) async {
  try {
    return await _roundProblems(section, validate);
  } on StateError catch (error) {
    return ['the validator failed: ${error.message}'];
  }
}

Future<List<String>> _roundProblems(
  Section section,
  Validator validate,
) async {
  final mistake = section.mistake!;
  final snippetErrors = await validate(section.code!.source);
  final fixedErrors = await validate(mistake.fixed);
  final otherLineErrors = section.code!.language == CodeLanguage.html
      ? snippetErrors.where((e) => e.line != mistake.line).toList()
      : const <ValidatorError>[];
  return [
    ...switch (mistake.checkedBy) {
      MistakeCheck.validator => [
          if (!snippetErrors.any((e) => _matches(e, mistake)))
            'expected an error on line ${mistake.line} containing '
                '"${mistake.validatorMessage}"; got ${_describe(snippetErrors)}',
          if (otherLineErrors.isNotEmpty)
            'an HTML round must have exactly one mistake, all on line '
                '${mistake.line}; also got ${_describe(otherLineErrors)}',
        ],
      MistakeCheck.review => [
          if (snippetErrors.isNotEmpty)
            'a review round\'s snippet must be valid; got '
                '${_describe(snippetErrors)}',
        ],
    },
    if (fixedErrors.isNotEmpty)
      '"fixed" must be valid; got ${_describe(fixedErrors)}',
  ];
}

bool _matches(ValidatorError error, PlantedMistake mistake) =>
    error.line == mistake.line &&
    error.message.contains(mistake.validatorMessage!);

String _describe(List<ValidatorError> errors) =>
    errors.isEmpty ? 'no errors' : errors.join('; ');
