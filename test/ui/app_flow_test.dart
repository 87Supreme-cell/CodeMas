// Walks the whole first slice through the real router and screens, with
// fake repositories: lesson list -> lesson -> predict/reveal -> quiz -> result.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:reading_good_code/data/repositories/lesson/lesson_repository.dart';
import 'package:reading_good_code/data/repositories/progress/progress_repository.dart';
import 'package:reading_good_code/data/repositories/theme/theme_repository.dart';
import 'package:reading_good_code/config/dependencies.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/main.dart';
import 'package:reading_good_code/routing/router.dart';
import 'package:reading_good_code/ui/core/themes/app_palette.dart';

import '../testing/fakes.dart';

Widget _app({
  required FakeLessonRepository lessons,
  required FakeProgressRepository progress,
  FakeThemeRepository? theme,
}) =>
    MultiProvider(
      providers: [
        Provider<LessonRepository>.value(value: lessons),
        Provider<ProgressRepository>.value(value: progress),
        Provider<ThemeRepository>.value(value: theme ?? FakeThemeRepository()),
        ...appViewModels,
      ],
      child: ReadingGoodCodeApp(router: buildRouter()),
    );

AppPalette _paletteOnScreen(WidgetTester tester) => AppPalette.of(
      tester.element(find.byKey(const ValueKey('theme-picker')).first),
    );

void main() {
  testWidgets('a learner can finish the lesson and pass the quiz',
      (tester) async {
    final progress = FakeProgressRepository();
    await tester.pumpWidget(
      _app(lessons: FakeLessonRepository(), progress: progress),
    );
    await tester.pumpAndSettle();

    // Lesson list
    expect(find.text('Sample lesson'), findsOneWidget);
    expect(find.text('Not started'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lesson-card-sample')));
    await tester.pumpAndSettle();

    // Predict, then reveal; the real-world example only appears after.
    expect(find.byKey(const ValueKey('real-world-sample.code')), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('prediction-sample.code')),
      'hi',
    );
    await tester.tap(find.byKey(const ValueKey('reveal-sample.code')));
    await tester.pumpAndSettle();
    expect(find.text('Actual output'), findsOneWidget);
    expect(find.text('It prints hi.'), findsOneWidget);
    expect(find.text('Coffee shop app'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('reveal-sample.python')),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('reveal-sample.python')));
    await tester.pumpAndSettle();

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
    await tester.tap(find.byKey(const ValueKey('next-question')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('choice-b')));
    await tester.pumpAndSettle();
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
      _app(lessons: lessons, progress: FakeProgressRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsOneWidget);

    lessons.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Sample lesson'), findsOneWidget);
  });

  testWidgets('opens on the saved theme', (tester) async {
    await tester.pumpWidget(
      _app(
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
      _app(
        lessons: FakeLessonRepository(),
        progress: FakeProgressRepository(),
        theme: theme,
      ),
    );
    await tester.pumpAndSettle();
    expect(_paletteOnScreen(tester), same(AppPalette.classroom));

    await tester.tap(find.byKey(const ValueKey('theme-picker')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('theme-option-cyberpunk')));
    await tester.pumpAndSettle();

    expect(_paletteOnScreen(tester), same(AppPalette.cyberpunk));
    expect(theme.saved, ThemeChoice.cyberpunk);
  });
}
