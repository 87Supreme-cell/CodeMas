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
}) async {
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(ThemeChoice.fallback),
    home: LessonScreen(
      viewModel: viewModel,
      initialSectionId: initialSectionId,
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
}
