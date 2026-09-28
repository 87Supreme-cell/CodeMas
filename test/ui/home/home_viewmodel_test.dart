import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/resume_point.dart';
import 'package:reading_good_code/ui/home/view_models/home_viewmodel.dart';

import '../../testing/fakes.dart';

Future<HomeViewModel> _loaded(FakeSessionRepository session,
    {CodeLanguage? focus = CodeLanguage.dart,
    Lesson? lesson,
    FakeProgressRepository? progress}) async {
  final viewModel = HomeViewModel(
    languageRepository: FakeLanguageRepository(),
    lessonRepository: FakeLessonRepository(lesson: lesson),
    progressRepository: progress ?? FakeProgressRepository(),
    sessionRepository: session,
    focus: focus,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  test('counts the lessons that include each language', () async {
    final viewModel = await _loaded(FakeSessionRepository());

    expect(viewModel.languages.map((i) => i.profile.language),
        [CodeLanguage.dart, CodeLanguage.csharp]);
    expect(viewModel.languages.map((i) => i.lessonCount), [1, 0]);
  });

  test('shows where to resume, counting only the focused sections', () async {
    final session = FakeSessionRepository(
      resume: ResumePoint(
        lessonId: 'sample',
        sectionId: 'sample.code',
        updatedAt: DateTime.utc(2026),
      ),
    );

    final viewModel = await _loaded(session);

    final resume = viewModel.resume!;
    expect(resume.lesson.id, 'sample');
    expect(resume.sectionNumber, 2);
    expect(resume.sectionCount, 2);
  });

  test('counts the recent lessons it can place', () async {
    final session = FakeSessionRepository(recent: [
      _pointAt('sample.intro'),
      ResumePoint(
        lessonId: 'gone',
        sectionId: 'gone.intro',
        updatedAt: DateTime.utc(2026),
      ),
    ]);

    final viewModel = await _loaded(session);

    expect(viewModel.recentCount, 1);
    expect(session.recent.map((p) => p.lessonId), ['sample']);
  });

  test('has nothing to resume at first', () async {
    final viewModel = await _loaded(FakeSessionRepository());

    expect(viewModel.resume, isNull);
  });

  test('drops a resume point whose lesson no longer exists', () async {
    final session = FakeSessionRepository(
      resume: ResumePoint(
        lessonId: 'gone',
        sectionId: 'gone.intro',
        updatedAt: DateTime.utc(2026),
      ),
    );

    final viewModel = await _loaded(session);

    expect(viewModel.resume, isNull);
    expect(session.resume, isNull);
  });

  test('clears an unreadable recent list', () async {
    final session = FakeSessionRepository(resume: _pointAt('sample.intro'))
      ..failRecentRead = true;

    final viewModel = await _loaded(session);

    expect(viewModel.resume, isNull);
    expect(session.resume, isNull);
  });

  test('reports an error when lessons fail to load', () async {
    final viewModel = HomeViewModel(
      languageRepository: FakeLanguageRepository(),
      lessonRepository: FakeLessonRepository(fail: true),
      progressRepository: FakeProgressRepository(),
      sessionRepository: FakeSessionRepository(),
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.load.error, isTrue);
  });

  test('reports an error when languages fail to load', () async {
    final viewModel = HomeViewModel(
      languageRepository: FakeLanguageRepository(fail: true),
      lessonRepository: FakeLessonRepository(),
      progressRepository: FakeProgressRepository(),
      sessionRepository: FakeSessionRepository(),
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.load.error, isTrue);
  });

  test('sums up progress for the chosen language', () async {
    final progress = FakeProgressRepository()
      ..saved['sample'] = const Progress.empty('sample')
          .withSectionViewed('sample.intro')
          .markCompleted(DateTime.utc(2026));

    final viewModel =
        await _loaded(FakeSessionRepository(), progress: progress);

    expect(viewModel.progress.lessonsDone, 1);
    expect(viewModel.progress.rows, hasLength(1));
    expect(viewModel.progress.hasAnyProgress, isTrue);
  });

  test('has no progress at first', () async {
    final viewModel = await _loaded(FakeSessionRepository());

    expect(viewModel.progress.hasAnyProgress, isFalse);
  });
}

ResumePoint _pointAt(String sectionId) => ResumePoint(
      lessonId: 'sample',
      sectionId: sectionId,
      updatedAt: DateTime.utc(2026),
    );
