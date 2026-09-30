import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/core/ui/codey.dart';
import 'package:reading_good_code/ui/teacher/view_models/tutor_session_viewmodel.dart';
import 'package:reading_good_code/ui/teacher/widgets/tutor_session_screen.dart';

import '../../testing/app.dart';
import '../../testing/fakes.dart';

TutorSessionViewModel _viewModel() => TutorSessionViewModel(
      lessonId: 'sample',
      lessonRepository: FakeLessonRepository(),
      teacherRepository: FakeTeacherRepository(),
      tutorSessionRepository: FakeTutorSessionRepository(),
      focus: CodeLanguage.dart,
    );

/// From the start of the sample session to its first question.
void _toFirstQuestion(TutorSessionViewModel viewModel) {
  viewModel
    ..continueOn()
    ..continueOn();
}

CodeyMood _mood(WidgetTester tester) =>
    tester.widget<Codey>(find.byKey(const ValueKey('tutor-codey'))).mood;

Future<TutorSessionViewModel> _pumpAtFirstQuestion(WidgetTester tester) async {
  setScreenSize(tester, const Size(800, 1400));
  final viewModel = _viewModel();
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(ThemeChoice.fallback),
    home: TutorSessionScreen(viewModel: viewModel),
  ));
  await tester.pumpAndSettle();
  _toFirstQuestion(viewModel);
  await tester.pumpAndSettle();
  return viewModel;
}

void main() {
  test('counts the right answers so far; starting over counts none', () async {
    final viewModel = _viewModel();
    await Future<void>.delayed(Duration.zero);
    _toFirstQuestion(viewModel);
    expect(viewModel.correctAnswers, 0);

    viewModel.choose((viewModel.currentStep! as AskStep).correctChoice);
    expect(viewModel.correctAnswers, 1);

    viewModel.startOver();
    expect(viewModel.correctAnswers, 0);
  });

  test('a wrong answer does not count', () async {
    final viewModel = _viewModel();
    await Future<void>.delayed(Duration.zero);
    _toFirstQuestion(viewModel);

    final ask = viewModel.currentStep! as AskStep;
    viewModel.choose(ask.choices.firstWhere((c) => !c.correct));

    expect(viewModel.correctAnswers, 0);
  });

  testWidgets('CODEy is happy for 1.5 seconds after a right answer',
      (tester) async {
    await _pumpAtFirstQuestion(tester);
    expect(_mood(tester), CodeyMood.idle);

    // The sample session's first choice is the right one.
    await tester.tap(find.byKey(const ValueKey('session-choice-0')));
    await tester.pump();
    expect(_mood(tester), CodeyMood.happy);

    await tester.pump(const Duration(milliseconds: 1400));
    expect(_mood(tester), CodeyMood.happy);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_mood(tester), CodeyMood.idle);
  });

  testWidgets('a wrong answer keeps CODEy idle', (tester) async {
    await _pumpAtFirstQuestion(tester);

    await tester.tap(find.byKey(const ValueKey('session-choice-1')));
    await tester.pump();

    expect(_mood(tester), CodeyMood.idle);
  });
}
