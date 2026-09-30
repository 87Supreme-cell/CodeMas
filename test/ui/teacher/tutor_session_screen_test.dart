import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/teacher/view_models/tutor_session_viewmodel.dart';
import 'package:reading_good_code/ui/teacher/widgets/tutor_session_screen.dart';

import '../../testing/app.dart';
import '../../testing/fakes.dart';

Future<TutorSessionViewModel> _pumpSession(
  WidgetTester tester, {
  FakeLessonRepository? lessons,
  FakeTeacherRepository? teacher,
}) async {
  setScreenSize(tester, const Size(800, 1400));
  final viewModel = TutorSessionViewModel(
    lessonId: 'sample',
    lessonRepository: lessons ?? FakeLessonRepository(),
    teacherRepository: teacher ?? FakeTeacherRepository(),
    tutorSessionRepository: FakeTutorSessionRepository(),
    focus: CodeLanguage.dart,
  );
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(ThemeChoice.fallback),
    home: TutorSessionScreen(viewModel: viewModel),
  ));
  await tester.pumpAndSettle();
  return viewModel;
}

/// Whether [finder]'s semantics node, or one it sits inside, is a live
/// region: the part a screen reader announces when it changes.
bool _isInLiveRegion(WidgetTester tester, Finder finder) {
  SemanticsNode? node = tester.getSemantics(finder);
  while (node != null) {
    if (node.getSemanticsData().flagsCollection.isLiveRegion) return true;
    node = node.parent;
  }
  return false;
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('teacher messages appear one at a time', (tester) async {
    await _pumpSession(tester);

    expect(find.text('Sample lesson'), findsOneWidget);
    expect(find.text('Hi! Let us read this lesson together.'), findsOneWidget);
    expect(find.text('Here is the Dart version. Read the line below.'),
        findsNothing);

    await _tap(tester, 'session-continue');

    expect(find.text('Here is the Dart version. Read the line below.'),
        findsOneWidget);
    expect(find.textContaining("print('hi')"), findsOneWidget);
    expect(
        find.byKey(const ValueKey('open-in-lesson-look-code')), findsOneWidget);
  });

  testWidgets('a choice shows as the learner answer, then the reaction',
      (tester) async {
    await _pumpSession(tester);
    await _tap(tester, 'session-continue');
    await _tap(tester, 'session-continue');

    expect(find.text('It prints main'), findsOneWidget); // the button
    await _tap(tester, 'session-choice-1');

    expect(find.text('It prints main'), findsOneWidget); // now the answer
    expect(find.byKey(const ValueKey('session-choice-1')), findsNothing);
    expect(find.text('Not quite: main is the name of the function.'),
        findsOneWidget);
    expect(
      find.text('main is where the program starts. '
          'The text inside print is what shows up.'),
      findsOneWidget,
    );
  });

  testWidgets('a step with verified output shows it', (tester) async {
    final viewModel = await _pumpSession(tester);
    viewModel
      ..continueOn()
      ..continueOn()
      ..choose((viewModel.currentStep! as AskStep).correctChoice);
    await tester.pumpAndSettle();

    expect(find.text('Here is what it really prints.'), findsOneWidget);
    expect(find.text('hi'), findsOneWidget);
  });

  testWidgets('the end offers the quiz and the good version in your language',
      (tester) async {
    final viewModel = await _pumpSession(tester);
    while (viewModel.currentStep is! EndStep) {
      final step = viewModel.currentStep!;
      if (step is AskStep) {
        viewModel.choose(step.correctChoice);
      } else {
        viewModel.continueOn();
      }
    }
    await tester.pumpAndSettle();

    expect(find.text('That is the lesson. Try the quiz next.'), findsOneWidget);
    expect(find.byKey(const ValueKey('session-take-quiz')), findsOneWidget);
    expect(find.text('See it in Dart'), findsOneWidget);
  });

  testWidgets(
      'Start over asks first, and leaves the transcript alone until '
      'confirmed', (tester) async {
    await _pumpSession(tester);
    await _tap(tester, 'session-continue');

    await tester.tap(find.byKey(const ValueKey('session-start-over')));
    await tester.pump(); // shows the toast without waiting for it to settle
    await tester.pump(const Duration(milliseconds: 300)); // its entrance

    expect(find.byKey(const ValueKey('start-over-confirm')), findsOneWidget);
    expect(
      find.text('Start this session over? Your answers so far will be '
          'cleared.'),
      findsOneWidget,
    );
    // The transcript is exactly as it was before the tap.
    expect(find.text('Here is the Dart version. Read the line below.'),
        findsOneWidget);
  });

  testWidgets('confirming the Start over toast resets to the first step',
      (tester) async {
    await _pumpSession(tester);
    await _tap(tester, 'session-continue');

    await tester.tap(find.byKey(const ValueKey('session-start-over')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300)); // its entrance
    await tester.tap(find.text('Start over')); // the SnackBarAction
    await tester.pumpAndSettle();

    expect(find.text('Hi! Let us read this lesson together.'), findsOneWidget);
    expect(find.text('Here is the Dart version. Read the line below.'),
        findsNothing);
  });

  testWidgets('says so when the lesson has no tutor session, with no Retry',
      (tester) async {
    await _pumpSession(tester, teacher: FakeTeacherRepository(notes: const {}));

    expect(find.text("This lesson doesn't have a tutor session yet."),
        findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('a lesson-load failure still shows Retry', (tester) async {
    await _pumpSession(tester, lessons: FakeLessonRepository(fail: true));

    expect(find.text("This lesson doesn't have a tutor session yet."),
        findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets(
      'the newest teacher message, with the reaction before it, is announced '
      'to screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpSession(tester);
    await _tap(tester, 'session-continue');

    const older = 'Hi! Let us read this lesson together.';
    const newest = 'Here is the Dart version. Read the line below.';
    expect(_isInLiveRegion(tester, find.text(newest)), isTrue);
    expect(_isInLiveRegion(tester, find.text(older)), isFalse);

    await _tap(tester, 'session-continue');
    await _tap(tester, 'session-choice-1');

    expect(
      _isInLiveRegion(
          tester, find.text('Not quite: main is the name of the function.')),
      isTrue,
    );
    expect(_isInLiveRegion(tester, find.text(newest)), isFalse);
    semantics.dispose();
  });
}
