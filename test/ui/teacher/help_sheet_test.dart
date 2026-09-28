import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/teacher/widgets/help_sheet.dart';

import '../../testing/app.dart';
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
}
