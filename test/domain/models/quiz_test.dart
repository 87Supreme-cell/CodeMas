import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/quiz.dart';
import 'package:reading_good_code/domain/models/schema_version.dart';

Map<String, Object?> _validQuizJson() => {
      'schemaVersion': 1,
      'id': 'missing-values',
      'lessonId': 'missing-values',
      'questions': [
        {
          'id': 'q1',
          'prompt': 'Pick one.',
          'choices': [
            {'id': 'a', 'text': 'A'},
            {'id': 'b', 'text': 'B'},
          ],
          'correctChoiceId': 'b',
          'explanation': 'Because.',
        },
      ],
    };

Map<String, Object?> _question(Map<String, Object?> json) =>
    (json['questions']! as List<Object?>).first! as Map<String, Object?>;

void main() {
  group('Quiz.fromJson', () {
    test('parses a valid quiz', () {
      final quiz = Quiz.fromJson(_validQuizJson());

      expect(quiz.lessonId, 'missing-values');
      expect(quiz.questions.single.choices, hasLength(2));
      expect(quiz.questions.single.correctChoiceId, 'b');
    });

    test('throws FormatException when correctChoiceId matches no choice', () {
      final json = _validQuizJson();
      _question(json)['correctChoiceId'] = 'z';

      expect(() => Quiz.fromJson(json), throwsFormatException);
    });

    test('throws FormatException for fewer than two choices', () {
      final json = _validQuizJson();
      _question(json)['choices'] = [
        {'id': 'a', 'text': 'A'},
      ];

      expect(() => Quiz.fromJson(json), throwsFormatException);
    });

    test('throws FormatException for duplicate choice ids', () {
      final json = _validQuizJson();
      _question(json)['choices'] = [
        {'id': 'a', 'text': 'A'},
        {'id': 'a', 'text': 'B'},
      ];

      expect(() => Quiz.fromJson(json), throwsFormatException);
    });

    test('throws FormatException for an empty question list', () {
      final json = _validQuizJson()..['questions'] = <Object?>[];

      expect(() => Quiz.fromJson(json), throwsFormatException);
    });
  });

  group('Quiz.passMark', () {
    test('is 80% of the question count, rounded up', () {
      final json = _validQuizJson();
      final question = _question(json);
      json['questions'] = List.generate(
        5,
        (i) => {...question, 'id': 'q$i'},
      );

      expect(Quiz.fromJson(json).passMark, 4);
    });
  });

  group('Quiz.fromJson realWorld', () {
    const example = {
      'setting': 'Ride-share app',
      'scenario': 'A driver lookup returns nothing.',
      'takeaway': 'Handle the missing case on purpose.',
    };

    test('is absent when not given', () {
      expect(
          Quiz.fromJson(_validQuizJson()).questions.single.realWorld, isNull);
    });

    test('parses on a question in schemaVersion 2', () {
      final json = _validQuizJson()..['schemaVersion'] = 2;
      _question(json)['realWorld'] = example;

      final realWorld = Quiz.fromJson(json).questions.single.realWorld!;

      expect(realWorld.setting, 'Ride-share app');
    });

    test('throws FormatException in a schemaVersion 1 file', () {
      final json = _validQuizJson();
      _question(json)['realWorld'] = example;

      expect(() => Quiz.fromJson(json), throwsFormatException);
    });

    test('throws FormatException for an unsupported schemaVersion', () {
      final json = _validQuizJson()
        ..['schemaVersion'] = newestSchemaVersion + 1;

      expect(() => Quiz.fromJson(json), throwsFormatException);
    });
  });
}
