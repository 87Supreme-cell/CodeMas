import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/finish_line.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress_report.dart';
import 'package:reading_good_code/domain/models/quiz.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';

import '../../testing/project_fixture.dart';

final _monday = DateTime.utc(2026, 9, 28, 12);
final _tuesday = DateTime.utc(2026, 9, 29, 12);

LessonProgressRow _row(
  String id, {
  DateTime? completedAt,
  int? best,
  int questions = 5,
}) =>
    LessonProgressRow(
      lesson: Lesson(
        id: id,
        order: 1,
        title: 'Lesson $id',
        summary: 'A lesson.',
        quizId: id,
        sections: const [],
      ),
      sectionsRead: 0,
      sectionCount: 0,
      bestScore: best,
      questionCount: questions,
      attempts: best == null ? 0 : 1,
      completedAt: completedAt,
    );

TourRecord _toured(int best) =>
    const TourRecord(projectId: 'sample-project').finished(best);

void main() {
  test('passMarkFor is 80% of the questions, rounded up', () {
    expect(passMarkFor(5), 4);
    expect(passMarkFor(4), 4);
    expect(passMarkFor(2), 2);
    expect(passMarkFor(0), 0);
  });

  test('a lesson step is done once completed with 80% or more', () {
    expect(isLessonStepDone(_row('a', completedAt: _monday, best: 4)), isTrue);
    expect(isLessonStepDone(_row('b', completedAt: _monday, best: 3)), isFalse);
    expect(isLessonStepDone(_row('c', best: 5)), isFalse);
  });

  test('a tour step is done once finished at half the points or more', () {
    // The fixture project has three scored stops: 9 points.
    expect(isTourStepDone(sampleProject, _toured(5)), isTrue);
    expect(isTourStepDone(sampleProject, _toured(4)), isFalse);
    expect(
      isTourStepDone(
        sampleProject,
        const TourRecord(projectId: 'sample-project', attempt: TourAttempt()),
      ),
      isFalse,
    );
    expect(isTourStepDone(sampleProject, null), isFalse);
  });

  test('counts the lessons in the report, then every project', () {
    final line = FinishLine.from(
      report: ProgressReport([
        _row('a', completedAt: _monday, best: 5),
        _row('b'),
      ]),
      projects: [sampleProject, sampleProjectVariant(id: 'other-project')],
      tours: {'sample-project': _toured(5)},
    );

    expect(line.steps.map((s) => s.id),
        ['a', 'b', 'sample-project', 'other-project']);
    expect(line.lessonSteps.map((s) => s.isDone), [true, false]);
    expect(line.tourSteps.map((s) => s.isDone), [true, false]);
    expect(line.stepsDone, 2);
    expect(line.stepCount, 4);
    expect(line.isFinished, isFalse);
    expect(line.finishedAt, isNull);
  });

  test('finished when every step is done, on the latest lesson completion', () {
    final line = FinishLine.from(
      report: ProgressReport([
        _row('a', completedAt: _tuesday, best: 4),
        _row('b', completedAt: _monday, best: 5),
      ]),
      projects: [sampleProject],
      tours: {'sample-project': _toured(9)},
    );

    expect(line.isFinished, isTrue);
    expect(line.finishedAt, _tuesday);
  });

  test('with no steps there is nothing to finish', () {
    final line = FinishLine.from(
      report: const ProgressReport([]),
      projects: const [],
      tours: const {},
    );

    expect(line.stepCount, 0);
    expect(line.isFinished, isFalse);
    expect(line.finishedAt, isNull);
  });
}
