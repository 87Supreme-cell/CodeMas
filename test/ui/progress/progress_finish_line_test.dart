import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/progress/view_models/progress_viewmodel.dart';
import 'package:reading_good_code/ui/progress/widgets/progress_screen.dart';

import '../../testing/app.dart';
import '../../testing/fakes.dart';
import '../../testing/reward_fakes.dart';
import '../../testing/tour_fakes.dart';

Future<ProgressViewModel> _loaded({
  CodeLanguage? language = CodeLanguage.dart,
  bool withProjects = true,
  bool lessonDone = false,
  bool toured = false,
}) async {
  final viewModel = ProgressViewModel(
    lessonRepository: FakeLessonRepository(),
    progressRepository: FakeProgressRepository()
      ..saved.addAll({if (lessonDone) 'sample': completedProgress('sample')}),
    projectRepository: withProjects ? FakeProjectRepository() : null,
    tourProgressRepository: withProjects
        ? FakeTourProgressRepository(records: {
            if (toured) 'sample-project': finishedTourRecord('sample-project'),
          })
        : null,
    language: language,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

/// [_loaded] waits on a real microtask turn, which fake async never gives.
Future<ProgressViewModel> _loadedIn(
  WidgetTester tester, {
  bool lessonDone = false,
  bool toured = false,
}) async =>
    (await tester.runAsync(
      () => _loaded(lessonDone: lessonDone, toured: toured),
    ))!;

Future<void> _pump(WidgetTester tester, ProgressViewModel viewModel) async {
  setScreenSize(tester, const Size(800, 2000));
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(ThemeChoice.fallback),
    home: ProgressScreen(viewModel: viewModel),
  ));
  await tester.pumpAndSettle();
}

void main() {
  test('counts the finish line in the chosen language', () async {
    final viewModel = await _loaded(lessonDone: true);

    expect(viewModel.finishLine!.stepsDone, 1);
    expect(viewModel.finishLine!.stepCount, 2);
  });

  test('the "All languages" filter leaves the finish line alone', () async {
    final viewModel = await _loaded(lessonDone: true);

    viewModel.setShowAll(true);

    expect(viewModel.finishLine!.stepCount, 2);
  });

  test('no finish line without a language or the project repositories',
      () async {
    expect((await _loaded(language: null)).finishLine, isNull);
    expect((await _loaded(withProjects: false)).finishLine, isNull);
  });

  testWidgets('shows the bar and all five badges, earned ones lit',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, await _loadedIn(tester, lessonDone: true));

    expect(find.text('1 of 2 steps to the finish'), findsOneWidget);
    expect(find.text('Badges'), findsOneWidget);
    for (final id in [
      'first-lesson',
      'halfway',
      'all-lessons',
      'tour-guide',
      'finished',
    ]) {
      expect(find.byKey(ValueKey('badge-$id')), findsOneWidget);
    }
    expect(
      tester.getSemantics(find.byKey(const ValueKey('badge-first-lesson'))),
      isSemantics(label: 'First lesson, earned'),
    );
    expect(
      find.text('Score at least half the points on every Extra credit tour.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('view-certificate')), findsNothing);
    semantics.dispose();
  });

  testWidgets('offers the certificate once finished', (tester) async {
    await _pump(
        tester, await _loadedIn(tester, lessonDone: true, toured: true));

    expect(find.text('2 of 2 steps to the finish'), findsOneWidget);
    expect(find.byKey(const ValueKey('view-certificate')), findsOneWidget);
  });
}
