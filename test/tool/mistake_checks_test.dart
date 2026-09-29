import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/planted_mistake.dart';

import '../../tool/snippets/mistake_checks.dart';
import '../../tool/snippets/process.dart';
import '../testing/fakes.dart';
import 'fake_process.dart';

/// The JSON round, checked by the parser; the mistake is on line 2.
final Section _jsonRound = sampleRoundLesson.sections[1];

/// The HTML round, found in review.
final Section _reviewRound = sampleRoundLesson.sections[2];

/// A validator that reports [snippet] errors for the round's snippet and
/// [fixed] errors for anything else (its `fixed`).
Validator _reporting(
  Section round, {
  List<ValidatorError> snippet = const [],
  List<ValidatorError> fixed = const [],
}) =>
    (source) async => source == round.code!.source ? snippet : fixed;

/// An HTML round checked by the Nu checker; the stray end tag is on line 3.
const Section _htmlValidatorRound = Section(
  id: 'spot.stray',
  kind: SectionKind.findMistake,
  title: 'A stray tag',
  body: 'Tap the line the checker rejects.',
  code: CodeExample(
    language: CodeLanguage.html,
    variant: CodeVariant.bad,
    source: '<!DOCTYPE html>\n<title>Menu</title>\n<p>Soup</p></div>',
    expectedOutput: null,
    explanation: null,
  ),
  mistake: PlantedMistake(
    line: 3,
    explanation: 'Nothing opened that div.',
    checkedBy: MistakeCheck.validator,
    fixed: '<!DOCTYPE html>\n<title>Menu</title>\n<p>Soup</p>',
    changedLines: [3],
    validatorMessage: 'Stray end tag',
  ),
);

const _strayError = ValidatorError(3, 'Stray end tag “div”.');

const _quoteError =
    ValidatorError(2, 'Expecting property name enclosed in double quotes');

