import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

import '../testing/app.dart';
import '../testing/fakes.dart';

void main() {
  testWidgets('narrow screens get a bottom tab bar', (tester) async {
    setScreenSize(tester, const Size(400, 800));
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    expect(find.byKey(const ValueKey('nav-bar')), findsOneWidget);
    expect(find.byKey(const ValueKey('nav-rail')), findsNothing);
  });

  testWidgets('wide screens get a side rail', (tester) async {
    setScreenSize(tester, const Size(1200, 900));
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    expect(find.byKey(const ValueKey('nav-rail')), findsOneWidget);
    expect(find.byKey(const ValueKey('nav-bar')), findsNothing);
  });

  for (final (layout, size) in [
    ('bottom bar', const Size(400, 800)),
    ('side rail', const Size(1200, 900)),
  ]) {
    testWidgets('Home in the $layout goes back to the landing page',
        (tester) async {
      setScreenSize(tester, size);
      await tester.pumpWidget(testApp());
      await tester.pumpAndSettle();
      await startLearning(tester, CodeLanguage.dart);
      expect(find.text('What do you want to learn?'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('tab-home')));
      await tester.pumpAndSettle();

      expect(find.text('What do you want to learn?'), findsOneWidget);
      expect(find.byKey(const ValueKey('tile-settings')), findsOneWidget);
    });
  }

  testWidgets('Home never shows as the selected tab', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.destinations, hasLength(6));
    expect(bar.selectedIndex, 1); // Learn, after Home
  });

  testWidgets('Home never shows as the selected rail item', (tester) async {
    setScreenSize(tester, const Size(1200, 900));
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.destinations, hasLength(6));
    expect(rail.selectedIndex, 1); // Learn, after Home
  });

  testWidgets('the Teacher tab lists lessons with a tutor session',
      (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    await tester.tap(find.byKey(const ValueKey('tab-teacher')));
    await tester.pumpAndSettle();

    expect(find.text('WORKS OFFLINE'), findsOneWidget);
    expect(find.text('COMING NEXT'), findsNothing);
    expect(find.text('Sample lesson'), findsOneWidget);
    expect(find.byKey(const ValueKey('start-session-sample')), findsOneWidget);
  });

  testWidgets('the Teacher tab says when a lesson has no notes yet',
      (tester) async {
    await tester.pumpWidget(
      testApp(teacher: FakeTeacherRepository(notes: const {})),
    );
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    await tester.tap(find.byKey(const ValueKey('tab-teacher')));
    await tester.pumpAndSettle();

    expect(find.text('Teacher notes coming soon'), findsOneWidget);
    expect(find.byKey(const ValueKey('start-session-sample')), findsNothing);
  });

  testWidgets('Extra credit lists the projects', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    await tester.tap(find.byKey(const ValueKey('tab-extra-credit')));
    await tester.pumpAndSettle();

    expect(find.text('COMING NEXT'), findsNothing);
    expect(find.byKey(const ValueKey('project-card-sample-project')),
        findsOneWidget);
    expect(find.text('Not toured yet'), findsOneWidget);
  });
}
