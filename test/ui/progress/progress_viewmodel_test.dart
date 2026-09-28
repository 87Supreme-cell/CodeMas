import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/ui/progress/view_models/progress_viewmodel.dart';

import '../../testing/fakes.dart';

Future<ProgressViewModel> _loaded({
  CodeLanguage? language = CodeLanguage.dart,
  FakeProgressRepository? progress,
  FakeLessonRepository? lessons,
}) async {
  final viewModel = ProgressViewModel(
    lessonRepository: lessons ?? FakeLessonRepository(),
    progressRepository: progress ?? FakeProgressRepository(),
    language: language,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  final progress = FakeProgressRepository()
    ..saved['sample'] = const Progress.empty('sample')
        .withSectionViewed('sample.intro')
        .withSectionViewed('sample.python')
        .withQuizAttempt(2);

  test('counts the chosen language by default', () async {
    final viewModel = await _loaded(progress: progress);

    expect(viewModel.showAll, isFalse);
    final row = viewModel.report.rows.single;
    expect(row.sectionsRead, 1);
    expect(row.sectionCount, 2);
    expect(row.questionCount, 2);
    expect(viewModel.report.averageQuizPercent, 100);
  });

  test('can count every language instead', () async {
    final viewModel = await _loaded(progress: progress);
    var notified = 0;
    viewModel.addListener(() => notified++);

    viewModel.setShowAll(true);

    expect(viewModel.showAll, isTrue);
    expect(viewModel.report.sectionsRead, 2);
    expect(viewModel.report.sectionCount, 3);
    expect(notified, 1);
  });

  test('shows every language, only, when none is chosen', () async {
    final viewModel = await _loaded(language: null, progress: progress);

    viewModel.setShowAll(false);

    expect(viewModel.showAll, isTrue);
    expect(viewModel.report.sectionCount, 3);
  });

  test('shows unreadable progress as none', () async {
    final viewModel =
        await _loaded(progress: FakeProgressRepository()..failReads = true);

    expect(viewModel.load.completed, isTrue);
    expect(viewModel.report.hasAnyProgress, isFalse);
  });

  test('reports an error when lessons fail to load', () async {
    final viewModel = await _loaded(lessons: FakeLessonRepository(fail: true));

    expect(viewModel.load.error, isTrue);
  });
}
