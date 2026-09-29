import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/lesson/view_models/lesson_viewmodel.dart';
import 'package:reading_good_code/ui/lesson/widgets/lesson_screen.dart';

import '../../testing/fakes.dart';

// Each section is many paragraphs, so on any test viewport at least one
// section starts below the fold: exactly what these tests need to exercise
// viewport-based resume-point tracking rather than build-time recording.
String _longBody(String label) => List.generate(
      8,
      (i) => '$label paragraph $i: enough filler text that each section is '
          'tall on its own, so later sections start below the fold.',
    ).join('\n\n');

final _tallLesson = Lesson(
  id: 'tall',
  order: 1,
  title: 'Tall lesson',
  summary: 'A lesson with several long sections, for scroll tests.',
  quizId: 'tall',
  sections: [
    Section(
      id: 'tall.s1',
      kind: SectionKind.text,
      title: 'Section one',
      body: _longBody('One'),
    ),
    Section(
      id: 'tall.s2',
      kind: SectionKind.text,
      title: 'Section two',
      body: _longBody('Two'),
    ),
    Section(
      id: 'tall.s3',
      kind: SectionKind.text,
      title: 'Section three',
      body: _longBody('Three'),
    ),
    Section(
      id: 'tall.s4',
      kind: SectionKind.text,
      title: 'Section four',
      body: _longBody('Four'),
    ),
  ],
);

SectionHelp _textHelp(String sectionId, String label) => SectionHelp(
      sectionId: sectionId,
      hints: const [],
      walkthrough: const [],
      mistakes: const [],
      questions: [
        LearnerQuestion(
          question: 'What is section $label about?',
          answer: 'Filler text.',
        ),
        LearnerQuestion(
          question: 'Why is section $label so long?',
          answer: 'So the lesson scrolls.',
        ),
      ],
    );

final _tallNotes = TeacherNotes(
  lessonId: 'tall',
  sections: [
    _textHelp('tall.s1', 'one'),
    _textHelp('tall.s2', 'two'),
    _textHelp('tall.s3', 'three'),
    _textHelp('tall.s4', 'four'),
  ],
  quiz: const [],
  session: const TutorSession(
    start: 'end',
    steps: [EndStep(id: 'end', text: 'Done.')],
  ),
);

// Long sections, then a Dart example with its Python version folded under
// it (for a Dart learner), then a reading key after the fold.
final _foldedLesson = Lesson(
  id: 'folded',
  order: 1,
  title: 'Folded lesson',
  summary: 'A tall lesson with a good version in another language.',
  quizId: 'folded',
  sections: [
    Section(
      id: 'folded.s1',
      kind: SectionKind.text,
      title: 'Section one',
      body: _longBody('One'),
    ),
    Section(
      id: 'folded.s2',
      kind: SectionKind.text,
      title: 'Section two',
      body: _longBody('Two'),
    ),
    const Section(
      id: 'folded.dart',
      kind: SectionKind.code,
      title: 'Dart version',
      body: 'Predict the output.',
      code: CodeExample(
        language: CodeLanguage.dart,
        variant: CodeVariant.good,
        source: "void main() => print('hi');",
        expectedOutput: 'hi\n',
        explanation: 'It prints hi.',
      ),
    ),
    const Section(
      id: 'folded.python',
      kind: SectionKind.code,
      title: 'Python version',
      body: 'The same in Python.',
      code: CodeExample(
        language: CodeLanguage.python,
        variant: CodeVariant.good,
        source: "print('hi')",
        expectedOutput: 'hi\n',
        explanation: 'It prints hi too.',
      ),
    ),
    const Section(
      id: 'folded.key',
      kind: SectionKind.text,
      title: 'Reading key',
      body: 'Read the call, then the argument.',
    ),
  ],
);

LessonViewModel _dartViewModel(
  Lesson lesson,
  FakeSessionRepository session,
) =>
    LessonViewModel(
      lessonId: lesson.id,
      lessonRepository: FakeLessonRepository(lesson: lesson),
      progressRepository: FakeProgressRepository(),
      sessionRepository: session,
      teacherRepository: FakeTeacherRepository(),
      focus: CodeLanguage.dart,
    );

void _expectOnScreen(WidgetTester tester, Finder finder) {
  final screenHeight =
      tester.view.physicalSize.height / tester.view.devicePixelRatio;
  final rect = tester.getRect(finder);
  expect(rect.bottom, greaterThan(0));
  expect(rect.top, lessThan(screenHeight));
}

LessonViewModel _viewModel(
  FakeSessionRepository session, {
  FakeTeacherRepository? teacher,
}) =>
    LessonViewModel(
      lessonId: 'tall',
      lessonRepository: FakeLessonRepository(lesson: _tallLesson),
      progressRepository: FakeProgressRepository(),
      sessionRepository: session,
      teacherRepository: teacher ?? FakeTeacherRepository(),
    );

