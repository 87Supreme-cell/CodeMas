import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/ui/teacher/view_models/tutor_session_viewmodel.dart';

import '../../testing/fakes.dart';

Future<TutorSessionViewModel> _loaded({
  CodeLanguage? focus = CodeLanguage.dart,
  FakeTeacherRepository? teacher,
  FakeTutorSessionRepository? tutorSessions,
}) async {
  final viewModel = TutorSessionViewModel(
    lessonId: 'sample',
    lessonRepository: FakeLessonRepository(),
    teacherRepository: teacher ?? FakeTeacherRepository(),
    tutorSessionRepository: tutorSessions ?? FakeTutorSessionRepository(),
    focus: focus,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

TutorChoice _choice(TutorSessionViewModel viewModel, String text) =>
    (viewModel.currentStep! as AskStep)
        .choices
        .firstWhere((c) => c.text == text);

List<String> _teacherSteps(TutorSessionViewModel viewModel) => [
      for (final entry in viewModel.transcript)
        if (entry is TeacherLine) entry.step.id,
    ];

/// Answers every question correctly until the end step.
void _walkMainPath(TutorSessionViewModel viewModel) {
  while (viewModel.currentStep is! EndStep) {
    switch (viewModel.currentStep!) {
      case SayStep():
        viewModel.continueOn();
      case AskStep(:final correctChoice):
        viewModel.choose(correctChoice);
      case EndStep():
        return;
    }
  }
}

SayStep _say(String id) => sampleTeacherNotes.session.stepById(id)! as SayStep;

void main() {
  test('opens on the first step alone', () async {
    final viewModel = await _loaded();

    expect(viewModel.load.completed, isTrue);
    expect(viewModel.lesson!.id, 'sample');
    expect(_teacherSteps(viewModel), ['hello']);
    expect(viewModel.transcript, hasLength(1));
  });

  test('Continue moves a say step on to the next step', () async {
    final viewModel = await _loaded();

    viewModel.continueOn();

    expect(_teacherSteps(viewModel), ['hello', 'look-code']);
    expect(viewModel.currentStep!.id, 'look-code');
  });

  test(
      'a wrong answer shows the answer and the reaction, takes the remedial '
      'branch, then rejoins the main path', () async {
    final viewModel = await _loaded();
    viewModel
      ..continueOn()
      ..continueOn();

    viewModel.choose(_choice(viewModel, 'It prints main'));

    final [..., learner, reaction, remedial] = viewModel.transcript;
    expect((learner as LearnerLine).text, 'It prints main');
    expect((reaction as ReactionLine).wasCorrect, isFalse);
    expect(reaction.text, 'Not quite: main is the name of the function.');
    expect((remedial as TeacherLine).step.id, 'predict-help');

    viewModel.continueOn();

    expect(viewModel.currentStep!.id, 'output');
  });

  test('Continue does nothing on a question, nor a choice on a say step',
      () async {
    final viewModel = await _loaded();
    final wrongStepChoice =
        (sampleTeacherNotes.session.stepById('predict')! as AskStep)
            .choices
            .first;

    viewModel.choose(wrongStepChoice);
    expect(viewModel.currentStep!.id, 'hello');

    viewModel
      ..continueOn()
      ..continueOn()
      ..continueOn();
    expect(viewModel.currentStep!.id, 'predict');
  });

  test('the end offers the good version in the learner language', () async {
    final viewModel = await _loaded();

    _walkMainPath(viewModel);

    expect(viewModel.currentStep!.id, 'done');
    expect(viewModel.offersFocusedGood, isTrue);
    expect(viewModel.focusedGoodSection!.id, 'sample.code');
  });

  test('no language offer when the lesson has no good version in it', () async {
    final viewModel = await _loaded(focus: CodeLanguage.rust);

    _walkMainPath(viewModel);

    expect(viewModel.focusedGoodSection, isNull);
    expect(viewModel.offersFocusedGood, isFalse);
  });

  test('shows the lines a step points at, and a section\'s verified output',
      () async {
    final viewModel = await _loaded();

    final excerpt = viewModel.codeFor(_say('look-code'))!;
    expect(excerpt.lines, ["void main() => print('hi');"]);
    expect(excerpt.firstLine, 1);
    expect(viewModel.codeFor(_say('python'))!.lines, ["print('hi')"]);
    expect(viewModel.codeFor(_say('hello')), isNull);
    expect(viewModel.outputFor(_say('output')), 'hi');
    expect(viewModel.outputFor(_say('hello')), isNull);
  });

  test('start over goes back to the first step', () async {
    final viewModel = await _loaded();
    _walkMainPath(viewModel);

    viewModel.startOver();

    expect(_teacherSteps(viewModel), ['hello']);
    expect(viewModel.currentStep!.id, 'hello');
  });

  test('fails to load when the lesson has no teacher notes', () async {
    final viewModel =
        await _loaded(teacher: FakeTeacherRepository(notes: const {}));

    expect(viewModel.load.error, isTrue);
    expect(viewModel.transcript, isEmpty);
  });

  test('hasNoSession is true only when the notes are missing', () async {
    final withoutNotes =
        await _loaded(teacher: FakeTeacherRepository(notes: const {}));
    expect(withoutNotes.hasNoSession, isTrue);

    final withNotes = await _loaded();
    expect(withNotes.hasNoSession, isFalse);
  });

  test('hasNoSession is false when the lesson itself failed to load', () async {
    final viewModel = TutorSessionViewModel(
      lessonId: 'sample',
      lessonRepository: FakeLessonRepository(fail: true),
      teacherRepository: FakeTeacherRepository(),
      tutorSessionRepository: FakeTutorSessionRepository(),
      focus: CodeLanguage.dart,
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.load.error, isTrue);
    expect(viewModel.hasNoSession, isFalse);
  });

  test('reaching the end marks the lesson finished, once', () async {
    final tutorSessions = FakeTutorSessionRepository();
    final viewModel = await _loaded(tutorSessions: tutorSessions);

    viewModel.continueOn();
    expect(tutorSessions.marks, 0);

    _walkMainPath(viewModel);
    await Future<void>.delayed(Duration.zero);

    expect(tutorSessions.finished, {'sample'});
    expect(tutorSessions.marks, 1);
  });

  test('starting over and finishing again still counts one session', () async {
    final tutorSessions = FakeTutorSessionRepository();
    final viewModel = await _loaded(tutorSessions: tutorSessions);
    _walkMainPath(viewModel);

    viewModel.startOver();
    _walkMainPath(viewModel);
    await Future<void>.delayed(Duration.zero);

    expect(tutorSessions.finished, {'sample'});
    expect(tutorSessions.marks, 1);
  });

  test('leaving midway saves nothing', () async {
    final tutorSessions = FakeTutorSessionRepository();
    final viewModel = await _loaded(tutorSessions: tutorSessions);

    viewModel
      ..continueOn()
      ..continueOn()
      ..dispose();
    await Future<void>.delayed(Duration.zero);

    expect(tutorSessions.finished, isEmpty);
    expect(tutorSessions.marks, 0);
  });

  test('a failed save does not disturb the session', () async {
    final tutorSessions = FakeTutorSessionRepository()..failSaves = true;
    final viewModel = await _loaded(tutorSessions: tutorSessions);

    _walkMainPath(viewModel);
    await Future<void>.delayed(Duration.zero);

    expect(tutorSessions.marks, 1);
    expect(viewModel.currentStep!.id, 'done');
    expect(viewModel.offersFocusedGood, isTrue);

    viewModel.startOver();
    expect(viewModel.currentStep!.id, 'hello');
  });
}
