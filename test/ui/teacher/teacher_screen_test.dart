// The Teacher tab through the real router, which provides what its app bar
// needs, with fake repositories.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

import '../../testing/app.dart';
import '../../testing/fakes.dart';

Future<void> _openTeacherTab(
  WidgetTester tester, {
  required FakeTutorSessionRepository tutorSessions,
}) async {
  setScreenSize(tester, const Size(800, 1400));
  await tester.pumpWidget(testApp(tutorSessions: tutorSessions));
  await tester.pumpAndSettle();
  await startLearning(tester, CodeLanguage.dart);
  await tester.tap(find.byKey(const ValueKey('tab-teacher')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a finished session shows Finished, and can be started again',
      (tester) async {
    await _openTeacherTab(
      tester,
      tutorSessions: FakeTutorSessionRepository(finished: {'sample'}),
    );

    expect(
        find.byKey(const ValueKey('session-finished-sample')), findsOneWidget);
    expect(find.text('Finished'), findsOneWidget);
    expect(find.byKey(const ValueKey('start-session-sample')), findsOneWidget);
  });

  testWidgets('a session not yet finished shows no chip', (tester) async {
    await _openTeacherTab(tester, tutorSessions: FakeTutorSessionRepository());

    expect(find.byKey(const ValueKey('session-finished-sample')), findsNothing);
    expect(find.text('Finished'), findsNothing);
    expect(find.byKey(const ValueKey('start-session-sample')), findsOneWidget);
  });
}