Future<void> _pump(
  WidgetTester tester,
  LessonViewModel viewModel, {
  String? initialSectionId,
  String? initialJump,
}) async {
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(ThemeChoice.fallback),
    home: LessonScreen(
      viewModel: viewModel,
      initialSectionId: initialSectionId,
      initialJump: initialJump,
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'opening the lesson does not record a resume point below the fold',
      (tester) async {
    final session = FakeSessionRepository();
    await _pump(tester, _viewModel(session));

    // Nothing has been scrolled: only the top-most section counts, however
    // many sections the lazy list happened to build ahead of the fold.
    expect(session.resume?.sectionId, 'tall.s1');
  });

  testWidgets(
      'an initial section scrolls into view and becomes the resume point',
      (tester) async {
    final session = FakeSessionRepository();
    await _pump(tester, _viewModel(session), initialSectionId: 'tall.s3');

    final screenHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final rect = tester.getRect(find.text('Section three'));
    expect(rect.bottom, greaterThan(0));
    expect(rect.top, lessThan(screenHeight));

    expect(session.resume?.sectionId, 'tall.s3');
  });

  testWidgets(
      'Ask the teacher opens help for that section, and closing it keeps '
      'the scroll position', (tester) async {
    final viewModel = _viewModel(
      FakeSessionRepository(),
      teacher: FakeTeacherRepository(notes: {'tall': _tallNotes}),
    );
    await _pump(tester, viewModel);
    final lessonList = find.byType(Scrollable).first;
    final button = find.byKey(const ValueKey('ask-teacher-tall.s3'));
    await tester.scrollUntilVisible(button, 200, scrollable: lessonList);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    final position = tester.state<ScrollableState>(lessonList).position;
    final offset = position.pixels;

    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('help-sheet')), findsOneWidget);
    expect(find.text('What is section three about?'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('close-help')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('help-sheet')), findsNothing);
    expect(position.pixels, offset);
  });

  testWidgets('a lesson without teacher notes has no Ask the teacher button',
      (tester) async {
    await _pump(tester, _viewModel(FakeSessionRepository()));

    expect(find.byKey(const ValueKey('ask-teacher-tall.s1')), findsNothing);
    expect(find.text('Ask the teacher'), findsNothing);
  });

  testWidgets('a new section on a lesson that is already open scrolls to it',
      (tester) async {
    final session = FakeSessionRepository();
    final viewModel = _viewModel(session);
    await _pump(tester, viewModel);
    expect(session.resume?.sectionId, 'tall.s1');

    // Same view model and page, new ?section=: what "Open in the lesson"
    // does when the lesson is already open in the Learn tab.
    await _pump(tester, viewModel, initialSectionId: 'tall.s3');

    final screenHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final rect = tester.getRect(find.text('Section three'));
    expect(rect.bottom, greaterThan(0));
    expect(rect.top, lessThan(screenHeight));
    expect(session.resume?.sectionId, 'tall.s3');
  });
  testWidgets(
      'the same section with a new jump marker scrolls to it again, even '
      'after scrolling away', (tester) async {
    final session = FakeSessionRepository();
    final viewModel = _viewModel(session);
    await _pump(
      tester,
      viewModel,
      initialSectionId: 'tall.s3',
      initialJump: '1',
    );
    final screenHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(
        tester.getRect(find.text('Section three')).top, lessThan(screenHeight));

    // The learner scrolls away from the section.
    final listScrollable = find.byType(Scrollable).first;
    tester.state<ScrollableState>(listScrollable).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.text('Section three'), findsNothing);

    // Same section, same view model and page, but a new jump marker: scrolls
    // back to it, unlike an unchanged `?section=` on its own.
    await _pump(
      tester,
      viewModel,
      initialSectionId: 'tall.s3',
      initialJump: '2',
    );

    final rect = tester.getRect(find.text('Section three'));
    expect(rect.bottom, greaterThan(0));
    expect(rect.top, lessThan(screenHeight));
  });

  testWidgets(
      'an initial section folded under another language opens the fold and '
      'scrolls to it', (tester) async {
    final session = FakeSessionRepository();
    await _pump(
      tester,
      _dartViewModel(sampleLesson, session),
      initialSectionId: 'sample.python',
    );

    expect(find.byKey(const ValueKey('reveal-sample.python')), findsOneWidget);
    _expectOnScreen(tester, find.text('The same in Python.'));
  });

  testWidgets(
      'a folded initial section below the fold is brought into view, and the '
      'resume point is the example it is folded under', (tester) async {
    final session = FakeSessionRepository();
    await _pump(
      tester,
      _dartViewModel(_foldedLesson, session),
      initialSectionId: 'folded.python',
    );

    _expectOnScreen(tester, find.text('Python version'));
    expect(session.resume?.sectionId, 'folded.dart');
  });

  testWidgets(
      'a new folded section on a lesson that is already open opens the fold '
      'and scrolls to it', (tester) async {
    final session = FakeSessionRepository();
    final viewModel = _dartViewModel(_foldedLesson, session);
    await _pump(tester, viewModel);
    expect(session.resume?.sectionId, 'folded.s1');

    await _pump(tester, viewModel, initialSectionId: 'folded.python');

    _expectOnScreen(tester, find.text('Python version'));
    expect(session.resume?.sectionId, 'folded.dart');
  });
}
