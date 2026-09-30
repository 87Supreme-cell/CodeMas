// The certificate through the real router: from the Progress page, and
// closed to anyone without a language.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/routing/router.dart';
import 'package:reading_good_code/routing/routes.dart';

import '../testing/app.dart';
import '../testing/fakes.dart';
import '../testing/reward_fakes.dart';
import '../testing/tour_fakes.dart';

void _openAt(WidgetTester tester, String location) {
  tester.binding.platformDispatcher.defaultRouteNameTestValue = location;
  addTearDown(tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
}

void main() {
  test('the certificate needs a language', () {
    expect(Routes.finished, '/finished');
    expect(languageGate(language: null, location: Routes.finished), '/');
    expect(
      languageGate(language: CodeLanguage.dart, location: Routes.finished),
      isNull,
    );
  });

  testWidgets('View certificate on Progress opens it, and Back returns',
      (tester) async {
    _openAt(tester, Routes.progress);
    await tester.pumpWidget(testApp(
      session: FakeSessionRepository(language: CodeLanguage.dart),
      progress: FakeProgressRepository()
        ..saved['sample'] = Progress(
          lessonId: 'sample',
          sectionsViewed: const {'sample.intro', 'sample.code'},
          quizBestScore: 2,
          quizAttempts: 1,
          completedAt: DateTime.utc(2026, 9, 30, 12),
        ),
      tours: FakeTourProgressRepository(records: {
        'sample-project':
            const TourRecord(projectId: 'sample-project').finished(5),
      }),
    ));
    await tester.pumpAndSettle();

    final button = find.byKey(const ValueKey('view-certificate'));
    await tester.scrollUntilVisible(button, 100,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.text('You finished CodeMas in Dart'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Progress'), findsOneWidget);
  });

  testWidgets('without a language /finished goes home', (tester) async {
    _openAt(tester, Routes.finished);
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    expect(find.text('What do you want to learn?'), findsOneWidget);
  });

  testWidgets('the Finished overlay action opens the certificate',
      (tester) async {
    await tester.pumpWidget(testApp(
      session: FakeSessionRepository(language: CodeLanguage.dart),
      progress: FakeProgressRepository()
        ..saved['sample'] = const Progress(
          lessonId: 'sample',
          sectionsViewed: {'sample.intro', 'sample.code'},
          quizBestScore: null,
          quizAttempts: 0,
          completedAt: null,
        ),
      tours: FakeTourProgressRepository(records: {
        'sample-project': finishedTourRecord('sample-project'),
      }),
      rewards: FakeRewardsRepository(celebrated: {
        'first-lesson',
        'halfway',
        'all-lessons',
        'tour-guide',
      }),
    ));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .go(Routes.quiz('sample'));
    await tester.pumpAndSettle();

    for (final id in ['a', 'b']) {
      final choice = find.byKey(ValueKey('choice-$id'));
      await tester.ensureVisible(choice);
      await tester.pumpAndSettle();
      await tester.tap(choice);
      await tester.pumpAndSettle();
      final next = find.byKey(const ValueKey('next-question'));
      await tester.scrollUntilVisible(next, 100,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(next);
      if (id == 'a') await tester.pumpAndSettle();
    }
    // Stop before the overlay has had time to go by itself; the Finished
    // one waits for the learner anyway.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byKey(const ValueKey('celebration-action')));
    await tester.pumpAndSettle();

    expect(find.text('You finished CodeMas in Dart'), findsOneWidget);
  });
}
