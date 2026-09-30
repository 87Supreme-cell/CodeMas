import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';
import 'package:reading_good_code/ui/core/view_models/celebrations_viewmodel.dart';

import '../../testing/fakes.dart';
import '../../testing/reward_fakes.dart';
import '../../testing/tour_fakes.dart';

const _lessonBadges = {'first-lesson', 'halfway', 'all-lessons'};

/// The only lesson, completed with 2 of 2 on its quiz.
FakeProgressRepository _lessonDone() => FakeProgressRepository()
  ..saved['sample'] = completedProgress('sample', quizScore: 2);

FakeTourProgressRepository _toured() => FakeTourProgressRepository(records: {
      'sample-project': finishedTourRecord('sample-project'),
    });

Future<CelebrationsViewModel> _loaded({
  FakeRewardsRepository? rewards,
  FakeProgressRepository? progress,
  FakeTourProgressRepository? tours,
}) async {
  final viewModel = CelebrationsViewModel(
    rewardsRepository: rewards ?? FakeRewardsRepository(),
    lessonRepository: FakeLessonRepository(),
    progressRepository: progress ?? FakeProgressRepository(),
    projectRepository: FakeProjectRepository(),
    tourProgressRepository: tours ?? FakeTourProgressRepository(),
  );
  addTearDown(viewModel.dispose);
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  test('starts on the saved switch', () async {
    final viewModel =
        await _loaded(rewards: FakeRewardsRepository(isOn: false));

    expect(viewModel.isOn, isFalse);
  });

  test('switching saves it at once', () async {
    final rewards = FakeRewardsRepository();
    final viewModel = await _loaded(rewards: rewards);
    var notified = 0;
    viewModel.addListener(() => notified++);

    await viewModel.setOn(false);

    expect(viewModel.isOn, isFalse);
    expect(rewards.isOn, isFalse);
    expect(notified, 1);
  });

  test('a completed lesson whose badges were celebrated says Lesson complete!',
      () async {
    final viewModel = await _loaded(
      rewards: FakeRewardsRepository(celebrated: {..._lessonBadges}),
      progress: _lessonDone(),
    );
    var notified = 0;
    viewModel.addListener(() => notified++);

    await viewModel.celebrate(
        event: RewardEvent.lessonCompleted, language: CodeLanguage.dart);

    expect(viewModel.pending!.title, 'Lesson complete!');
    expect(notified, 1);
  });

  test('new badges take its place, and each celebrates once', () async {
    final rewards = FakeRewardsRepository();
    final viewModel = await _loaded(rewards: rewards, progress: _lessonDone());

    await viewModel.celebrate(
        event: RewardEvent.lessonCompleted, language: CodeLanguage.dart);

    expect(viewModel.takePending()!.title, 'Badge: All lessons');
    expect(rewards.celebrated, _lessonBadges);

    await viewModel.celebrate(
        event: RewardEvent.quizPassed, language: CodeLanguage.dart);

    expect(viewModel.takePending()!.title, 'Quiz passed');
  });

  test('reaching the finish line celebrates Finished', () async {
    final rewards = FakeRewardsRepository(celebrated: {..._lessonBadges});
    final viewModel = await _loaded(
        rewards: rewards, progress: _lessonDone(), tours: _toured());

    await viewModel.celebrate(
        event: RewardEvent.tourCompleted, language: CodeLanguage.dart);

    final celebration = viewModel.takePending()!;
    expect(celebration.title, 'Badge: Finished');
    expect(celebration.actionLabel, 'View certificate');
    expect(rewards.celebrated, containsAll(['tour-guide', 'finished']));
  });

  test('switched off, nothing shows, but new badges are still marked',
      () async {
    final rewards = FakeRewardsRepository(isOn: false);
    final viewModel = await _loaded(rewards: rewards, progress: _lessonDone());

    await viewModel.celebrate(
        event: RewardEvent.lessonCompleted, language: CodeLanguage.dart);

    expect(viewModel.pending, isNull);
    expect(rewards.celebrated, _lessonBadges);
  });

  test('without a language only the event counts', () async {
    final rewards = FakeRewardsRepository();
    final viewModel = await _loaded(rewards: rewards, progress: _lessonDone());

    await viewModel.celebrate(event: RewardEvent.tutorSessionFinished);

    expect(viewModel.pending!.title, 'Session finished');
    expect(rewards.celebrated, isEmpty);
  });

  test('no event and no new badge shows nothing', () async {
    final viewModel = await _loaded();
    var notified = 0;
    viewModel.addListener(() => notified++);

    await viewModel.celebrate(language: CodeLanguage.dart);

    expect(viewModel.pending, isNull);
    expect(notified, 0);
  });

  test('takePending hands the celebration over once', () async {
    final viewModel = await _loaded();
    await viewModel.celebrate(event: RewardEvent.quizPassed);

    expect(viewModel.takePending(), isNotNull);
    expect(viewModel.takePending(), isNull);
    expect(viewModel.pending, isNull);
  });

  test('overlapping calls decide a badge once, and a toast keeps it', () async {
    final rewards = FakeRewardsRepository();
    final viewModel = await _loaded(rewards: rewards, progress: _lessonDone());

    final first = viewModel.celebrate(
        event: RewardEvent.lessonCompleted, language: CodeLanguage.dart);
    final second = viewModel.celebrate(
        event: RewardEvent.quizPassed, language: CodeLanguage.dart);
    await Future.wait([first, second]);

    expect(viewModel.takePending()!.title, 'Badge: All lessons');
    expect(viewModel.takePending(), isNull);
  });
}
