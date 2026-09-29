import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/planted_mistake.dart';

typedef _Json = Map<String, Object?>;

/// A schemaVersion 5 lesson with a text section and two rounds: a JSON one
/// the parser catches and an HTML one found in review. Every call returns a
/// fresh copy, so a test can break one field.
_Json _roundLessonJson() => {
      'schemaVersion': 5,
      'id': 'spot',
      'order': 5,
      'title': 'Find the mistake: JSON',
      'summary': 'One sentence.',
      'quizId': 'spot',
      'sections': [
        {
          'id': 'spot.intro',
          'kind': 'text',
          'title': 'Intro',
          'body': 'Body.',
        },
        {
          'id': 'spot.quotes',
          'kind': 'findMistake',
          'title': 'Quotes',
          'body': 'Tap the line with the mistake.',
          'code': <String, Object?>{
            'language': 'json',
            'variant': 'bad',
            'source': '{\n  \'name\': "Ada",\n  "age": 36\n}\n\n',
            'realWorld': {
              'setting': 'Settings file',
              'scenario': 'An app will not start because of one quote.',
              'takeaway': 'JSON strings use double quotes.',
            },
          },
          'mistake': <String, Object?>{
            'line': 2,
            'explanation': 'JSON needs double quotes around names.',
            'checkedBy': 'validator',
            'fixed': '{\n  "name": "Ada",\n  "age": 36\n}',
            'changedLines': [2],
            'validatorMessage': 'Expecting property name',
          },
        },
        {
          'id': 'spot.button',
          'kind': 'findMistake',
          'title': 'A button',
          'body': 'Tap the line a screen reader gets wrong.',
          'code': <String, Object?>{
            'language': 'html',
            'variant': 'bad',
            'source': '<p>Menu</p>\n<div onclick="order()">Order</div>',
          },
          'mistake': <String, Object?>{
            'line': 2,
            'explanation': 'A div is not a button to a screen reader.',
            'checkedBy': 'review',
            'fixed': '<p>Menu</p>\n<button type="button">Order</button>\n'
                '<p>Thanks</p>',
            'changedLines': [2, 3],
          },
        },
      ],
    };

_Json _round(_Json json, [int index = 1]) =>
    (json['sections']! as List<Object?>)[index]! as _Json;

_Json _code(_Json json, [int index = 1]) =>
    _round(json, index)['code']! as _Json;

_Json _mistake(_Json json, [int index = 1]) =>
    _round(json, index)['mistake']! as _Json;

void main() {
  test('parses a validator round', () {
    final section = Lesson.fromJson(_roundLessonJson()).sections[1];

    expect(section.kind, SectionKind.findMistake);
    final code = section.code!;
    expect(code.language, CodeLanguage.json);
    expect(code.variant, CodeVariant.bad);
    expect(code.expectedOutput, isNull);
    expect(code.explanation, isNull);
    expect(code.realWorld!.setting, 'Settings file');
    final mistake = section.mistake!;
    expect(mistake.line, 2);
    expect(mistake.explanation, 'JSON needs double quotes around names.');
    expect(mistake.checkedBy, MistakeCheck.validator);
    expect(mistake.fixed, startsWith('{\n  "name"'));
    expect(mistake.changedLines, [2]);
    expect(mistake.validatorMessage, 'Expecting property name');
  });

  test('parses a review round, where a changed line can be an added one', () {
    final section = Lesson.fromJson(_roundLessonJson()).sections[2];

    expect(section.code!.language, CodeLanguage.html);
    expect(section.code!.realWorld, isNull);
    expect(section.mistake!.checkedBy, MistakeCheck.review);
    expect(section.mistake!.validatorMessage, isNull);
    expect(section.mistake!.changedLines, [2, 3]);
  });

  test('other sections have no mistake', () {
    expect(Lesson.fromJson(_roundLessonJson()).sections[0].mistake, isNull);
  });

  test('returns changed lines that cannot be changed', () {
    final mistake = Lesson.fromJson(_roundLessonJson()).sections[1].mistake!;

    expect(() => mistake.changedLines.add(3), throwsUnsupportedError);
  });

  group('rejects', () {
    final cases = <(String, void Function(_Json json))>[
      ('a round before schemaVersion 5', (json) => json['schemaVersion'] = 4),
      ('an unknown section key', (json) => _round(json)['items'] = ['a']),
      ('a round without code', (json) => _round(json).remove('code')),
      ('a round without a mistake', (json) => _round(json).remove('mistake')),
      ('an unknown code key', (json) => _code(json)['lang'] = 'json'),
      ('an expectedOutput', (json) => _code(json)['expectedOutput'] = 'x'),
      ('a null expectedOutput', (json) => _code(json)['expectedOutput'] = null),
      ('a code explanation', (json) => _code(json)['explanation'] = 'Why.'),
      (
        'a language other than html or json',
        (json) {
          _code(json)['language'] = 'python';
        }
      ),
      ('a good snippet', (json) => _code(json)['variant'] = 'good'),
      ('an unknown mistake key', (json) => _mistake(json)['hint'] = 'Look.'),
      ('line 0', (json) => _mistake(json)['line'] = 0),
      // The snippet ends in blank lines, which the code card drops.
      ('a line past the snippet', (json) => _mistake(json)['line'] = 5),
      // The line to tap must be a line the fix changes.
      (
        'a line that is not a changed line',
        (json) => _mistake(json)['line'] = 1
      ),
      ('an empty explanation', (json) => _mistake(json)['explanation'] = ''),
      ('an unknown checkedBy', (json) => _mistake(json)['checkedBy'] = 'ci'),
      ('an empty fixed', (json) => _mistake(json)['fixed'] = ''),
      ('no changed lines', (json) => _mistake(json)['changedLines'] = []),
      ('changed line 0', (json) => _mistake(json)['changedLines'] = [0, 2]),
      (
        'a changed line that is not a number',
        (json) => _mistake(json)['changedLines'] = ['2']
      ),
      (
        'a changed line the same as in the snippet',
        (json) => _mistake(json)['changedLines'] = [1, 2]
      ),
      (
        'a changed line past the end of fixed',
        (json) => _mistake(json)['changedLines'] = [2, 5]
      ),
      (
        'changed lines out of order',
        (json) => _mistake(json, 2)['changedLines'] = [3, 2]
      ),
      (
        'a repeated changed line',
        (json) => _mistake(json, 2)['changedLines'] = [2, 2]
      ),
      (
        'a validator round without a validatorMessage',
        (json) => _mistake(json).remove('validatorMessage')
      ),
      (
        'an empty validatorMessage',
        (json) => _mistake(json)['validatorMessage'] = ''
      ),
      (
        'a validatorMessage on a review round',
        (json) => _mistake(json, 2)['validatorMessage'] = 'Bad.'
      ),
      (
        'a null validatorMessage on a review round',
        (json) => _mistake(json, 2)['validatorMessage'] = null
      ),
    ];

    for (final (name, breakIt) in cases) {
      test(name, () {
        final json = _roundLessonJson();
        breakIt(json);

        expect(() => Lesson.fromJson(json), throwsFormatException);
      });
    }
  });

  test('schemaVersion 1 to 4 lessons still parse without rounds', () {
    for (var version = 1; version <= 4; version++) {
      final json = _roundLessonJson()
        ..['schemaVersion'] = version
        ..['sections'] = [_round(_roundLessonJson(), 0)];

      expect(Lesson.fromJson(json).sections.single.kind, SectionKind.text);
    }
  });
}
