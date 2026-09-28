import 'package:flutter/foundation.dart';

import 'lesson.dart';
import 'progress.dart';

/// One lesson's progress, counted over the sections a learner focused on
/// the report's language works through.
@immutable
class LessonProgressRow {
  const LessonProgressRow({
    required this.lesson,
    required this.sectionsRead,
    required this.sectionCount,
    required this.bestScore,
    required this.questionCount,
    required this.attempts,
    required this.completedAt,
  });

  final Lesson lesson;
  final int sectionsRead;
  final int sectionCount;

  /// Best number of correct answers, or null before any attempt.
  final int? bestScore;

  /// Questions in the lesson's quiz; 0 when unknown.
  final int questionCount;
  final int attempts;
  final DateTime? completedAt;

  bool get isCompleted => completedAt != null;
  bool get isStarted => sectionsRead > 0 || attempts > 0;
}

@immutable
class ProgressReport {
  const ProgressReport(this.rows);

  final List<LessonProgressRow> rows;

  int get lessonsDone => rows.where((r) => r.isCompleted).length;
  int get sectionsRead => rows.fold(0, (sum, r) => sum + r.sectionsRead);
  int get sectionCount => rows.fold(0, (sum, r) => sum + r.sectionCount);
  bool get hasAnyProgress => rows.any((r) => r.isStarted);

  /// The mean best quiz score as a percentage (0 to 100), over lessons
  /// with an attempt and a known question count; null when there are none.
  double? get averageQuizPercent {
    final scores = [
      for (final r in rows)
        if (r.bestScore case final best? when r.questionCount > 0)
          best / r.questionCount,
    ];
    if (scores.isEmpty) return null;
    return scores.reduce((a, b) => a + b) / scores.length * 100;
  }
}

/// One row per lesson that includes [focus] (every lesson when null),
/// counting the sections a learner focused on [focus] works through.
/// [progress] and [questionCounts] are keyed by lesson id; a missing entry
/// means no progress, or an unknown question count.
ProgressReport buildProgressReport({
  required List<Lesson> lessons,
  required Map<String, Progress> progress,
  required Map<String, int> questionCounts,
  required CodeLanguage? focus,
}) =>
    ProgressReport(List.unmodifiable([
      for (final lesson in lessons)
        if (focus == null || lesson.languages.contains(focus))
          _row(
            lesson,
            progress[lesson.id] ?? Progress.empty(lesson.id),
            questionCounts[lesson.id] ?? 0,
            focus,
          ),
    ]));

LessonProgressRow _row(
  Lesson lesson,
  Progress progress,
  int questionCount,
  CodeLanguage? focus,
) {
  final sections = lesson.sectionsFor(focus);
  return LessonProgressRow(
    lesson: lesson,
    sectionsRead:
        sections.where((s) => progress.sectionsViewed.contains(s.id)).length,
    sectionCount: sections.length,
    bestScore: progress.quizBestScore,
    questionCount: questionCount,
    attempts: progress.quizAttempts,
    completedAt: progress.completedAt,
  );
}
