// Re-tapping "Open in the lesson" for the same step, after the learner has
// scrolled away, should scroll back to that section rather than doing
// nothing (see docs in lesson_screen.dart's didUpdateWidget).
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';

import '../../testing/app.dart';
import '../../testing/fakes.dart';

// Tall enough that scrolling the target section into view, then back to the
// very top, moves its heading well outside the viewport rather than just
// trimming its edge.
String _longBody(String label) => List.generate(
      24,
      (i) => '$label paragraph $i: enough filler text that the section is '
          'tall on its own, so the next one starts below the fold.',
    ).join('\n\n');

final _lesson = Lesson(
  id: 'reopen',
  order: 1,
  title: 'Reopen lesson',
  summary: 'A lesson for the reopen-same-section flow test.',
  quizId: 'reopen',
  sections: [
    const Section(
      id: 'reopen.code',
      kind: SectionKind.code,
      title: 'Some code',
      body: 'Predict the output.',
      code: CodeExample(
        language: CodeLanguage.dart,
        variant: CodeVariant.good,
        source: "void main() => print('hi');",
        expectedOutput: 'hi\n',
        explanation: 'It prints hi.',
      ),
    ),
    Section(
      id: 'reopen.s2',
      kind: SectionKind.text,
      title: 'Section two',
      body: _longBody('Two'),
    ),
    Section(
      id: 'reopen.target',
      kind: SectionKind.text,
      title: 'Target section',
      body: _longBody('Target'),
    ),
  ],
);

const _notes = TeacherNotes(
  lessonId: 'reopen',
  sections: [],
  quiz: [],
  session: TutorSession(
    start: 'point',
    steps: [
      SayStep(
        id: 'point',
        text: 'Look at the target section.',
        sectionId: 'reopen.target',
        next: 'end',
      ),
      EndStep(id: 'end', text: 'Done.'),
    ],
  ),
);

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'tapping Open in the lesson again for the same step scrolls back to '
      'it after the learner scrolled away', (tester) async {
    setScreenSize(tester, const Size(800, 1400));
    await tester.pumpWidget(testApp(
      lessons: FakeLessonRepository(lesson: _lesson),
      teacher: FakeTeacherRepository(notes: const {'reopen': _notes}),
    ));
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    final screenHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    bool onScreen(String text) {
      final finder = find.text(text);
      if (finder.evaluate().isEmpty) return false; // scrolled out of the list
      final rect = tester.getRect(finder);
      return rect.bottom > 0 && rect.top < screenHeight;
    }

    await _tap(tester, 'tab-teacher');
    await _tap(tester, 'start-session-reopen');
    await _tap(tester, 'open-in-lesson-point');

    expect(onScreen('Target section'), isTrue);
    final listScrollable = find.byType(Scrollable).first;
    final scrolledPosition =
        tester.state<ScrollableState>(listScrollable).position.pixels;
    // A fixture sanity check: the scene only tests something if opening the
    // section actually required scrolling.
    expect(scrolledPosition, greaterThan(0));

    // The learner scrolls away from the target section, back to the top.
    tester.state<ScrollableState>(listScrollable).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(onScreen('Target section'), isFalse);

    // Back to the session, still on the same step, then the same link again.
    await _tap(tester, 'tab-teacher');
    expect(find.text('Look at the target section.'), findsOneWidget);
    await _tap(tester, 'open-in-lesson-point');

    expect(onScreen('Target section'), isTrue);
  });
}
