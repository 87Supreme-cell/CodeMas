import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

import '../testing/app.dart';
import '../testing/fakes.dart';

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Scrolls the Ask the teacher sheet (a virtualized `ListView`, so items
/// below the fold aren't built until scrolled into range) to bring [key]
/// into view.
Future<void> _scrollSheetTo(WidgetTester tester, String key) async {
  final sheetScrollable = find
      .descendant(
        of: find.byKey(const ValueKey('help-sheet')),
        matching: find.byType(Scrollable),
      )
      .first;
  await tester.scrollUntilVisible(
    find.byKey(ValueKey(key)),
    200,
    scrollable: sheetScrollable,
  );
  await tester.pumpAndSettle();
}

Future<void> _openCodeSectionHelp(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await startLearning(tester, CodeLanguage.dart);
  await _tap(tester, 'lesson-card-sample');
  await _tap(tester, 'ask-teacher-sample.code');
}

void main() {
  testWidgets('ask in a lesson, then follow the citation back to a section',
      (tester) async {
    final aiTeacher = FakeAiTeacherRepository(reply: const [
      ReplyText('It starts with the intro [[sample.intro]].'),
    ]);
    await tester.pumpWidget(testApp(aiTeacher: aiTeacher));
    await _openCodeSectionHelp(tester);

    await _scrollSheetTo(tester, 'ask-input');
    final input = find.byKey(const ValueKey('ask-input'));
    await tester.enterText(input, 'Where does it start?');
    await _tap(tester, 'ask-send');
    expect(find.textContaining('It starts with the intro.'), findsOneWidget);

    await _scrollSheetTo(tester, 'cite-sample.intro');
    await _tap(tester, 'cite-sample.intro');
    expect(find.byKey(const ValueKey('help-sheet')), findsNothing);
    expect(find.text('Intro'), findsWidgets);
  });

  testWidgets('with no provider, the sheet links to Settings', (tester) async {
    await tester.pumpWidget(
        testApp(aiTeacher: FakeAiTeacherRepository(provider: null)));
    await _openCodeSectionHelp(tester);
    await _scrollSheetTo(tester, 'ask-setup');
    await _tap(tester, 'ask-setup');
    expect(find.text('Settings'), findsWidgets);
  });
}
