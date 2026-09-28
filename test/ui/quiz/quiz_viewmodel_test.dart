import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/ui/quiz/view_models/quiz_viewmodel.dart';

import '../../testing/fakes.dart';

final _now = DateTime.utc(2026, 1, 1);

Future<QuizViewModel> _loadedViewModel(
  FakeProgressRepository progress, {
  FakeTeacherRepository? teacher,
}) async {
  final viewModel = QuizViewModel(
    lessonId: 'sample',
    lessonRepository: FakeLessonRepository(),
    progressRepository: progress,
    teacherRepository: teacher ?? FakeTeacherRepository(),
    focus: CodeLanguage.dart,
    clock: () => _now,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

Future<void> _answer(QuizViewModel viewModel, List<String> choiceIds) async {
  for (final id in choiceIds) {
    viewModel
      ..selectChoice(id)
      ..next();
  }
  await Future<void>.delayed(Duration.zero);
}

void main() {
  test('scores only against the answer key', () async {
    final viewModel = await _loadedViewModel(FakeProgressRepository());

    await _answer(viewModel, ['a', 'a']);

    expect(viewModel.isFinished, isTrue);
    expect(viewModel.score, 1);
    expect(viewModel.passed, isFalse);
  });

  test('an answer is locked once chosen', () async {
    final viewModel = await _loadedViewModel(FakeProgressRepository());

    viewModel
      ..selectChoice('b')
      ..selectChoice('a');

    expect(viewModel.selectedChoiceId, 'b');
  });

  test('next does nothing until the question is answered', () async {
    final viewModel = await _loadedViewModel(FakeProgressRepository());

    viewModel.next();

    expect(viewModel.questionIndex, 0);
  });

  test('saves the attempt but not completion if sections were skipped',
      () async {
    final progress = FakeProgressRepository();
    final viewModel = await _loadedViewModel(progress);

    await _answer(viewModel, ['a', 'b']);

    final saved = progress.saved['sample']!;
    expect(saved.quizBestScore, 2);
    expect(saved.quizAttempts, 1);
    expect(saved.completedAt, isNull);
  });

  test('marks the lesson completed when passed and every section viewed',
      () async {
    final progress = FakeProgressRepository()
      ..saved['sample'] = const Progress.empty('sample')
          .withSectionViewed('sample.intro')
          .withSectionViewed('sample.code');
    final viewModel = await _loadedViewModel(progress);

    await _answer(viewModel, ['a', 'b']);

    expect(progress.saved['sample']!.completedAt, _now);
  });

  test('without a focus, completion needs every section', () async {
    final progress = FakeProgressRepository()
      ..saved['sample'] = const Progress.empty('sample')
          .withSectionViewed('sample.intro')
          .withSectionViewed('sample.code');
    final viewModel = QuizViewModel(
      lessonId: 'sample',
      lessonRepository: FakeLessonRepository(),
      progressRepository: progress,
      teacherRepository: FakeTeacherRepository(),
      clock: () => _now,
    );
    await Future<void>.delayed(Duration.zero);

    await _answer(viewModel, ['a', 'b']);

    expect(progress.saved['sample']!.completedAt, isNull);
  });

  test('reports a save failure instead of hiding it', () async {
    final progress = FakeProgressRepository()..failSaves = true;
    final viewModel = await _loadedViewModel(progress);

    await _answer(viewModel, ['a', 'b']);

    expect(viewModel.submit.error, isTrue);
  });

  test('restart clears answers for a new attempt', () async {
    final viewModel = await _loadedViewModel(FakeProgressRepository());
    await _answer(viewModel, ['a', 'b']);

    viewModel.restart();

    expect(viewModel.isFinished, isFalse);
    expect(viewModel.questionIndex, 0);
    expect(viewModel.selectedChoiceId, isNull);
  });

  test('load reports an error when content is missing', () async {
    final viewModel = QuizViewModel(
      lessonId: 'sample',
      lessonRepository: FakeLessonRepository(fail: true),
      progressRepository: FakeProgressRepository(),
      teacherRepository: FakeTeacherRepository(),
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.load.error, isTrue);
  });

  test('coaches a wrong answer and names the section to reread', () async {
    final viewModel = await _loadedViewModel(FakeProgressRepository());
    expect(viewModel.hasTeacherNotes, isTrue);
    expect(viewModel.selectedCoaching, isNull);

    viewModel.selectChoice('b');

    final coaching = viewModel.selectedCoaching!;
    expect(coaching.tempting, 'Wrong sounds like it could be a trick.');
    expect(viewModel.sectionTitle(coaching.reread), 'Some code');
  });

  test(
      'a right answer gets no tempting note, but the teacher can still '
      'explain the wrong choices', () async {
    final viewModel = await _loadedViewModel(FakeProgressRepository());

    viewModel.selectChoice('a');

    expect(viewModel.selectedCoaching, isNull);
    expect(viewModel.currentCoaching.map((c) => c.choice.id), ['b']);
    expect(viewModel.currentCoaching.single.coaching.reread, 'sample.code');
  });

  test('without teacher notes the quiz has no teacher', () async {
    final viewModel = await _loadedViewModel(
      FakeProgressRepository(),
      teacher: FakeTeacherRepository(notes: const {}),
    );

    viewModel.selectChoice('b');

    expect(viewModel.load.completed, isTrue);
    expect(viewModel.hasTeacherNotes, isFalse);
    expect(viewModel.selectedCoaching, isNull);
    expect(viewModel.currentCoaching, isEmpty);
  });
}
