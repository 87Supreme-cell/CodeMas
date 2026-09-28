import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/ui/splash/splash_view.dart';

import '../testing/app.dart';
import '../testing/fakes.dart';

const _splash = ValueKey('splash');

void main() {
  testWidgets('the splash stays up for its minimum, then fades out',
      (tester) async {
    await tester.pumpWidget(testApp(minSplash: minSplashDuration));
    await tester.pump();
    expect(find.byKey(_splash), findsOneWidget);
    expect(find.text('CodeMas'), findsWidgets);

    await tester.pump(minSplashDuration - const Duration(milliseconds: 100));
    expect(find.byKey(_splash), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(splashFadeDuration);
    await tester.pumpAndSettle();

    expect(find.byKey(_splash), findsNothing);
    expect(find.text('What do you want to learn?'), findsOneWidget);
  });

  testWidgets(
      'the splash still fades out when the session outlasts the minimum',
      (tester) async {
    await tester.pumpWidget(testApp(
      minSplash: minSplashDuration,
      session: FakeSessionRepository(
        loadDelay: minSplashDuration + const Duration(milliseconds: 100),
      ),
    ));
    await tester.pump();
    expect(find.byKey(_splash), findsOneWidget);

    // minSplash elapses first; the session is still loading.
    await tester.pump(minSplashDuration);
    expect(find.byKey(_splash), findsOneWidget);

    // The session finishes loading after minSplash; the router app mounts
    // for the first time with the splash still fully opaque.
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(_splash), findsOneWidget);

    await tester.pump(splashFadeDuration);
    await tester.pumpAndSettle();

    expect(find.byKey(_splash), findsNothing);
    expect(find.text('What do you want to learn?'), findsOneWidget);
  });

  testWidgets('a deep link still lands on its page after the splash',
      (tester) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue =
        '/learn/lesson/sample';
    addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(testApp(
      minSplash: minSplashDuration,
      session: FakeSessionRepository(language: CodeLanguage.dart),
    ));
    await tester.pump(minSplashDuration);
    await tester.pump(splashFadeDuration);
    await tester.pumpAndSettle();

    expect(find.byKey(_splash), findsNothing);
    expect(find.byKey(const ValueKey('reveal-sample.code')), findsOneWidget);
  });
}
