import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';
import 'package:reading_good_code/ui/quiz/view_models/quiz_viewmodel.dart';

import '../../testing/fakes.dart';
import '../../testing/reward_fakes.dart';

final _now = DateTime.utc(2026, 9, 30, 12);

const Progress _allRead = Progress(
  lessonId: 'sample',
  sectionsViewed: {'sample.intro', 'sample.code'},
  quizBestScore: null,
  quizAttempts: 0,
  completedAt: null,
);

Future<(QuizViewModel, FakeCelebrationSink)> _quiz(
  FakeProgressRepository progress,
) async {
  final sink = FakeCelebrationSink();
  final viewModel = QuizViewModel(
    lessonId: 'sample',
    lessonRepository: FakeLessonRepository(),
    progressRepository: progress,
    teacherRepository: FakeTeacherRepository(),
    focus: CodeLanguage.dart,
    clock: () => _now,
    celebrations: sink,
  );
  await Future<void>.delayed(Duration.zero);
  return (viewModel, sink);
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
  test('completing the lesson for the first time celebrates it', () async {
    final (viewModel, sink) =
        await _quiz(FakeProgressRepository()..saved['sample'] = _allRead);

    await _answer(viewModel, ['a', 'b']);

    expect(sink.calls, [
      (event: RewardEvent.lessonCompleted, language: CodeLanguage.dart),
    ]);
  });

  test('passing with sections still unread is a quiz pass', () async {
    final (viewModel, sink) = await _quiz(FakeProgressRepository());

    await _answer(viewModel, ['a', 'b']);

    expect(sink.calls, [
      (event: RewardEvent.quizPassed, language: CodeLanguage.dart),
    ]);
  });

  test('passing a lesson completed before is a quiz pass', () async {
    final done = _allRead.withQuizAttempt(2).markCompleted(_now);
    final (viewModel, sink) =
        await _quiz(FakeProgressRepository()..saved['sample'] = done);

    await _answer(viewModel, ['a', 'b']);

    expect(sink.calls.single.event, RewardEvent.quizPassed);
  });

  test('a failed attempt or a failed save celebrates nothing', () async {
    final (failed, failedSink) = await _quiz(FakeProgressRepository());
    await _answer(failed, ['b', 'a']);
    expect(failedSink.calls, isEmpty);

    final (unsaved, unsavedSink) =
        await _quiz(FakeProgressRepository()..failSaves = true);
    await _answer(unsaved, ['a', 'b']);
    expect(unsavedSink.calls, isEmpty);
  });
}
