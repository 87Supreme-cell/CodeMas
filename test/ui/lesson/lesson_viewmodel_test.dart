import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/ui/lesson/view_models/lesson_viewmodel.dart';

import '../../testing/fakes.dart';

final _now = DateTime.utc(2026, 9, 27);

Future<LessonViewModel> _loaded(
  FakeProgressRepository progress, {
  FakeSessionRepository? session,
  FakeTeacherRepository? teacher,
  CodeLanguage? focus = CodeLanguage.dart,
}) async {
  final viewModel = LessonViewModel(
    lessonId: 'sample',
    lessonRepository: FakeLessonRepository(),
    progressRepository: progress,
    sessionRepository: session ?? FakeSessionRepository(),
    teacherRepository: teacher ?? FakeTeacherRepository(),
    focus: focus,
    clock: () => _now,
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

  test('folds good versions in other languages', () async {
    final viewModel = await _loaded(FakeProgressRepository());

    expect(viewModel.leadingSections.map((s) => s.id),
        ['sample.intro', 'sample.code']);
    expect(viewModel.otherLanguageSections.map((s) => s.id), ['sample.python']);
    expect(viewModel.trailingSections, isEmpty);
  });

  test('folds nothing without a chosen language', () async {
    final viewModel = await _loaded(FakeProgressRepository(), focus: null);

    expect(viewModel.otherLanguageSections, isEmpty);
    expect(viewModel.leadingSections, hasLength(3));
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

    await viewModel.markSectionViewed('sample.intro');
    await viewModel.markSectionViewed('sample.intro');

    expect(progress.saveCalls, 1);
  });

  test('records sections built in the same frame instead of dropping them',
      () async {
    final progress = FakeProgressRepository();
    final viewModel = await _loaded(progress);

    await Future.wait([
      viewModel.markSectionViewed('sample.intro'),
      viewModel.markSectionViewed('sample.code'),
    ]);

    expect(progress.saved['sample']!.sectionsViewed,
        {'sample.intro', 'sample.code'});
  });

  test('markSectionViewed alone does not touch the resume point', () async {
    final session = FakeSessionRepository();
    final viewModel = await _loaded(FakeProgressRepository(), session: session);

    await viewModel.markSectionViewed('sample.intro');

    expect(session.resume, isNull);
  });

  test('recordPosition saves a focused section as the resume point', () async {
    final session = FakeSessionRepository();
    final viewModel = await _loaded(FakeProgressRepository(), session: session);

    await viewModel.recordPosition('sample.intro');

    expect(session.resume?.lessonId, 'sample');
    expect(session.resume?.sectionId, 'sample.intro');
    expect(session.resume?.updatedAt, _now);
  });

  test('recordPosition never resumes to a folded section', () async {
    final session = FakeSessionRepository();
    final viewModel = await _loaded(FakeProgressRepository(), session: session);

    await viewModel.recordPosition('sample.python');

    expect(session.resume, isNull);
  });

  test(
      'recovers from a progress save that throws, so a later section still '
      'records', () async {
    final progress = FakeProgressRepository()..throwOnSave = true;
    final viewModel = await _loaded(progress);

    await expectLater(
      viewModel.markSectionViewed('sample.intro'),
      throwsA(isA<Exception>()),
    );
    progress.throwOnSave = false;
    await viewModel.markSectionViewed('sample.code');

    expect(progress.saved['sample']!.sectionsViewed, {'sample.code'});
  });

  test('load reports an error for an unknown lesson', () async {
    final viewModel = LessonViewModel(
      lessonId: 'nope',
      lessonRepository: FakeLessonRepository(),
      progressRepository: FakeProgressRepository(),
      sessionRepository: FakeSessionRepository(),
      teacherRepository: FakeTeacherRepository(),
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.load.error, isTrue);
  });

  test('offers the teacher help for each section', () async {
    final viewModel = await _loaded(FakeProgressRepository());

    expect(viewModel.helpFor('sample.code')!.hints.first,
        'Look at what print is given.');
    expect(viewModel.helpFor('sample.python'), isNotNull);
  });

  test('still loads, without help, when the lesson has no teacher notes',
      () async {
    final viewModel = await _loaded(
      FakeProgressRepository(),
      teacher: FakeTeacherRepository(notes: const {}),
    );

    expect(viewModel.load.completed, isTrue);
    expect(viewModel.helpFor('sample.code'), isNull);
  });

  test('the round stays hidden from the AI teacher until it is answered',
      () async {
    final notes = TeacherNotes(
      lessonId: 'spot',
      sections: const [
        SectionHelp(
          sectionId: 'spot.quotes',
          hints: [],
          walkthrough: [],
          mistakes: [],
          questions: [],
        ),
      ],
      quiz: const [],
      session: sampleTeacherNotes.session,
    );
    final ai = FakeAiTeacherRepository();
    final viewModel = LessonViewModel(
      lessonId: 'spot',
      lessonRepository: FakeLessonRepository(lesson: sampleRoundLesson),
      progressRepository: FakeProgressRepository(),
      sessionRepository: FakeSessionRepository(),
      teacherRepository: FakeTeacherRepository(notes: {'spot': notes}),
      aiTeacherRepository: ai,
      clock: () => _now,
    );
    addTearDown(viewModel.dispose);
    await Future<void>.delayed(Duration.zero);
    final round = sampleRoundLesson.sections[1];

    Future<void> askOnce() async {
      final ask = viewModel.askFor(round)!();
      addTearDown(ask.dispose);
      await ask.ask('Where is it?');
      await pumpEventQueue();
    }

    await askOnce();
    expect(ai.grounded.last.roundAnswered, isFalse);

    viewModel.tapLine(round, 2);
    await askOnce();
    expect(ai.grounded.last.roundAnswered, isTrue);
    expect(ai.grounded.last.section.id, 'spot.quotes');
  });
}
