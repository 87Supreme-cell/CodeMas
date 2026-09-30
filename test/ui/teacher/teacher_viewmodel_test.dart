import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/ui/teacher/view_models/teacher_viewmodel.dart';

import '../../testing/fakes.dart';

Future<TeacherViewModel> _loaded({
  CodeLanguage? focus = CodeLanguage.dart,
  FakeLessonRepository? lessons,
  FakeTeacherRepository? teacher,
  FakeTutorSessionRepository? tutorSessions,
}) async {
  final viewModel = TeacherViewModel(
    lessonRepository: lessons ?? FakeLessonRepository(),
    teacherRepository: teacher ?? FakeTeacherRepository(),
    tutorSessionRepository: tutorSessions ?? FakeTutorSessionRepository(),
    focus: focus,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  test('lists the lessons in the learner language, with their notes', () async {
    final viewModel = await _loaded();

    final item = viewModel.lessons.single;
    expect(item.lesson.id, 'sample');
    expect(item.notes, isNotNull);
    // The good version in another language (sample.python) is folded away
    // for a Dart learner, so it isn't listed under Browse help either.
    expect(viewModel.helpSections(item).map((s) => s.section.id),
        ['sample.intro', 'sample.code']);
  });

  test('leaves out lessons without the learner language', () async {
    final viewModel = await _loaded(focus: CodeLanguage.rust);

    expect(viewModel.lessons, isEmpty);
  });

  test('a lesson without notes is listed, with none', () async {
    final viewModel =
        await _loaded(teacher: FakeTeacherRepository(notes: const {}));

    final item = viewModel.lessons.single;
    expect(item.notes, isNull);
    expect(viewModel.helpSections(item), isEmpty);
  });

  test('reports a failure to load the lessons', () async {
    final viewModel = await _loaded(lessons: FakeLessonRepository(fail: true));

    expect(viewModel.load.error, isTrue);
  });

  test('knows which lessons have a finished tutor session', () async {
    final viewModel = await _loaded(
      tutorSessions: FakeTutorSessionRepository(finished: {'sample'}),
    );

    expect(viewModel.isFinished('sample'), isTrue);
    expect(viewModel.isFinished('other'), isFalse);
  });

  test('loading again picks up a session finished since', () async {
    final tutorSessions = FakeTutorSessionRepository();
    final viewModel = await _loaded(tutorSessions: tutorSessions);
    expect(viewModel.isFinished('sample'), isFalse);

    tutorSessions.finished.add('sample');
    await viewModel.load.execute();

    expect(viewModel.isFinished('sample'), isTrue);
  });

  test('unreadable finished sessions show none, and the lessons still load',
      () async {
    final viewModel = await _loaded(
      tutorSessions: FakeTutorSessionRepository(finished: {'sample'})
        ..failReads = true,
    );

    expect(viewModel.load.completed, isTrue);
    expect(viewModel.lessons, hasLength(1));
    expect(viewModel.isFinished('sample'), isFalse);
  });
}
