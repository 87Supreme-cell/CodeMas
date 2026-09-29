import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';

import '../../testing/teacher_json.dart';

typedef _Json = Map<String, Object?>;

_Json _section(_Json json, int index) =>
    (json['sections']! as List<Object?>)[index]! as _Json;

_Json _walkthrough(_Json json) =>
    (_section(json, 1)['walkthrough']! as List<Object?>).first! as _Json;

_Json _step(_Json json, int index) =>
    ((json['session']! as _Json)['steps']! as List<Object?>)[index]! as _Json;

List<Object?> _askChoices(_Json json) =>
    _step(json, 1)['choices']! as List<Object?>;

void main() {
  test('parses every shape', () {
    final notes = TeacherNotes.fromJson(validTeacherNotesJson());

    expect(notes.lessonId, 'sample');
    final code = notes.helpFor('sample.code')!;
    expect(code.hints, hasLength(2));
    expect(code.walkthrough.single.lines, const LineRange(1, 1));
    expect(code.mistakes.single.why, isNotEmpty);
    expect(notes.helpFor('sample.intro')!.questions, hasLength(2));
    expect(notes.coachingFor('q1')!.forChoice('b')!.reread, 'sample.code');

    final session = notes.session;
    expect(session.start, 'hello');
    final hello = session.stepById('hello')! as SayStep;
    expect(hello.next, 'ask');
    expect(hello.sectionId, 'sample.code');
    expect(hello.lines, const LineRange(1, 1));
    expect(hello.showOutput, 'sample.code');
    final ask = session.stepById('ask')! as AskStep;
    expect(ask.correctChoice.text, 'hi');
    expect(ask.nextIds, ['bye', 'bye']);
    final bye = session.stepById('bye')! as EndStep;
    expect(bye.openFocusedGood, isTrue);
    expect(bye.nextIds, isEmpty);
  });

  test('lookups return null for ids they do not know', () {
    final notes = TeacherNotes.fromJson(validTeacherNotesJson());

    expect(notes.helpFor('sample.nope'), isNull);
    expect(notes.coachingFor('q9'), isNull);
    expect(notes.coachingFor('q1')!.forChoice('a'), isNull);
    expect(notes.session.stepById('nope'), isNull);
  });

  test('returns lists that cannot be changed', () {
    final notes = TeacherNotes.fromJson(validTeacherNotesJson());

    expect(() => notes.sections.clear(), throwsUnsupportedError);
    expect(() => notes.session.steps.clear(), throwsUnsupportedError);
    expect(() => notes.helpFor('sample.code')!.hints.clear(),
        throwsUnsupportedError);
  });

  test('a range knows its lines and prints as start-end', () {
    const range = LineRange(2, 4);

    expect(range.contains(1), isFalse);
    expect(range.contains(2), isTrue);
    expect(range.contains(4), isTrue);
    expect(range.contains(5), isFalse);
    expect('$range', '2-4');
  });

  test('codeLines drops trailing blank lines, as the code card does', () {
    expect(codeLines('a\nb\n\n'), ['a', 'b']);
  });

  group('rejects', () {
    final cases = <(String, void Function(_Json json))>[
      ('an older schemaVersion', (json) => json['schemaVersion'] = 3),
      ('a missing session', (json) => json.remove('session')),
      ('an empty hint', (json) => _section(json, 1)['hints'] = ['Look.', '']),
      (
        'lines that end before they start',
        (json) => _walkthrough(json)['lines'] = [2, 1]
      ),
      ('a line number below 1', (json) => _walkthrough(json)['lines'] = [0, 1]),
      (
        'lines that are not a pair',
        (json) => _walkthrough(json)['lines'] = [1]
      ),
      (
        'a mistake without a why',
        (json) =>
            ((_section(json, 1)['mistakes']! as List<Object?>).first! as _Json)
                .remove('why')
      ),
      ('an unknown step kind', (json) => _step(json, 0)['kind'] = 'sing'),
      ('a step without text', (json) => _step(json, 0).remove('text')),
      ('duplicate step ids', (json) => _step(json, 2)['id'] = 'hello'),
      ('an ask step with one choice', (json) => _askChoices(json).removeLast()),
      (
        'an ask step with five choices',
        (json) => _step(json, 1)['choices'] = [
              for (var i = 0; i < 5; i++)
                {
                  'text': 'choice $i',
                  'correct': i == 0,
                  'reaction': 'Noted.',
                  'next': 'bye',
                },
            ]
      ),
      (
        'an ask step with two correct choices',
        (json) => (_askChoices(json)[1]! as _Json)['correct'] = true
      ),
      (
        'a choice whose correct is not a bool',
        (json) => (_askChoices(json)[1]! as _Json)['correct'] = 'no'
      ),
      ('an end step with a next', (json) => _step(json, 2)['next'] = 'hello'),
      (
        'a misspelled say-step key',
        (json) => _step(json, 0)['showOuput'] = 'sample.code'
      ),
      (
        'openFocusedGood on a say step',
        (json) => _step(json, 0)['openFocusedGood'] = true
      ),
      (
        'an unknown top-level key',
        (json) => json['sesion'] = <String, Object?>{}
      ),
      (
        'an unknown key in a choice coaching',
        (json) => (((json['quiz']! as List<Object?>).first!
                as _Json)['choices']! as List<Object?>)
            .cast<_Json>()
            .first['reread_it'] = 'sample.code'
      ),
    ];
    for (final (name, breakIt) in cases) {
      test(name, () {
        final json = validTeacherNotesJson();
        breakIt(json);

        expect(() => TeacherNotes.fromJson(json), throwsFormatException);
      });
    }
  });

  test('an unexpected key is named in the error', () {
    final json = validTeacherNotesJson();
    _step(json, 0)['showOuput'] = 'sample.code';

    expect(
      () => TeacherNotes.fromJson(json),
      throwsA(isA<FormatException>().having(
        (e) => e.message,
        'message',
        contains('showOuput'),
      )),
    );
  });
}
