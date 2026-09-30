import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/ui/progress/view_models/progress_viewmodel.dart';

import '../../testing/fakes.dart';
import '../../testing/project_fixture.dart';
import '../../testing/tour_fakes.dart';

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

  test('counts the projects whose tour was finished', () async {
    final viewModel = ProgressViewModel(
      lessonRepository: FakeLessonRepository(),
      progressRepository: FakeProgressRepository(),
      projectRepository: FakeProjectRepository(projects: [
        sampleProject,
        sampleProjectVariant(id: 'other-project'),
      ]),
      tourProgressRepository: FakeTourProgressRepository(records: {
        'sample-project':
            const TourRecord(projectId: 'sample-project').finished(5),
        'other-project': const TourRecord(
          projectId: 'other-project',
          attempt: TourAttempt(),
        ),
      }),
      language: CodeLanguage.dart,
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.projectCount, 2);
    expect(viewModel.projectsToured, 1);
  });

  test('without the project repositories there are no projects', () async {
    final viewModel = await _loaded();
    expect(viewModel.projectCount, 0);
  });

  test('hides projects toured when the projects fail to load', () async {
    final viewModel = ProgressViewModel(
      lessonRepository: FakeLessonRepository(),
      progressRepository: FakeProgressRepository(),
      projectRepository: FakeProjectRepository()..failProjects = true,
      tourProgressRepository: FakeTourProgressRepository(records: {
        'sample-project':
            const TourRecord(projectId: 'sample-project').finished(5),
      }),
      language: CodeLanguage.dart,
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.projectCount, 0);
    expect(viewModel.report.rows, isNotEmpty);
  });

  test('hides projects toured when the finished ids fail to load', () async {
    final viewModel = ProgressViewModel(
      lessonRepository: FakeLessonRepository(),
      progressRepository: FakeProgressRepository(),
      projectRepository: FakeProjectRepository(projects: [sampleProject]),
      tourProgressRepository: FakeTourProgressRepository()..failFinished = true,
      language: CodeLanguage.dart,
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.projectCount, 0);
    expect(viewModel.report.rows, isNotEmpty);
  });

  test('counts the finished tutor sessions across every language', () async {
    final viewModel = ProgressViewModel(
      lessonRepository: FakeLessonRepository(),
      progressRepository: FakeProgressRepository(),
      teacherRepository: FakeTeacherRepository(),
      tutorSessionRepository:
          FakeTutorSessionRepository(finished: {'sample', 'gone-lesson'}),
      language: CodeLanguage.rust,
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.tutorSessionCount, 1);
    expect(viewModel.tutorSessionsFinished, 1);
  });

  test('lessons without teacher notes have no session to count', () async {
    final viewModel = ProgressViewModel(
      lessonRepository: FakeLessonRepository(),
      progressRepository: FakeProgressRepository(),
      teacherRepository: FakeTeacherRepository(notes: const {}),
      tutorSessionRepository: FakeTutorSessionRepository(finished: {'sample'}),
      language: CodeLanguage.dart,
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.tutorSessionCount, 0);
    expect(viewModel.tutorSessionsFinished, 0);
  });

  test('without the tutor session repositories there are no sessions',
      () async {
    final viewModel = await _loaded();

    expect(viewModel.tutorSessionCount, 0);
  });

  test('hides tutor sessions when the finished ones fail to load', () async {
    final viewModel = ProgressViewModel(
      lessonRepository: FakeLessonRepository(),
      progressRepository: FakeProgressRepository(),
      teacherRepository: FakeTeacherRepository(),
      tutorSessionRepository: FakeTutorSessionRepository(finished: {'sample'})
        ..failReads = true,
      language: CodeLanguage.dart,
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.load.completed, isTrue);
    expect(viewModel.tutorSessionCount, 0);
    expect(viewModel.report.rows, isNotEmpty);
  });
}
