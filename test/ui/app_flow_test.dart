// Walks the whole first slice through the real router and screens, with
// fake repositories: lesson list -> lesson -> predict/reveal -> quiz -> result.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/resume_point.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_palette.dart';
import 'package:reading_good_code/ui/core/view_models/session_viewmodel.dart';
import 'package:reading_good_code/ui/home/widgets/home_screen.dart';

import '../testing/app.dart';
import '../testing/fakes.dart';

// `skipOffstage: false`: after pushing the Settings route, the screen
// underneath (and its gear button) goes offstage, unlike the old
// theme-picker button, which opened its sheet directly over the current
// screen. The palette itself is inherited app-wide, so an offstage
// element reports it exactly the same as an onstage one.
AppPalette _paletteOnScreen(WidgetTester tester) => AppPalette.of(
      tester.element(
        find
            .byKey(const ValueKey('settings-button'), skipOffstage: false)
            .first,
      ),
    );

void main() {
  testWidgets('a learner can finish the lesson and pass the quiz',
      (tester) async {
    final progress = FakeProgressRepository();
    await tester.pumpWidget(
      testApp(lessons: FakeLessonRepository(), progress: progress),
    );
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    // Lesson list
    expect(find.text('Sample lesson'), findsOneWidget);
    expect(find.text('Not started'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lesson-card-sample')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('reveal-sample.python')), findsNothing);

    // Predict, then reveal; the real-world example only appears after.
    expect(find.byKey(const ValueKey('real-world-sample.code')), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('prediction-sample.code')),
      'hi',
    );
    // "Ask the teacher" under each section pushes the button down the page.
    final reveal = find.byKey(const ValueKey('reveal-sample.code'));
    await tester.ensureVisible(reveal);
    await tester.pumpAndSettle();
    await tester.tap(reveal);
    await tester.pumpAndSettle();
    expect(find.text('Actual output'), findsOneWidget);
    expect(find.text('It prints hi.'), findsOneWidget);
    expect(find.text('Coffee shop app'), findsOneWidget);

    // The good version in Python is folded, not shown inline.
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('other-languages')),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('See it in other languages (1)'), findsOneWidget);

    // Quiz
    // The lesson list's Scrollable comes first; code cards nest their own.
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('start-quiz')),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('start-quiz')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('real-world-q1')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('choice-a')));
    await tester.pumpAndSettle();
    expect(find.text('Correct'), findsOneWidget);
    expect(find.text('Airline check-in'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('next-question')),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('next-question')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('choice-b')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('next-question')),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('next-question')));
    await tester.pumpAndSettle();

    // Result
    expect(find.text('2 of 2 correct'), findsOneWidget);
    expect(find.text('Passed. Nice work.'), findsOneWidget);
    expect(progress.saved['sample']!.isCompleted, isTrue);
  });

  testWidgets('shows a retry button when content fails to load',
      (tester) async {
    final lessons = FakeLessonRepository(fail: true);
    await tester.pumpWidget(
      testApp(lessons: lessons, progress: FakeProgressRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsOneWidget);

    lessons.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('What do you want to learn?'), findsOneWidget);
  });

  testWidgets('opens on the saved theme', (tester) async {
    await tester.pumpWidget(
      testApp(
        lessons: FakeLessonRepository(),
        progress: FakeProgressRepository(),
        theme: FakeThemeRepository(saved: ThemeChoice.sageStudio),
      ),
    );
    await tester.pumpAndSettle();

    expect(_paletteOnScreen(tester), same(AppPalette.sageStudio));
  });

  testWidgets('picking a theme restyles the app and saves the choice',
      (tester) async {
    final theme = FakeThemeRepository();
    await tester.pumpWidget(
      testApp(
        lessons: FakeLessonRepository(),
        progress: FakeProgressRepository(),
        theme: theme,
      ),
    );
    await tester.pumpAndSettle();
    expect(_paletteOnScreen(tester), same(AppPalette.classroom));

    await tester.tap(find.byKey(const ValueKey('settings-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-theme')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('theme-option-cyberpunk')));
    await tester.pumpAndSettle();

    expect(_paletteOnScreen(tester), same(AppPalette.cyberpunk));
    expect(theme.saved, ThemeChoice.cyberpunk);
  });

  testWidgets('first launch: pick a language, confirm, and land on Learn',
      (tester) async {
    final session = FakeSessionRepository();
    await tester.pumpWidget(testApp(session: session));
    await tester.pumpAndSettle();

    expect(find.text('What do you want to learn?'), findsOneWidget);
    expect(find.text('1 lesson'), findsOneWidget);
    expect(find.text('Lessons coming soon'), findsOneWidget);
    expect(find.byKey(const ValueKey('resume-card')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('language-card-dart')));
    await tester.pumpAndSettle();
    expect(find.text('Dart at a glance'), findsOneWidget);
    expect(find.text('Typically used for'), findsOneWidget);
    expect(find.text('Flutter apps'), findsOneWidget);

    final start = find.byKey(const ValueKey('start-learning'));
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pumpAndSettle();

    expect(find.text('Sample lesson'), findsOneWidget);
    expect(session.language, CodeLanguage.dart);
  });

  testWidgets('Pick another goes back to the home page', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('language-card-csharp')));
    await tester.pumpAndSettle();

    final back = find.byKey(const ValueKey('pick-another'));
    await tester.ensureVisible(back);
    await tester.tap(back);
    await tester.pumpAndSettle();

    expect(find.text('What do you want to learn?'), findsOneWidget);
  });

  testWidgets('a returning learner can resume where they left off',
      (tester) async {
    final session = FakeSessionRepository();
    final progress = FakeProgressRepository();
    await tester.pumpWidget(testApp(session: session, progress: progress));
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);
    await tester.tap(find.byKey(const ValueKey('lesson-card-sample')));
    await tester.pumpAndSettle();
    expect(session.resume?.sectionId, 'sample.intro');

    // Relaunch with the same saved data.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(testApp(session: session, progress: progress));
    await tester.pumpAndSettle();

    expect(find.text('Dart · section 1 of 2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('resume-card')));
    await tester.pumpAndSettle();
    expect(find.text('Intro'), findsOneWidget);
  });

  testWidgets('Learn says so when the language has no lessons yet',
      (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.csharp);

    expect(find.text('No C# lessons yet'), findsOneWidget);
  });

  testWidgets('the Library tab lists guides for the chosen language',
      (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    await tester.tap(find.byKey(const ValueKey('tab-library')));
    await tester.pumpAndSettle();
    expect(find.text('Sample guide'), findsOneWidget);

    await tester
        .tap(find.byKey(const ValueKey('guide-card-dart-sample-guide')));
    await tester.pumpAndSettle();
    expect(find.text('final is set once'), findsOneWidget);
  });

  testWidgets('Resources opens official links, and says so if one fails',
      (tester) async {
    final links = FakeLinkLauncher();
    await tester.pumpWidget(testApp(links: links));
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);
    await tester.tap(find.byKey(const ValueKey('tab-resources')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('link-https://dart.dev/')));
    await tester.pumpAndSettle();
    expect(links.opened, ['https://dart.dev/']);

    links.succeed = false;
    await tester.tap(find.byKey(const ValueKey('link-https://dart.dev/')));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't open https://dart.dev/"), findsOneWidget);
  });

  testWidgets('Settings resets progress after confirming', (tester) async {
    final progress = FakeProgressRepository()
      ..saved['sample'] =
          const Progress.empty('sample').withSectionViewed('sample.intro');
    final session = FakeSessionRepository(
      language: CodeLanguage.dart,
      resume: ResumePoint(
        lessonId: 'sample',
        sectionId: 'sample.intro',
        updatedAt: DateTime.utc(2026),
      ),
    );
    await tester.pumpWidget(testApp(progress: progress, session: session));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('resume-card')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('settings-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-reset')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-reset')));
    await tester.pumpAndSettle();

    expect(find.text('Progress reset'), findsOneWidget);
    expect(progress.saved, isEmpty);
    expect(session.resume, isNull);
    expect(session.language, CodeLanguage.dart);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('resume-card')), findsNothing);
  });

  testWidgets('Learn shows reset progress on return from Settings',
      (tester) async {
    final progress = FakeProgressRepository()
      ..saved['sample'] =
          const Progress.empty('sample').withSectionViewed('sample.intro');
    await tester.pumpWidget(testApp(progress: progress));
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);
    expect(find.text('In progress'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('settings-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-reset')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-reset')));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Not started'), findsOneWidget);
  });

  testWidgets('a deep link opens the lesson focused on the saved language',
      (tester) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue =
        '/learn/lesson/sample';
    addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    final session = FakeSessionRepository(language: CodeLanguage.dart);
    await tester.pumpWidget(testApp(session: session));
    await tester.pumpAndSettle();

    // The Python version is folded away because the focus is Dart.
    expect(
      find.byKey(const ValueKey('other-languages'), skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('a deep link to a tab goes home when no language is saved',
      (tester) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue = '/learn';
    addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    expect(find.text('What do you want to learn?'), findsOneWidget);
    expect(find.text('Sample lesson'), findsNothing);
  });

  testWidgets('choosing a language keeps the home view model', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    HomeScreen homeScreen() =>
        tester.widget<HomeScreen>(find.byType(HomeScreen));
    final viewModelBefore = homeScreen().viewModel;

    final session =
        tester.element(find.byType(HomeScreen)).read<SessionViewModel>();
    await session.choose(CodeLanguage.dart);
    await tester.pumpAndSettle();

    expect(homeScreen().viewModel, same(viewModelBefore));
  });

  testWidgets('the app is called CodeMas', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).title, 'CodeMas');
    expect(find.text('CodeMas'), findsOneWidget);
  });

  testWidgets('the Recent page reopens a lesson where it left off',
      (tester) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue = '/recent';
    addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    final session = FakeSessionRepository(
      language: CodeLanguage.dart,
      resume: ResumePoint(
        lessonId: 'sample',
        sectionId: 'sample.code',
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    await tester.pumpWidget(testApp(session: session));
    await tester.pumpAndSettle();

    expect(find.text('Section 2 of 2 · Today'), findsOneWidget);

    // Opened by deep link, so this is the stack root: back must go to '/'.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('What do you want to learn?'), findsOneWidget);

    // Back on Recent, the rest of the original flow still works.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(testApp(session: session));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('recent-sample')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('reveal-sample.code')), findsOneWidget);
  });

  testWidgets('the Recent page shows a completed lesson as done',
      (tester) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue = '/recent';
    addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    final session = FakeSessionRepository(
      language: CodeLanguage.dart,
      resume: ResumePoint(
        lessonId: 'sample',
        sectionId: 'sample.intro',
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    final progress = FakeProgressRepository()
      ..saved['sample'] =
          const Progress.empty('sample').markCompleted(DateTime.utc(2026));
    await tester.pumpWidget(testApp(session: session, progress: progress));
    await tester.pumpAndSettle();

    expect(find.textContaining('Done · '), findsOneWidget);
  });

  testWidgets('the Recent page says so when there is nothing yet',
      (tester) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue = '/recent';
    addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    expect(find.text('No recent lessons yet'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('recent-choose-language')));
    await tester.pumpAndSettle();

    expect(find.text('What do you want to learn?'), findsOneWidget);
  });

  testWidgets('the landing page explains the app and offers shortcuts',
      (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    expect(
        find.text('Learn to read code the way reviewers do.'), findsOneWidget);
    expect(find.byKey(const ValueKey('tile-resources')), findsOneWidget);
    expect(find.byKey(const ValueKey('tile-settings')), findsOneWidget);
    expect(find.byKey(const ValueKey('tile-recent')), findsNothing);
    expect(find.byKey(const ValueKey('tile-progress')), findsNothing);
    expect(find.text('What do you want to learn?'), findsOneWidget);
  });

  testWidgets('landing tiles open Recent and Progress once there is history',
      (tester) async {
    final session = FakeSessionRepository(
      language: CodeLanguage.dart,
      resume: ResumePoint(
        lessonId: 'sample',
        sectionId: 'sample.intro',
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    final progress = FakeProgressRepository()
      ..saved['sample'] =
          const Progress.empty('sample').withSectionViewed('sample.intro');
    await tester.pumpWidget(testApp(session: session, progress: progress));
    await tester.pumpAndSettle();

    expect(find.text('1 recent lesson'), findsOneWidget);
    expect(find.text('0 of 1 lessons done'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tile-recent')));
    await tester.pumpAndSettle();
    expect(find.text('Recent lessons'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('tile-progress')));
    await tester.pumpAndSettle();
    expect(find.text('Progress'), findsOneWidget);
  });

  testWidgets('the Resources tile shows the languages until one is chosen',
      (tester) async {
    setScreenSize(tester, const Size(390, 700));
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('tile-resources')));
    await tester.pumpAndSettle();

    expect(find.text('What do you want to learn?'), findsOneWidget);
    expect(find.byKey(const ValueKey('language-card-dart')), findsOneWidget);
  });

  testWidgets('the Progress page sums up and filters by language',
      (tester) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue = '/progress';
    addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    final progress = FakeProgressRepository()
      ..saved['sample'] = const Progress.empty('sample')
          .withSectionViewed('sample.intro')
          .withQuizAttempt(1);
    await tester.pumpWidget(testApp(
      session: FakeSessionRepository(language: CodeLanguage.dart),
      progress: progress,
    ));
    await tester.pumpAndSettle();

    // Scoped to the lessons-done stat: "0 of 1" also shows, coincidentally,
    // as the projects-toured stat (the default fixture has one project,
    // not yet toured).
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('lessons-done')),
        matching: find.text('0 of 1'),
      ),
      findsOneWidget,
    );
    expect(find.text('1 of 2'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);

    await tester.tap(find.text('All languages'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 3'), findsOneWidget);

    // Opened by deep link, so this is the stack root: back must go to '/'.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('What do you want to learn?'), findsOneWidget);
  });

  // go_router re-runs a route's builder when the stack changes; building a
  // fresh view model there swapped the landing page's contents on every
  // return from Settings, which lost the scroll position.
  testWidgets('returning from Settings keeps the landing page and its scroll',
      (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    HomeScreen homeScreen() =>
        tester.widget<HomeScreen>(find.byType(HomeScreen));
    final viewModelBefore = homeScreen().viewModel;
    final scrollable = find.byType(Scrollable).first;
    await tester.drag(scrollable, const Offset(0, -300));
    await tester.pumpAndSettle();
    final offsetBefore =
        tester.state<ScrollableState>(scrollable).position.pixels;
    expect(offsetBefore, greaterThan(0));

    await tester.tap(find.byKey(const ValueKey('settings-button')));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(homeScreen().viewModel, same(viewModelBefore));
    expect(
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .pixels,
        offsetBefore);
  });

  // The Learn list is kept while a lesson is open over it, so it has to
  // reload when the lesson closes to show what the learner just read.
  testWidgets('the Learn list shows new progress after closing a lesson',
      (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);
    expect(find.text('Not started'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lesson-card-sample')));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Not started'), findsNothing);
    expect(find.text('In progress'), findsOneWidget);
  });

  // Screens now keep their view model while their page stays open; the
  // landing page must still reflect a language picked since it was built.
  testWidgets('the landing page follows a language switched in Settings',
      (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);
    await tester.tap(find.byKey(const ValueKey('tab-home')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('settings-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-language')));
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.csharp);
    await tester.tap(find.byKey(const ValueKey('tab-home')));
    await tester.pumpAndSettle();

    Finder chipOn(CodeLanguage language) => find.descendant(
          of: find.byKey(ValueKey('language-card-${language.name}')),
          matching: find.text('YOUR LANGUAGE'),
        );
    await tester
        .ensureVisible(find.byKey(const ValueKey('language-card-csharp')));
    expect(chipOn(CodeLanguage.csharp), findsOneWidget);
    expect(chipOn(CodeLanguage.dart), findsNothing);
  });
}
