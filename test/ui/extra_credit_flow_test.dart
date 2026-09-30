import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

import '../testing/app.dart';
import '../testing/tour_fakes.dart';

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'tab, project, tour: a hint, an answer, resume, finish and the best',
      (tester) async {
    setScreenSize(tester, const Size(800, 1600));
    final tours = FakeTourProgressRepository();
    await tester.pumpWidget(testApp(tours: tours));
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    await _tap(tester, 'tab-extra-credit');
    await _tap(tester, 'project-card-sample-project');
    expect(find.text('Start tour'), findsOneWidget);

    await _tap(tester, 'start-tour');
    expect(find.text('Stop 1 of 6'), findsOneWidget);

    await _tap(tester, 'tour-next');
    await _tap(tester, 'tour-ask');
    await _tap(tester, 'show-hint');
    expect(find.text('Look at the last line of the function.'), findsOneWidget);
    await _tap(tester, 'close-help');
    await _tap(tester, 'choice-b');
    expect(find.text('Score 2 / 9'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Continue tour (stop 2 of 6)'), findsOneWidget);

    await _tap(tester, 'start-tour');
    expect(find.text('Stop 2 of 6'), findsOneWidget);
    expect(find.text('Score 2 / 9'), findsOneWidget);

    for (var i = 0; i < 5; i++) {
      await _tap(tester, 'tour-next');
    }
    expect(find.text('Tour finished'), findsOneWidget);
    expect(find.text('A new best score!'), findsOneWidget);

    await _tap(tester, 'tour-done');
    expect(find.text('Take the tour again'), findsOneWidget);
    expect(find.text('Best score 2 / 9'), findsOneWidget);
    expect(tours.records['sample-project']!.isFinished, isTrue);
  });

  testWidgets("a project whose files can't load says so on the tour",
      (tester) async {
    setScreenSize(tester, const Size(800, 1600));
    final projects = FakeProjectRepository()..failFiles = true;
    await tester.pumpWidget(testApp(projects: projects));
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    await _tap(tester, 'tab-extra-credit');
    await _tap(tester, 'project-card-sample-project');
    await _tap(tester, 'start-tour');

    expect(find.text("Couldn't load this project. Check your connection."),
        findsOneWidget);

    projects.failFiles = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Stop 1 of 6'), findsOneWidget);
  });
}
