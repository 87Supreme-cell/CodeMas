import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/planted_mistake.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/lesson/view_models/lesson_viewmodel.dart';
import 'package:reading_good_code/ui/lesson/widgets/find_mistake_card.dart';
import 'package:reading_good_code/ui/lesson/widgets/lesson_screen.dart';

import '../../testing/fakes.dart';

Finder _line(String sectionId, int line) =>
    find.byKey(ValueKey('round-$sectionId-line-$line'));

const _roundHelp = SectionHelp(
  sectionId: 'spot.quotes',
  hints: ['Look at the quotes.', 'Line 2 uses single quotes.'],
  walkthrough: [Walkthrough(lines: LineRange(1, 4), text: 'A small object.')],
  mistakes: [],
  questions: [
    LearnerQuestion(question: 'Why double?', answer: 'JSON says so.'),
    LearnerQuestion(question: 'Is YAML the same?', answer: 'No.'),
  ],
);

Future<void> _pump(
  WidgetTester tester, {
  FakeTeacherRepository? teacher,
}) async {
  final viewModel = LessonViewModel(
    lessonId: 'spot',
    lessonRepository: FakeLessonRepository(lesson: sampleRoundLesson),
    progressRepository: FakeProgressRepository(),
    sessionRepository: FakeSessionRepository(),
    teacherRepository: teacher ?? FakeTeacherRepository(),
    focus: CodeLanguage.html,
  );
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(ThemeChoice.fallback),
    home: LessonScreen(viewModel: viewModel),
  ));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    100,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  test('names who checked the mistake', () {
    expect(checkedByLabel(CodeLanguage.html, MistakeCheck.validator),
        'Checked by the HTML validator');
    expect(checkedByLabel(CodeLanguage.json, MistakeCheck.validator),
        'Checked by the JSON parser');
    expect(checkedByLabel(CodeLanguage.html, MistakeCheck.review),
        'Reviewed: a readability mistake');
  });

  testWidgets('each line is a button announced with its number',
      (tester) async {
    await _pump(tester);

    expect(
      tester.getSemantics(_line('spot.quotes', 2)),
      isSemantics(
        label: 'Line 2: \'name\': "Ada",',
        isButton: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
  });

  testWidgets('nothing is revealed before a line is tapped', (tester) async {
    await _pump(tester);

    expect(find.text('You found it.'), findsNothing);
    expect(find.byKey(const ValueKey('fixed-spot.quotes')), findsNothing);
    expect(find.byKey(const ValueKey('real-world-spot.quotes')), findsNothing);
  });

  testWidgets('the right line: "You found it.", the tag, the fix and more',
      (tester) async {
    await _pump(tester);

    await _tap(tester, _line('spot.quotes', 2));

    expect(find.text('You found it.'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsNWidgets(2));
    expect(
      tester.getSemantics(_line('spot.quotes', 2)),
      isSemantics(
        label: 'Line 2 (you found it): \'name\': "Ada",',
        isEnabled: false,
      ),
    );
    expect(find.text('Checked by the JSON parser'), findsOneWidget);
    expect(find.text('JSON only accepts double quotes around a name.'),
        findsOneWidget);
    expect(find.bySemanticsLabel('Line 2 (changed): "name": "Ada",'),
        findsOneWidget);
    expect(find.bySemanticsLabel('Line 1: {'), findsNWidgets(2));
    expect(
        find.byKey(const ValueKey('real-world-spot.quotes')), findsOneWidget);
  });

  testWidgets('a wrong line: your pick, the real line and where it was',
      (tester) async {
    await _pump(tester);

    await _tap(tester, _line('spot.quotes', 1));

    expect(find.text("Not quite: it's line 2."), findsOneWidget);
    expect(find.text('You found it.'), findsNothing);
    expect(tester.getSemantics(_line('spot.quotes', 1)),
        isSemantics(label: 'Line 1 (your pick): {'));
    expect(
      tester.getSemantics(_line('spot.quotes', 2)),
      isSemantics(label: 'Line 2 (the mistake): \'name\': "Ada",'),
    );
    expect(find.byIcon(Icons.touch_app_outlined), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward), findsWidgets);
  });

  testWidgets('the first tap locks the round', (tester) async {
    await _pump(tester);

    await _tap(tester, _line('spot.quotes', 1));
    await tester.tap(_line('spot.quotes', 2));
    await tester.pumpAndSettle();

    expect(find.text("Not quite: it's line 2."), findsOneWidget);
    expect(find.text('You found it.'), findsNothing);
  });

  testWidgets('a review round says it was reviewed', (tester) async {
    await _pump(tester);

    await _tap(tester, _line('spot.button', 2));

    expect(find.text('Reviewed: a readability mistake'), findsOneWidget);
    expect(find.byKey(const ValueKey('fixed-spot.button')), findsOneWidget);
  });

  testWidgets('a round with teacher notes offers Ask the teacher',
      (tester) async {
    await _pump(
      tester,
      teacher: FakeTeacherRepository(notes: {
        'spot': const TeacherNotes(
          lessonId: 'spot',
          sections: [_roundHelp],
          quiz: [],
          session: TutorSession(
            start: 'end',
            steps: [EndStep(id: 'end', text: 'Done.')],
          ),
        ),
      }),
    );

    expect(
        find.byKey(const ValueKey('ask-teacher-spot.quotes')), findsOneWidget);
    expect(find.byKey(const ValueKey('ask-teacher-spot.intro')), findsNothing);
  });
}
