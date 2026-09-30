import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';
import 'package:reading_good_code/ui/core/view_models/celebrations_viewmodel.dart';
import 'package:reading_good_code/ui/quiz/view_models/quiz_viewmodel.dart';
import 'package:reading_good_code/utils/result.dart';

import '../../testing/fakes.dart';
import '../../testing/reward_fakes.dart';
import '../../testing/tour_fakes.dart';

/// A rewards repository that breaks its contract and throws.
class _ThrowingRewards extends FakeRewardsRepository {
  @override
  Future<Result<Set<String>>> celebratedBadgeIds() async =>
      throw StateError('storage exploded');
}

CelebrationsViewModel _celebrations(FakeProgressRepository progress) {
  final viewModel = CelebrationsViewModel(
    rewardsRepository: _ThrowingRewards(),
    lessonRepository: FakeLessonRepository(),
    progressRepository: progress,
    projectRepository: FakeProjectRepository(),
    tourProgressRepository: FakeTourProgressRepository(),
  );
  addTearDown(viewModel.dispose);
  return viewModel;
}

void main() {
  test('celebrate completes normally when the rewards storage throws',
      () async {
    final viewModel = _celebrations(FakeProgressRepository());

    await expectLater(
      viewModel.celebrate(
          event: RewardEvent.lessonCompleted, language: CodeLanguage.dart),
      completes,
    );
  });

  test('a later celebration still runs after a failed one', () async {
    final viewModel = _celebrations(FakeProgressRepository());
    await viewModel.celebrate(
        event: RewardEvent.lessonCompleted, language: CodeLanguage.dart);

    await viewModel.celebrate(event: RewardEvent.quizPassed);

    expect(viewModel.pending?.title, isNotEmpty);
  });

  test('the quiz still yields its saved result when celebrating fails',
      () async {
    final progress = FakeProgressRepository()
      ..saved['sample'] = const Progress(
        lessonId: 'sample',
        sectionsViewed: {'sample.intro', 'sample.code'},
        quizBestScore: null,
        quizAttempts: 0,
        completedAt: null,
      );
    final quiz = QuizViewModel(
      lessonId: 'sample',
      lessonRepository: FakeLessonRepository(),
      progressRepository: progress,
      teacherRepository: FakeTeacherRepository(),
      focus: CodeLanguage.dart,
      clock: () => DateTime.utc(2026, 9, 30),
      celebrations: _celebrations(progress),
    );
    await Future<void>.delayed(Duration.zero);

    for (final id in ['a', 'b']) {
      quiz
        ..selectChoice(id)
        ..next();
    }
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(quiz.submit.result, isA<Ok<Progress>>());
    expect(progress.saved['sample']?.isCompleted, isTrue);
  });
}
