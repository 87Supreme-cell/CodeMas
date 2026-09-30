import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/finish_line.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/ui/core/finish_line_loader.dart';
import 'package:reading_good_code/ui/core/lesson_progress.dart';

import '../../testing/fakes.dart';
import '../../testing/reward_fakes.dart';
import '../../testing/tour_fakes.dart';

Future<FinishLine?> _load({
  FakeLessonRepository? lessons,
  FakeProgressRepository? progress,
  FakeProjectRepository? projects,
  FakeTourProgressRepository? tours,
  CodeLanguage language = CodeLanguage.dart,
}) =>
    loadFinishLine(
      lessonRepository: lessons ?? FakeLessonRepository(),
      progressRepository: progress ?? FakeProgressRepository(),
      projectRepository: projects ?? FakeProjectRepository(),
      tourProgressRepository: tours ?? FakeTourProgressRepository(),
      language: language,
    );

Future<FinishLine?> _loadIfChosen(CodeLanguage? language) =>
    loadFinishLineIfChosen(
      lessonRepository: FakeLessonRepository(),
      progressRepository: FakeProgressRepository(),
      projectRepository: FakeProjectRepository(),
      tourProgressRepository: FakeTourProgressRepository(),
      language: language,
    );

void main() {
  test("loadQuestionCounts counts each lesson's quiz, leaving out missing ones",
      () async {
    const noQuiz = Lesson(
      id: 'no-quiz',
      order: 2,
      title: 'No quiz',
      summary: 'A lesson whose quiz is missing.',
      quizId: 'missing',
      sections: [],
    );

    final counts = await loadQuestionCounts(
        FakeLessonRepository(), const [sampleLesson, noQuiz]);

    expect(counts, {'sample': 2});
  });

  test('one step per lesson in the language, then one per project', () async {
    final line = await _load();

    expect(line!.steps.map((s) => s.id), ['sample', 'sample-project']);
    expect(line.stepsDone, 0);
  });

  test('a lesson without the language is not a step', () async {
    final line = await _load(language: CodeLanguage.csharp);

    expect(line!.steps.map((s) => s.id), ['sample-project']);
  });

  test('a passed lesson and a tour at half the points finish the line',
      () async {
    final done = completedProgress('sample', quizScore: 2);
    final line = await _load(
      progress: FakeProgressRepository()..saved['sample'] = done,
      tours: FakeTourProgressRepository(records: {
        'sample-project': finishedTourRecord('sample-project'),
      }),
    );

    expect(line!.isFinished, isTrue);
    expect(line.finishedAt, done.completedAt);
  });

  test('no finish line when lessons or projects cannot be read', () async {
    expect(await _load(lessons: FakeLessonRepository(fail: true)), isNull);
    expect(await _load(projects: FakeProjectRepository()..failProjects = true),
        isNull);
  });

  test('no language chosen means no finish line; a language loads it',
      () async {
    expect(await _loadIfChosen(null), isNull);
    expect(await _loadIfChosen(CodeLanguage.dart), isNotNull);
  });
}
