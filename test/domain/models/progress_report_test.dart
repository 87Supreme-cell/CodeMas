import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/progress_report.dart';

import '../../testing/fakes.dart';

void main() {
  final read = Progress(
    lessonId: 'sample',
    sectionsViewed: const {'sample.intro', 'sample.python'},
    quizBestScore: 1,
    quizAttempts: 2,
    completedAt: DateTime.utc(2026, 9, 27),
  );

  test('counts only the focused sections for a language', () {
    final report = buildProgressReport(
      lessons: const [sampleLesson],
      progress: {'sample': read},
      questionCounts: const {'sample': 2},
      focus: CodeLanguage.dart,
    );

    final row = report.rows.single;
    expect(row.sectionsRead, 1);
    expect(row.sectionCount, 2);
    expect(row.bestScore, 1);
    expect(row.attempts, 2);
    expect(row.isCompleted, isTrue);
    expect(report.lessonsDone, 1);
    expect(report.averageQuizPercent, 50);
  });

  test('counts every section with no focus', () {
    final report = buildProgressReport(
      lessons: const [sampleLesson],
      progress: {'sample': read},
      questionCounts: const {'sample': 2},
      focus: null,
    );

    expect(report.sectionsRead, 2);
    expect(report.sectionCount, 3);
  });

  test('leaves out lessons without the focused language', () {
    final report = buildProgressReport(
      lessons: const [sampleLesson],
      progress: const {},
      questionCounts: const {},
      focus: CodeLanguage.csharp,
    );

    expect(report.rows, isEmpty);
    expect(report.hasAnyProgress, isFalse);
  });

  test('has no quiz average before any attempt', () {
    final report = buildProgressReport(
      lessons: const [sampleLesson],
      progress: const {},
      questionCounts: const {'sample': 2},
      focus: null,
    );

    expect(report.rows.single.isStarted, isFalse);
    expect(report.averageQuizPercent, isNull);
  });
}
