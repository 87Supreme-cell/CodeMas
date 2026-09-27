// Checks every real file in content/ against docs/contract.md, including the
// cross-file rules a single model can't see (ids match file names, quizzes
// point at real lessons, section ids are unique across all content).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/quiz.dart';

Map<String, Map<String, Object?>> _readDirectory(String path) => {
      for (final file in Directory(path)
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json')))
        file.uri.pathSegments.last.replaceAll('.json', ''):
            jsonDecode(file.readAsStringSync()) as Map<String, Object?>,
    };

void main() {
  final lessonJson = _readDirectory('content/lessons');
  final quizJson = _readDirectory('content/quizzes');

  test('there is at least one lesson', () {
    expect(lessonJson, isNotEmpty);
  });

  group('lessons', () {
    final lessons = {
      for (final entry in lessonJson.entries)
        entry.key: Lesson.fromJson(entry.value),
    };

    test('each id equals its file name', () {
      for (final MapEntry(key: fileName, value: lesson) in lessons.entries) {
        expect(lesson.id, fileName);
      }
    });

    test('order values are unique', () {
      final orders = lessons.values.map((l) => l.order).toList();
      expect(orders.toSet(), hasLength(orders.length));
    });

    test('section ids are unique across all lessons', () {
      final ids = [
        for (final lesson in lessons.values)
          for (final section in lesson.sections) section.id,
      ];
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('each quizId points at an existing quiz for that lesson', () {
      for (final lesson in lessons.values) {
        expect(quizJson.keys, contains(lesson.quizId));
        expect(Quiz.fromJson(quizJson[lesson.quizId]!).lessonId, lesson.id);
      }
    });
  });

  group('quizzes', () {
    test('each id equals its file name and points at a real lesson', () {
      for (final MapEntry(key: fileName, value: json) in quizJson.entries) {
        final quiz = Quiz.fromJson(json);
        expect(quiz.id, fileName);
        expect(lessonJson.keys, contains(quiz.lessonId));
      }
    });

    test('question ids are unique within each quiz', () {
      for (final json in quizJson.values) {
        final ids = Quiz.fromJson(json).questions.map((q) => q.id).toList();
        expect(ids.toSet(), hasLength(ids.length));
      }
    });
  });
}
