// A learner reaches a tutor session from the Teacher tab, through the real
// router and screens, with fake repositories.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

import '../../testing/app.dart';
import '../../testing/fakes.dart';

Future<void> _openTeacherTab(
  WidgetTester tester, {
  FakeTutorSessionRepository? tutorSessions,
}) async {
  setScreenSize(tester, const Size(800, 1400));
  await tester.pumpWidget(testApp(tutorSessions: tutorSessions));
  await tester.pumpAndSettle();
  await startLearning(tester, CodeLanguage.dart);
  await tester.tap(find.byKey(const ValueKey('tab-teacher')));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'a learner walks through a session, takes one wrong turn, and ends '
      'at the quiz', (tester) async {
    await _openTeacherTab(tester);
    await _tap(tester, 'start-session-sample');
    expect(find.text('Hi! Let us read this lesson together.'), findsOneWidget);

    await _tap(tester, 'session-continue'); // look-code
    await _tap(tester, 'session-continue'); // predict
    expect(find.text('What do you think it prints?'), findsOneWidget);

    await _tap(tester, 'session-choice-1'); // wrong
    expect(find.text('Not quite: main is the name of the function.'),
        findsOneWidget);

    await _tap(tester, 'session-continue'); // back on the main path
    expect(find.text('Here is what it really prints.'), findsOneWidget);

    await _tap(tester, 'session-continue'); // python
    await _tap(tester, 'session-continue'); // compare
    await _tap(tester, 'session-choice-0'); // right
    expect(find.text('Right: same idea, two languages.'), findsOneWidget);

    await _tap(tester, 'session-continue'); // done
    expect(find.text('See it in Dart'), findsOneWidget);

    await _tap(tester, 'session-take-quiz');
    expect(find.text('QUESTION 1 OF 2'), findsOneWidget);
  });

  testWidgets('Open in the lesson shows that section in the Learn tab',
      (tester) async {
    await _openTeacherTab(tester);
    await _tap(tester, 'start-session-sample');
    await _tap(tester, 'session-continue'); // look-code

    await _tap(tester, 'open-in-lesson-look-code');

    expect(find.text('Some code'), findsOneWidget);
    expect(find.byKey(const ValueKey('reveal-sample.code')), findsOneWidget);
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 1); // Learn, after Home
  });

  testWidgets('Browse help opens the same sheet for a section', (tester) async {
    await _openTeacherTab(tester);

    await _tap(tester, 'browse-help-sample');
    await _tap(tester, 'help-sample.code');

    expect(find.byKey(const ValueKey('help-sheet')), findsOneWidget);
    expect(find.text('Look at what print is given.'), findsOneWidget);
  });

  testWidgets('back on the Teacher tab, a session just finished shows Finished',
      (tester) async {
    final tutorSessions = FakeTutorSessionRepository();
    await _openTeacherTab(tester, tutorSessions: tutorSessions);
    expect(find.byKey(const ValueKey('session-finished-sample')), findsNothing);

    await _tap(tester, 'start-session-sample');
    await _tap(tester, 'session-continue'); // look-code
    await _tap(tester, 'session-continue'); // predict
    await _tap(tester, 'session-choice-0'); // right
    await _tap(tester, 'session-continue'); // python
    await _tap(tester, 'session-continue'); // compare
    await _tap(tester, 'session-choice-0'); // right
    await _tap(tester, 'session-continue'); // done
    expect(tutorSessions.finished, {'sample'});

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(
        find.byKey(const ValueKey('session-finished-sample')), findsOneWidget);
  });
}
