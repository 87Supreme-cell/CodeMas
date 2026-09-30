// Passing the quiz through the real router and screens, with Celebrations
// on: the overlay appears over the tabs and goes by itself.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/routing/routes.dart';

import '../testing/app.dart';
import '../testing/fakes.dart';
import '../testing/reward_fakes.dart';

const Progress _allRead = Progress(
  lessonId: 'sample',
  sectionsViewed: {'sample.intro', 'sample.code'},
  quizBestScore: null,
  quizAttempts: 0,
  completedAt: null,
);

Future<void> _openQuiz(
    WidgetTester tester, FakeRewardsRepository rewards) async {
  await tester.pumpWidget(testApp(
    session: FakeSessionRepository(language: CodeLanguage.dart),
    progress: FakeProgressRepository()..saved['sample'] = _allRead,
    rewards: rewards,
  ));
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(Scaffold).first))
      .go(Routes.quiz('sample'));
  await tester.pumpAndSettle();
}

Future<void> _choose(WidgetTester tester, String id) async {
  final choice = find.byKey(ValueKey('choice-$id'));
  await tester.ensureVisible(choice);
  await tester.pumpAndSettle();
  await tester.tap(choice);
  await tester.pumpAndSettle();
}

Future<void> _tapNext(WidgetTester tester) async {
  final next = find.byKey(const ValueKey('next-question'));
  await tester.scrollUntilVisible(next, 100,
      scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(next);
}

/// Answers both questions right; stops just after the last Next, before
/// any celebration has had time to go.
Future<void> _passQuiz(WidgetTester tester) async {
  await _choose(tester, 'a');
  await _tapNext(tester);
  await tester.pumpAndSettle();
  await _choose(tester, 'b');
  await _tapNext(tester);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('completing the only lesson celebrates its highest badge',
      (tester) async {
    await _openQuiz(tester, FakeRewardsRepository());

    await _passQuiz(tester);

    expect(find.text('Badge: All lessons'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Badge: All lessons'), findsNothing);
    expect(find.text('Passed. Nice work.'), findsOneWidget);
  });

  testWidgets('with its badges celebrated, it says Lesson complete!',
      (tester) async {
    await _openQuiz(
      tester,
      FakeRewardsRepository(
          celebrated: {'first-lesson', 'halfway', 'all-lessons'}),
    );

    await _passQuiz(tester);

    expect(find.text('Lesson complete!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('with Celebrations off, nothing shows', (tester) async {
    await _openQuiz(tester, FakeRewardsRepository(isOn: false));

    await _passQuiz(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('celebration-overlay')), findsNothing);
    expect(find.text('Passed. Nice work.'), findsOneWidget);
  });
}
