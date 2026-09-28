import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

import '../testing/app.dart';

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

  testWidgets('the Teacher tab says what is coming next', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    await tester.tap(find.byKey(const ValueKey('tab-teacher')));
    await tester.pumpAndSettle();

    expect(find.text('An AI teacher that answers from your lessons'),
        findsOneWidget);
    expect(find.text('COMING NEXT'), findsOneWidget);
  });
}
