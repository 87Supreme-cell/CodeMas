import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/schema_version.dart';

Map<String, Object?> _validLessonJson() => {
      'schemaVersion': 1,
      'id': 'missing-values',
      'order': 1,
      'title': 'The value might be missing',
      'summary': 'One sentence.',
      'quizId': 'missing-values',
      'sections': [
        {
          'id': 'missing-values.intro',
          'kind': 'text',
          'title': 'Intro',
          'body': 'Body.',
        },
        {
          'id': 'missing-values.key',
          'kind': 'checklist',
          'title': 'Key',
          'body': 'Body.',
          'items': ['one', 'two'],
        },
        {
          'id': 'missing-values.dart',
          'kind': 'code',
          'title': 'Dart',
          'body': 'Body.',
          'code': <String, Object?>{
            'language': 'dart',
            'variant': 'good',
            'source': "void main() => print('hi');",
            'expectedOutput': 'hi\n',
            'explanation': 'Why.',
          },
        },
      ],
    };

List<Object?> _sections(Map<String, Object?> json) =>
    json['sections']! as List<Object?>;

Map<String, Object?> _section(Map<String, Object?> json, int index) =>
    _sections(json)[index]! as Map<String, Object?>;

void main() {
  group('Lesson.fromJson', () {
    test('parses every section kind from valid JSON', () {
      final lesson = Lesson.fromJson(_validLessonJson());

      expect(lesson.id, 'missing-values');
      expect(lesson.sections, hasLength(3));
      expect(lesson.sections[0].kind, SectionKind.text);
      expect(lesson.sections[1].items, ['one', 'two']);
      final code = lesson.sections[2].code!;
      expect(code.language, CodeLanguage.dart);
      expect(code.variant, CodeVariant.good);
      expect(code.expectedOutput, 'hi\n');
    });

    test('accepts a null expectedOutput for fragments', () {
      final json = _validLessonJson();
      (_section(json, 2)['code']! as Map<String, Object?>)['expectedOutput'] =
          null;

      final lesson = Lesson.fromJson(json);

      expect(lesson.sections[2].code!.expectedOutput, isNull);
    });

    test('throws FormatException for an unsupported schemaVersion', () {
      final json = _validLessonJson()
        ..['schemaVersion'] = newestSchemaVersion + 1;

      expect(() => Lesson.fromJson(json), throwsFormatException);
    });

    test('throws FormatException when a required field is missing', () {
      final json = _validLessonJson()..remove('title');

      expect(() => Lesson.fromJson(json), throwsFormatException);
    });

    test('throws FormatException for an unknown section kind', () {
      final json = _validLessonJson();
      _section(json, 0)['kind'] = 'video';

      expect(() => Lesson.fromJson(json), throwsFormatException);
    });

    test('throws FormatException when a checklist has no items', () {
      final json = _validLessonJson();
      _section(json, 1)['items'] = <String>[];

      expect(() => Lesson.fromJson(json), throwsFormatException);
    });

    test('throws FormatException when a code section has no code', () {
      final json = _validLessonJson();
      _section(json, 2).remove('code');

      expect(() => Lesson.fromJson(json), throwsFormatException);
    });

    test('throws FormatException when a section id lacks the lesson prefix',
        () {
      final json = _validLessonJson();
      _section(json, 0)['id'] = 'other.intro';

      expect(() => Lesson.fromJson(json), throwsFormatException);
    });
  });

  group('Lesson.fromJson realWorld', () {
    Map<String, Object?> codeOf(Map<String, Object?> json) =>
        _section(json, 2)['code']! as Map<String, Object?>;

    const example = {
      'setting': 'Banking app',
      'scenario': 'An account lookup finds nothing.',
      'takeaway': 'Say so instead of showing a zero balance.',
    };

    test('is absent when not given', () {
      final lesson = Lesson.fromJson(_validLessonJson());

      expect(lesson.sections[2].code!.realWorld, isNull);
    });

    test('parses on a code example in schemaVersion 2', () {
      final json = _validLessonJson()..['schemaVersion'] = 2;
      codeOf(json)['realWorld'] = example;

      final realWorld = Lesson.fromJson(json).sections[2].code!.realWorld!;

      expect(realWorld.setting, 'Banking app');
      expect(realWorld.scenario, 'An account lookup finds nothing.');
      expect(realWorld.takeaway, 'Say so instead of showing a zero balance.');
    });

    test('throws FormatException in a schemaVersion 1 file', () {
      final json = _validLessonJson();
      codeOf(json)['realWorld'] = example;

      expect(() => Lesson.fromJson(json), throwsFormatException);
    });

    test('throws FormatException when a field is empty', () {
      final json = _validLessonJson()..['schemaVersion'] = 2;
      codeOf(json)['realWorld'] = {...example, 'scenario': ''};

      expect(() => Lesson.fromJson(json), throwsFormatException);
    });
  });

  group('schemaVersion 3 languages', () {
    Map<String, Object?> withCSharp(int version) {
      final json = _validLessonJson()..['schemaVersion'] = version;
      (_section(json, 2)['code']! as Map<String, Object?>)['language'] =
          'csharp';
      return json;
    }

    test('reads C# at schemaVersion 3', () {
      final lesson = Lesson.fromJson(withCSharp(3));

      expect(lesson.sections[2].code!.language, CodeLanguage.csharp);
      expect(CodeLanguage.csharp.label, 'C#');
    });

    test('rejects C# before schemaVersion 3', () {
      expect(() => Lesson.fromJson(withCSharp(2)), throwsFormatException);
    });
  });

  group('focus', () {
    const lesson = Lesson(
      id: 'l',
      order: 1,
      title: 'T',
      summary: 'S',
      quizId: 'l',
      sections: [
        Section(id: 'l.intro', kind: SectionKind.text, title: 'I', body: 'B'),
        Section(
          id: 'l.bad',
          kind: SectionKind.code,
          title: 'Bad',
          body: 'B',
          code: CodeExample(
            language: CodeLanguage.python,
            variant: CodeVariant.bad,
            source: 'x',
            expectedOutput: null,
            explanation: 'E',
          ),
        ),
        Section(
          id: 'l.dart',
          kind: SectionKind.code,
          title: 'Dart',
          body: 'B',
          code: CodeExample(
            language: CodeLanguage.dart,
            variant: CodeVariant.good,
            source: 'x',
            expectedOutput: null,
            explanation: 'E',
          ),
        ),
        Section(
          id: 'l.rust',
          kind: SectionKind.code,
          title: 'Rust',
          body: 'B',
          code: CodeExample(
            language: CodeLanguage.rust,
            variant: CodeVariant.good,
            source: 'x',
            expectedOutput: null,
            explanation: 'E',
          ),
        ),
      ],
    );

    test('languages lists every language with code in the lesson', () {
      expect(lesson.languages,
          {CodeLanguage.python, CodeLanguage.dart, CodeLanguage.rust});
    });

    test('sectionsFor keeps bad versions and the focus language only', () {
      expect(lesson.sectionsFor(CodeLanguage.dart).map((s) => s.id),
          ['l.intro', 'l.bad', 'l.dart']);
      expect(lesson.otherLanguageSections(CodeLanguage.dart).map((s) => s.id),
          ['l.rust']);
    });

    test('with no focus, nothing is folded away', () {
      expect(lesson.sectionsFor(null), hasLength(4));
      expect(lesson.otherLanguageSections(null), isEmpty);
    });
  });
}
