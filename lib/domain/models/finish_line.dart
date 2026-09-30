import 'package:flutter/foundation.dart';

import 'progress_report.dart';
import 'project.dart';
import 'quiz.dart';
import 'tour_record.dart';
import 'tour_score.dart';

enum FinishStepKind { lesson, tour }

/// One step to the finish line: a lesson in the chosen language, or an
/// Extra credit tour.
@immutable
class FinishStep {
  const FinishStep({
    required this.kind,
    required this.id,
    required this.title,
    required this.isDone,
    this.completedAt,
  });

  final FinishStepKind kind;

  /// The lesson id or the project id.
  final String id;
  final String title;
  final bool isDone;

  /// When the lesson was completed. Tours save no date, so a tour step
  /// always has none.
  final DateTime? completedAt;
}

/// Completed, with a best quiz score of at least 80% of the questions.
bool isLessonStepDone(LessonProgressRow row) =>
    row.isCompleted && (row.bestScore ?? 0) >= passMarkFor(row.questionCount);

/// Finished at least once, with a best score of at least half the maximum.
bool isTourStepDone(Project project, TourRecord? record) =>
    record != null &&
    record.isFinished &&
    (record.bestScore ?? 0) * 2 >= maxScoreFor(project);

/// Every step to the end of CodeMas in one language: its lessons, then every
/// project's tour. Counted from saved progress each time, never stored, so
/// new lessons and projects join by themselves.
@immutable
class FinishLine {
  const FinishLine(this.steps);

  /// [report] holds the chosen language's lessons; [tours] is keyed by
  /// project id, and a project missing from it hasn't been toured.
  factory FinishLine.from({
    required ProgressReport report,
    required List<Project> projects,
    required Map<String, TourRecord> tours,
  }) =>
      FinishLine(List.unmodifiable([
        for (final row in report.rows)
          FinishStep(
            kind: FinishStepKind.lesson,
            id: row.lesson.id,
            title: row.lesson.title,
            isDone: isLessonStepDone(row),
            completedAt: row.completedAt,
          ),
        for (final project in projects)
          FinishStep(
            kind: FinishStepKind.tour,
            id: project.id,
            title: project.title,
            isDone: isTourStepDone(project, tours[project.id]),
          ),
      ]));

  final List<FinishStep> steps;

  List<FinishStep> get lessonSteps => _ofKind(FinishStepKind.lesson);
  List<FinishStep> get tourSteps => _ofKind(FinishStepKind.tour);

  int get stepCount => steps.length;
  int get stepsDone => steps.where((step) => step.isDone).length;

  bool get isFinished => steps.isNotEmpty && stepsDone == stepCount;

  /// When the finish line was reached: the latest completion among its
  /// steps. Only lessons save a date, so this is the latest lesson
  /// completion. Null until finished.
  DateTime? get finishedAt {
    if (!isFinished) return null;
    DateTime? latest;
    for (final step in steps) {
      final at = step.completedAt;
      if (at != null && (latest == null || at.isAfter(latest))) latest = at;
    }
    return latest;
  }

  List<FinishStep> _ofKind(FinishStepKind kind) =>
      List.unmodifiable(steps.where((step) => step.kind == kind));
}
