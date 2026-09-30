import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/ui/home/view_models/home_viewmodel.dart';

import '../../testing/app.dart';
import '../../testing/fakes.dart';
import '../../testing/tour_fakes.dart';

Future<HomeViewModel> _loaded({CodeLanguage? focus = CodeLanguage.dart}) async {
  final viewModel = HomeViewModel(
    languageRepository: FakeLanguageRepository(),
    lessonRepository: FakeLessonRepository(),
    progressRepository: FakeProgressRepository(),
    sessionRepository: FakeSessionRepository(),
    projectRepository: FakeProjectRepository(),
    tourProgressRepository: FakeTourProgressRepository(),
    focus: focus,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  test('counts the finish line in the chosen language', () async {
    final viewModel = await _loaded();

    expect(viewModel.finishLine!.stepCount, 2);
    expect(viewModel.finishLine!.stepsDone, 0);
  });

  test('no finish line before a language is chosen', () async {
    expect((await _loaded(focus: null)).finishLine, isNull);
  });

  testWidgets('the landing page shows the bar once a language is chosen',
      (tester) async {
    await tester.pumpWidget(testApp(
      session: FakeSessionRepository(language: CodeLanguage.dart),
    ));
    await tester.pumpAndSettle();

    final bar = find.byKey(const ValueKey('home-finish-line'));
    await tester.scrollUntilVisible(bar, 100,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('0 of 2 steps to the finish'), findsOneWidget);
  });

  testWidgets('and not before', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('home-finish-line'), skipOffstage: false),
      findsNothing,
    );
  });
}