void main() {
  group('jsonValidator', () {
    test('feeds the snippet to python3 and reads its line and message',
        () async {
      final fake = FakeProcess((_) => processResult(
          '{"line": 2, "message": "Expecting property name enclosed in '
          'double quotes"}\n'));

      final errors = await jsonValidator(fake.run)('{\n  \'a\': 1\n}');

      expect(errors.single.line, 2);
      expect(errors.single.message, startsWith('Expecting property name'));
      final call = fake.calls.single;
      expect(call.executable, 'python3');
      expect(call.arguments.first, '-c');
      expect(call.arguments.last, contains('json.loads(source'));
      expect(call.stdin, '{\n  \'a\': 1\n}');
    });

    test('rejects NaN and Infinity, which Python accepts by default', () async {
      final fake = FakeProcess((_) => processResult(
          '{"line": 2, "message": "JSON has no constant NaN"}\n'));

      final errors = await jsonValidator(fake.run)('{\n  "a": NaN\n}');

      expect(errors.single.line, 2);
      expect(fake.calls.single.arguments.last,
          contains('parse_constant=_reject_constant'));
    });

    test('valid JSON has no errors', () async {
      final fake = FakeProcess(
          (_) => processResult('{"line": null, "message": null}\n'));

      expect(await jsonValidator(fake.run)('{}'), isEmpty);
    });

    test('a python3 crash is an error, not a pass', () async {
      final fake =
          FakeProcess((_) => processResult('', exitCode: 1, stderr: 'boom'));

      expect(jsonValidator(fake.run)('{}'), throwsStateError);
    });
  });

  group('htmlValidator', () {
    late Directory dir;
    late String jar;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('vnu_test_');
      jar = (File('${dir.path}/vnu.jar')..writeAsStringSync('')).path;
    });

    tearDown(() => dir.deleteSync(recursive: true));

    test('is a missing tool without VNU_JAR', () async {
      final fake = FakeProcess((_) => processResult(''));

      await expectLater(
        htmlValidator(fake.run, vnuJar: null)('<p>'),
        throwsA(isA<MissingTool>()),
      );
      await expectLater(
        htmlValidator(fake.run, vnuJar: '${dir.path}/nope.jar')('<p>'),
        throwsA(isA<MissingTool>()),
      );
      expect(fake.calls, isEmpty);
    });

    test('runs vnu.jar on the snippet and reads errors from its report',
        () async {
      String? checked;
      final fake = FakeProcess((call) {
        checked = File(call.arguments.last).readAsStringSync();
        return processResult('{"messages": ['
            '{"type": "error", "lastLine": 3, "message": "Stray end tag '
            '“div”."},'
            '{"type": "info", "lastLine": 1, "message": "Consider lang."},'
            '{"type": "non-document-error", "message": "IO error"}'
            ']}');
      });

      final errors =
          await htmlValidator(fake.run, vnuJar: jar)('<p>Hi</p>\n</div>');

      expect(checked, '<p>Hi</p>\n</div>');
      expect(fake.calls.single.executable, 'java');
      expect(fake.calls.single.arguments.take(8), [
        '-jar',
        jar,
        '--errors-only',
        '--format',
        'json',
        '--stdout',
        '--exit-zero-always',
        fake.calls.single.arguments.last,
      ]);
      expect(fake.calls.single.arguments.last, endsWith('.html'));
      expect(errors.map((e) => e.line), [3, 0]);
      expect(errors.first.message, contains('Stray end tag'));
    });

    test('a page with no messages has no errors', () async {
      final fake = FakeProcess((_) => processResult('{"messages": []}'));

      expect(await htmlValidator(fake.run, vnuJar: jar)('<p>'), isEmpty);
    });
  });

  group('checkRound', () {
    test('a validator round passes with the error on its line', () async {
      final problems = await checkRound(
        _jsonRound,
        _reporting(_jsonRound, snippet: const [_quoteError]),
      );

      expect(problems, isEmpty);
    });

    test('fails when the error is on another line', () async {
      final problems = await checkRound(
        _jsonRound,
        _reporting(_jsonRound, snippet: const [
          ValidatorError(
              3,
              'Expecting property name enclosed in double '
              'quotes'),
        ]),
      );

      expect(problems.single, startsWith('expected an error on line 2'));
    });

    test('fails when the message lacks validatorMessage', () async {
      final problems = await checkRound(
        _jsonRound,
        _reporting(_jsonRound,
            snippet: const [ValidatorError(2, 'Extra data')]),
      );

      expect(problems.single, contains('got line 2: Extra data'));
    });

    test('fails when the snippet is valid after all', () async {
      final problems = await checkRound(_jsonRound, _reporting(_jsonRound));

      expect(problems.single, endsWith('got no errors'));
    });

    test('fails when fixed still has an error', () async {
      final problems = await checkRound(
        _jsonRound,
        _reporting(
          _jsonRound,
          snippet: const [_quoteError],
          fixed: const [ValidatorError(4, 'Expecting value')],
        ),
      );

      expect(problems.single,
          '"fixed" must be valid; got line 4: Expecting value');
    });

    test('a review round passes when snippet and fixed are valid', () async {
      expect(await checkRound(_reviewRound, _reporting(_reviewRound)), isEmpty);
    });

    test('a review round fails when its snippet has a validator error',
        () async {
      final problems = await checkRound(
        _reviewRound,
        _reporting(_reviewRound,
            snippet: const [ValidatorError(2, 'Bad value')]),
      );

      expect(problems.single, startsWith("a review round's snippet"));
    });

    test('an HTML validator round passes with every error on its line',
        () async {
      final problems = await checkRound(
        _htmlValidatorRound,
        _reporting(_htmlValidatorRound, snippet: const [
          _strayError,
          ValidatorError(3, 'Stray end tag “p”.'),
        ]),
      );

      expect(problems, isEmpty);
    });

    test('an HTML validator round fails with an error on another line',
        () async {
      final problems = await checkRound(
        _htmlValidatorRound,
        _reporting(_htmlValidatorRound, snippet: const [
          _strayError,
          ValidatorError(5, 'Element “title” must not be empty.'),
          ValidatorError(0, 'IO error'),
        ]),
      );

      expect(
        problems.single,
        'an HTML round must have exactly one mistake, all on line 3; also '
        'got line 5: Element “title” must not be empty.; line 0: IO error',
      );
    });

    test('a JSON round may have other errors: the parser reports only one',
        () async {
      final problems = await checkRound(
        _jsonRound,
        _reporting(_jsonRound, snippet: const [
          _quoteError,
          ValidatorError(3, 'Expecting value'),
        ]),
      );

      expect(problems, isEmpty);
    });

    test('a validator that fails to run is a problem, not a crash', () async {
      final problems = await checkRound(
        _jsonRound,
        (_) async => throw StateError('vnu.jar failed: Unable to locate a '
            'Java Runtime.'),
      );

      expect(problems.single,
          'the validator failed: vnu.jar failed: Unable to locate a Java Runtime.');
    });

    test('a missing validator is still a missing tool, so it is skipped',
        () async {
      await expectLater(
        checkRound(_jsonRound, (_) async => throw const MissingTool('python3')),
        throwsA(isA<MissingTool>()),
      );
    });
  });
}
