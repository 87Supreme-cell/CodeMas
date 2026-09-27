import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/ui/lesson/view_models/lesson_viewmodel.dart';

import '../../testing/fakes.dart';

Future<LessonViewModel> _loaded(FakeProgressRepository progress) async {
  final viewModel = LessonViewModel(
    lessonId: 'sample',
    lessonRepository: FakeLessonRepository(),
    progressRepository: progress,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  test('loads the lesson and its progress', () async {
    final viewModel = await _loaded(FakeProgressRepository());

    expect(viewModel.load.completed, isTrue);
    expect(viewModel.lesson!.id, 'sample');
  });

  test('reveal shows the output and records the section as viewed', () async {
    final progress = FakeProgressRepository();
    final viewModel = await _loaded(progress);

    viewModel.reveal('sample.code');
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.isRevealed('sample.code'), isTrue);
    expect(progress.saved['sample']!.sectionsViewed, {'sample.code'});
  });

  test('keeps the prediction the learner typed', () async {
    final viewModel = await _loaded(FakeProgressRepository());

    viewModel.updatePrediction('sample.code', 'hi');

    expect(viewModel.predictionFor('sample.code'), 'hi');
  });

  test('does not save the same section twice', () async {
    final progress = FakeProgressRepository();
    final viewModel = await _loaded(progress);

    await viewModel.markSectionViewed.execute('sample.intro');
    progress.failSaves = true;
    await viewModel.markSectionViewed.execute('sample.intro');

    expect(viewModel.markSectionViewed.completed, isTrue);
  });

  test('load reports an error for an unknown lesson', () async {
    final viewModel = LessonViewModel(
      lessonId: 'nope',
      lessonRepository: FakeLessonRepository(),
      progressRepository: FakeProgressRepository(),
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.load.error, isTrue);
  });
}
