import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/badge.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration_overlay.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/core/ui/codey.dart';

Future<void> _show(
  WidgetTester tester,
  Celebration celebration, {
  VoidCallback? onAction,
  bool reduceMotion = false,
  FocusNode? pageFocus,
}) async {
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(ThemeChoice.fallback),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: child!,
    ),
    home: Scaffold(
      body: Column(children: [
        Semantics(
          label: 'Page beneath',
          child: Focus(
            focusNode: pageFocus,
            child: const SizedBox(width: 10, height: 10),
          ),
        ),
        Builder(
          builder: (context) => TextButton(
            key: const ValueKey('celebrate'),
            onPressed: () => CelebrationOverlay.show(context, celebration,
                onAction: onAction),
            child: const Text('Celebrate'),
          ),
        ),
      ]),
    ),
  ));
  pageFocus?.requestFocus();
  await tester.pump();
  await tester.tap(find.byKey(const ValueKey('celebrate')));
  await tester.pump();
}

Finder get _title => find.byKey(const ValueKey('celebration-title'));

CodeyMood _mood(WidgetTester tester) =>
    tester.widget<Codey>(find.byType(Codey)).mood;

void main() {
  final lesson = Celebration.forEvent(RewardEvent.lessonCompleted);

  testWidgets('an overlay shows the celebrating CODEy and announces its title',
      (tester) async {
    await _show(tester, lesson);

    expect(find.text('Lesson complete!'), findsOneWidget);
    expect(_mood(tester), CodeyMood.celebrating);
    expect(
        tester.takeAnnouncements().map((a) => a.message), ['Lesson complete!']);
  });

  testWidgets('it goes away by itself after 2.5 seconds', (tester) async {
    await _show(tester, lesson);

    await tester.pump(const Duration(milliseconds: 2400));
    expect(_title, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(_title, findsNothing);
  });

  testWidgets('a tap dismisses it early', (tester) async {
    await _show(tester, lesson);

    await tester.tap(find.byKey(const ValueKey('celebration-overlay')));
    await tester.pump();

    expect(_title, findsNothing);
  });

  testWidgets('a toast shows a happy CODEy and goes after 2 seconds',
      (tester) async {
    await _show(tester, Celebration.forEvent(RewardEvent.quizPassed));

    expect(find.byKey(const ValueKey('celebration-toast')), findsOneWidget);
    expect(find.text('Quiz passed'), findsOneWidget);
    expect(_mood(tester), CodeyMood.happy);

    await tester.pump(toastShowsFor);
    await tester.pumpAndSettle();
    expect(_title, findsNothing);
  });

  testWidgets('the Finished badge waits for the learner and runs its action',
      (tester) async {
    var opened = 0;
    await _show(tester, Celebration.forBadge(RewardBadge.finished),
        onAction: () => opened++);

    await tester.pump(const Duration(seconds: 10));
    expect(find.text('Badge: Finished'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('celebration-action')));
    await tester.pumpAndSettle();

    expect(opened, 1);
    expect(_title, findsNothing);
  });

  testWidgets('Close dismisses it without the action', (tester) async {
    var opened = 0;
    await _show(tester, Celebration.forBadge(RewardBadge.finished),
        onAction: () => opened++);

    await tester.tap(find.byKey(const ValueKey('celebration-close')));
    await tester.pumpAndSettle();

    expect(opened, 0);
    expect(_title, findsNothing);
  });

  testWidgets('with reduced motion CODEy holds still; the title is announced',
      (tester) async {
    await _show(tester, lesson, reduceMotion: true);
    await tester.pump(const Duration(milliseconds: 500));

    final paint = tester.widget<CustomPaint>(find.descendant(
        of: find.byType(Codey), matching: find.byType(CustomPaint)));
    expect(codeyPoseOf(paint).progress, 0);
    expect(
        tester.takeAnnouncements().map((a) => a.message), ['Lesson complete!']);
  });

  testWidgets('the Finished overlay focuses its action, and Escape closes it',
      (tester) async {
    var opened = 0;
    await _show(tester, Celebration.forBadge(RewardBadge.finished),
        onAction: () => opened++);
    await tester.pump();

    final focused = FocusManager.instance.primaryFocus?.context;
    expect(focused, isNotNull);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('celebration-action')),
            matching: find.byElementPredicate((e) => e == focused)),
        findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(opened, 0);
    expect(_title, findsNothing);
  });

  testWidgets(
      'a timed overlay leaves focus on the page; a waiting one takes it',
      (tester) async {
    final pageFocus = FocusNode();
    addTearDown(pageFocus.dispose);

    await _show(tester, lesson, pageFocus: pageFocus);
    expect(_title, findsOneWidget);
    expect(FocusManager.instance.primaryFocus, pageFocus);
    await tester.pump(overlayShowsFor);
    await tester.pumpAndSettle();

    await _show(tester, Celebration.forBadge(RewardBadge.finished),
        pageFocus: pageFocus);
    expect(FocusManager.instance.primaryFocus, isNot(pageFocus));
  });

  testWidgets('the waiting overlay hides the page beneath from assistive tech',
      (tester) async {
    final handle = tester.ensureSemantics();
    await _show(tester, Celebration.forBadge(RewardBadge.finished));
    await tester.pump();

    expect(find.semantics.byLabel('Page beneath'), findsNothing);
    expect(find.semantics.byLabel('Badge: Finished'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('celebration-close')));
    await tester.pumpAndSettle();
    expect(find.semantics.byLabel('Page beneath'), findsOneWidget);
    handle.dispose();
  });
}
