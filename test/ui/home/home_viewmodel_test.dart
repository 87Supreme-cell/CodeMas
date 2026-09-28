import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/resume_point.dart';
import 'package:reading_good_code/ui/home/view_models/home_viewmodel.dart';

import '../../testing/fakes.dart';

Future<HomeViewModel> _loaded(FakeSessionRepository session,
    {CodeLanguage? focus = CodeLanguage.dart, Lesson? lesson}) async {
  final viewModel = HomeViewModel(
    languageRepository: FakeLanguageRepository(),
    lessonRepository: FakeLessonRepository(lesson: lesson),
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

  test('resumes a folded section at the nearest focused one before it',
      () async {
    final session = FakeSessionRepository(resume: _pointAt('sample.python'));

    final viewModel = await _loaded(session);

    final resume = viewModel.resume!;
    expect(resume.sectionId, 'sample.code');
    expect(resume.sectionNumber, 2);
    expect(resume.sectionCount, 2);
    expect(session.resume?.sectionId, 'sample.python');
  });

  test('resumes a folded first section at the first focused one', () async {
    final lesson = Lesson(
      id: 'sample',
      order: 1,
      title: 'Sample lesson',
      summary: 'Python first.',
      quizId: 'sample',
      sections: [sampleLesson.sections[2], ...sampleLesson.sections.take(2)],
    );
    final session = FakeSessionRepository(resume: _pointAt('sample.python'));

    final viewModel = await _loaded(session, lesson: lesson);

    expect(viewModel.resume?.sectionId, 'sample.intro');
    expect(viewModel.resume?.sectionNumber, 1);
    expect(session.resume, isNotNull);
  });

  test('drops a resume point whose section no longer exists', () async {
    final session = FakeSessionRepository(resume: _pointAt('sample.gone'));

    final viewModel = await _loaded(session);

    expect(viewModel.resume, isNull);
    expect(session.resume, isNull);
  });

  test('drops an unreadable resume point', () async {
    final session = FakeSessionRepository(resume: _pointAt('sample.intro'))
      ..failResumeRead = true;

    final viewModel = await _loaded(session);

    expect(viewModel.resume, isNull);
    expect(session.resume, isNull);
  });

  test('reports an error when lessons fail to load', () async {
    final viewModel = HomeViewModel(
      languageRepository: FakeLanguageRepository(),
      lessonRepository: FakeLessonRepository(fail: true),
      sessionRepository: FakeSessionRepository(),
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.load.error, isTrue);
  });

  test('reports an error when languages fail to load', () async {
    final viewModel = HomeViewModel(
      languageRepository: FakeLanguageRepository(fail: true),
      lessonRepository: FakeLessonRepository(),
      sessionRepository: FakeSessionRepository(),
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.load.error, isTrue);
  });
}

ResumePoint _pointAt(String sectionId) => ResumePoint(
      lessonId: 'sample',
      sectionId: sectionId,
      updatedAt: DateTime.utc(2026),
    );
