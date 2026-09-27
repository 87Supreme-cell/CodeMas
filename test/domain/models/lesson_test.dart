import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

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
      final json = _validLessonJson()..['schemaVersion'] = 2;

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
}
