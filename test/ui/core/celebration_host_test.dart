import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/routing/routes.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration_host.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/core/view_models/celebrations_viewmodel.dart';

import '../../testing/fakes.dart';
import '../../testing/reward_fakes.dart';
import '../../testing/tour_fakes.dart';

const _lessonBadges = {'first-lesson', 'halfway', 'all-lessons'};

Future<CelebrationsViewModel> _pumpHost(
  WidgetTester tester, {
  required FakeRewardsRepository rewards,
  FakeTourProgressRepository? tours,
}) async {
  final celebrations = CelebrationsViewModel(
    rewardsRepository: rewards,
    lessonRepository: FakeLessonRepository(),
    progressRepository: FakeProgressRepository()
      ..saved['sample'] = Progress(
        lessonId: 'sample',
        sectionsViewed: const {'sample.intro', 'sample.code'},
        quizBestScore: 2,
        quizAttempts: 1,
        completedAt: DateTime.utc(2026, 9, 30, 12),
      ),
    projectRepository: FakeProjectRepository(),
    tourProgressRepository: tours ?? FakeTourProgressRepository(),
  );
  addTearDown(celebrations.dispose);
  final router = GoRouter(routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const CelebrationHost(
        child: Scaffold(body: Text('A tab')),
      ),
    ),
    GoRoute(
      path: Routes.finished,
      builder: (context, state) => const Scaffold(body: Text('Certificate')),
    ),
  ]);
  addTearDown(router.dispose);
  await tester.pumpWidget(ChangeNotifierProvider.value(
    value: celebrations,
    child: MaterialApp.router(
      theme: AppTheme.build(ThemeChoice.fallback),
      routerConfig: router,
    ),
  ));
  await tester.pumpAndSettle();
  return celebrations;
}

void main() {
  testWidgets('shows what the view model hands over', (tester) async {
    final celebrations = await _pumpHost(tester,
        rewards: FakeRewardsRepository(celebrated: {..._lessonBadges}));

    await celebrations.celebrate(
        event: RewardEvent.lessonCompleted, language: CodeLanguage.dart);
    await tester.pump();

    expect(find.text('Lesson complete!'), findsOneWidget);
    expect(celebrations.pending, isNull);
  });

  testWidgets('the Finished badge opens the certificate', (tester) async {
    final celebrations = await _pumpHost(
      tester,
      rewards: FakeRewardsRepository(celebrated: {..._lessonBadges}),
      tours: FakeTourProgressRepository(records: {
        'sample-project':
            const TourRecord(projectId: 'sample-project').finished(5),
      }),
    );

    await celebrations.celebrate(
        event: RewardEvent.tourCompleted, language: CodeLanguage.dart);
    await tester.pump();
    expect(find.text('Badge: Finished'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('celebration-action')));
    await tester.pumpAndSettle();

    expect(find.text('Certificate'), findsOneWidget);
    expect(find.text('Badge: Finished'), findsNothing);
  });

  group('the Finished dialog from the keyboard', () {
    Future<CelebrationsViewModel> showFinished(WidgetTester tester) async {
      final celebrations = await _pumpHost(
        tester,
        rewards: FakeRewardsRepository(celebrated: {..._lessonBadges}),
        tours: FakeTourProgressRepository(records: {
          'sample-project':
              const TourRecord(projectId: 'sample-project').finished(5),
        }),
      );
      await celebrations.celebrate(
          event: RewardEvent.tourCompleted, language: CodeLanguage.dart);
      await tester.pump();
      await tester.pump();
      return celebrations;
    }

    testWidgets('View certificate has focus and Enter opens the certificate',
        (tester) async {
      await showFinished(tester);

      final focused = FocusManager.instance.primaryFocus?.context;
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('celebration-action')),
              matching: find.byElementPredicate((e) => e == focused)),
          findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(find.text('Certificate'), findsOneWidget);
      expect(find.text('Badge: Finished'), findsNothing);
    });

    testWidgets('Escape closes it and stays on the page', (tester) async {
      await showFinished(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.text('Badge: Finished'), findsNothing);
      expect(find.text('Certificate'), findsNothing);
      expect(find.text('A tab'), findsOneWidget);
    });

    testWidgets('a later celebration does not stack on the open dialog',
        (tester) async {
      final celebrations = await showFinished(tester);

      await celebrations.celebrate(
          event: RewardEvent.lessonCompleted, language: CodeLanguage.dart);
      await tester.pump();

      expect(find.text('Badge: Finished'), findsOneWidget);
      expect(find.text('Lesson complete!'), findsNothing);
      expect(find.byKey(const ValueKey('celebration-action')), findsOneWidget);
    });
  });

  testWidgets('switched off, nothing shows', (tester) async {
    final celebrations =
        await _pumpHost(tester, rewards: FakeRewardsRepository(isOn: false));

    await celebrations.celebrate(
        event: RewardEvent.lessonCompleted, language: CodeLanguage.dart);
    await tester.pump();

    expect(find.byKey(const ValueKey('celebration-overlay')), findsNothing);
  });
}
