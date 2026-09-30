import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/teacher/widgets/help_sheet.dart';

import '../../testing/app.dart';
import '../../testing/tour_fakes.dart';
import 'demo_help.dart';

Future<void> _openSheet(WidgetTester tester) async {
  // Tall enough that the whole sheet is built without scrolling.
  setScreenSize(tester, const Size(800, 1600));
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(ThemeChoice.fallback),
    home: const Scaffold(
      body: AskTeacherButton(section: demoSection, help: demoHelp),
    ),
  ));
  await tester.tap(find.byKey(const ValueKey('ask-teacher-demo.code')));
  await tester.pumpAndSettle();
}

Future<void> _openGated(WidgetTester tester, FakeHelpGate gate) async {
  setScreenSize(tester, const Size(800, 1600));
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(ThemeChoice.fallback),
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          key: const ValueKey('open'),
          onPressed: () => showHelpSheet(
            context,
            section: demoSection,
            help: demoHelp,
            gate: gate,
          ),
          child: const Text('Open'),
        ),
      ),
    ),
  ));
  await tester.tap(find.byKey(const ValueKey('open')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the first hint, then one more per tap', (tester) async {
    await _openSheet(tester);

    expect(find.byKey(const ValueKey('help-sheet')), findsOneWidget);
    expect(find.text('Demo code'), findsOneWidget);
    expect(find.text('Nudge.'), findsOneWidget);
    expect(find.text('Closer.'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('show-hint')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('show-hint')));
    await tester.pumpAndSettle();

    expect(find.text('Nearly the answer.'), findsOneWidget);
    expect(find.byKey(const ValueKey('show-hint')), findsNothing);
  });

  testWidgets('walks through the code one range at a time', (tester) async {
    await _openSheet(tester);

    expect(find.text('main starts here.'), findsOneWidget);
    expect(find.textContaining('Step 1 of 2'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('walkthrough-next')));
    await tester.pumpAndSettle();

    expect(find.text('print writes hi.'), findsOneWidget);
    expect(find.textContaining('Step 2 of 2'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('walkthrough-next')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('mistakes and questions open to show more', (tester) async {
    await _openSheet(tester);

    expect(find.text('Common mistakes'), findsOneWidget);
    expect(find.text('Dart starts every program at main.'), findsNothing);

    await tester.tap(find.text('Why main?'));
    await tester.pumpAndSettle();

    expect(find.text('Dart starts every program at main.'), findsOneWidget);
  });

  testWidgets('the close button closes the sheet', (tester) async {
    await _openSheet(tester);

    await tester.tap(find.byKey(const ValueKey('close-help')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('help-sheet')), findsNothing);
  });

  testWidgets('a limited gate shows only hints, each for one use',
      (tester) async {
    final gate = FakeHelpGate();
    await _openGated(tester, gate);

    expect(find.textContaining('Help left: 3 of 3'), findsOneWidget);
    expect(find.text('Nudge.'), findsNothing);
    expect(find.text('Walk me through it'), findsNothing);
    expect(find.text('Common mistakes'), findsNothing);
    expect(find.text('Questions learners ask'), findsNothing);
    expect(find.text('Show a hint'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('show-hint')));
    await tester.pumpAndSettle();

    expect(find.text('Nudge.'), findsOneWidget);
    expect(find.textContaining('Help left: 2 of 3'), findsOneWidget);
  });

  testWidgets('a spent budget locks hints and counts down to the refill',
      (tester) async {
    final gate = FakeHelpGate(
      usesLeft: 0,
      refillIn: const Duration(minutes: 7, seconds: 41, milliseconds: 500),
    );
    await _openGated(tester, gate);

    expect(find.text('Help refills in 7:42'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const ValueKey('show-hint')))
          .onPressed,
      isNull,
    );

    gate.refillIn = const Duration(minutes: 7, seconds: 40, milliseconds: 500);
    await tester.pump(const Duration(seconds: 1));

    expect(gate.refreshes, greaterThan(0));
    expect(find.text('Help refills in 7:41'), findsOneWidget);
  });

  testWidgets('a gate that is not limited leaves the sheet as it was',
      (tester) async {
    await _openGated(tester, FakeHelpGate(isLimited: false));

    expect(find.byKey(const ValueKey('help-budget')), findsNothing);
    expect(find.text('Nudge.'), findsOneWidget);
    expect(find.text('Questions learners ask'), findsOneWidget);
  });
}
