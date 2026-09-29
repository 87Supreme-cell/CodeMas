import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

import '../../testing/app.dart';

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openQuiz(WidgetTester tester) async {
  await tester.pumpWidget(testApp());
  await tester.pumpAndSettle();
  await startLearning(tester, CodeLanguage.dart);
  await tester.tap(find.byKey(const ValueKey('lesson-card-sample')));
  await tester.pumpAndSettle();
  final start = find.byKey(const ValueKey('start-quiz'));
  await tester.scrollUntilVisible(start, 100,
      scrollable: find.byType(Scrollable).first);
  await _tapVisible(tester, start);
}

void main() {
  testWidgets(
      'a wrong answer says why it was tempting, and Reread opens that part '
      'of the lesson over the quiz', (tester) async {
    await _openQuiz(tester);

    await tester.tap(find.byKey(const ValueKey('choice-b')));
    await tester.pumpAndSettle();

    expect(find.text('Why that was tempting'), findsOneWidget);
    expect(find.text('Wrong sounds like it could be a trick.'), findsOneWidget);

    await _tapVisible(tester, find.byKey(const ValueKey('reread-b')));

    expect(find.text('Some code'), findsOneWidget);
    expect(find.byKey(const ValueKey('reveal-sample.code')), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    // Back on the quiz, with the answer kept.
    expect(find.text('Not quite'), findsOneWidget);
  });

  testWidgets(
      'Ask the teacher in the quiz waits for an answer, then coaches the '
      'wrong choices', (tester) async {
    await _openQuiz(tester);
    final ask = find.byKey(const ValueKey('ask-teacher-quiz'));
    expect(tester.widget<IconButton>(ask).onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('choice-a')));
    await tester.pumpAndSettle();
    expect(find.text('Why that was tempting'), findsNothing);

    await tester.tap(ask);
    await tester.pumpAndSettle();

    final sheet = find.byKey(const ValueKey('quiz-coaching-sheet'));
    expect(find.descendant(of: sheet, matching: find.text('Wrong')),
        findsOneWidget);
    expect(
      find.descendant(
        of: sheet,
        matching: find.text('Wrong sounds like it could be a trick.'),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
      'Reread on a section folded under another language opens the fold and '
      'shows that section', (tester) async {
    await _openQuiz(tester);
    await tester.tap(find.byKey(const ValueKey('choice-a')));
    await tester.pumpAndSettle();
    final next = find.byKey(const ValueKey('next-question'));
    await tester.scrollUntilVisible(next, 100,
        scrollable: find.byType(Scrollable).first);
    await _tapVisible(tester, next);

    await tester.tap(find.byKey(const ValueKey('choice-a')));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.byKey(const ValueKey('reread-a')));

    final python = find.byKey(const ValueKey('reveal-sample.python'));
    expect(python, findsOneWidget);
    expect(find.text('The same in Python.'), findsOneWidget);
    final screen = tester.getRect(find.byType(Scaffold).last);
    expect(screen.overlaps(tester.getRect(python)), isTrue);
  });
}
