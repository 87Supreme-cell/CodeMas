import 'package:flutter/foundation.dart';

import '../../data/repositories/lesson/lesson_repository.dart';
import '../../data/repositories/progress/progress_repository.dart';
import '../../domain/models/lesson.dart';
import '../../domain/models/progress.dart';
import '../../domain/models/quiz.dart';
import '../../utils/result.dart';

/// Each lesson's progress, keyed by lesson id. A record that can't be read
/// is logged and left out (shown as no progress) so one bad record doesn't
/// hide the rest.
Future<Map<String, Progress>> loadLessonProgress(
  ProgressRepository repository,
  List<Lesson> lessons,
) async {
  final progress = <String, Progress>{};
  for (final lesson in lessons) {
    switch (await repository.getProgress(lesson.id)) {
      case Ok(:final value):
        progress[lesson.id] = value;
      case Error(:final error):
        debugPrint('Unreadable progress for ${lesson.id}: $error');
    }
  }
  return Map.unmodifiable(progress);
}

/// Each lesson's quiz question count, keyed by lesson id. A quiz that can't
/// be read is logged and left out (an unknown count).
Future<Map<String, int>> loadQuestionCounts(
  LessonRepository repository,
  List<Lesson> lessons,
) async {
  final counts = <String, int>{};
  for (final lesson in lessons) {
    switch (await repository.getQuiz(lesson.quizId)) {
      case Ok<Quiz>(:final value):
        counts[lesson.id] = value.questions.length;
      case Error(:final error):
        debugPrint('No quiz for ${lesson.id}: $error');
    }
  }
  return Map.unmodifiable(counts);
}
