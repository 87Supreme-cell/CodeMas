import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/domain/models/help_budget.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/domain/models/tour_score.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/extra_credit/view_models/tour_viewmodel.dart';
import 'package:reading_good_code/ui/extra_credit/widgets/tour_screen.dart';
import 'package:reading_good_code/ui/teacher/widgets/code_lines_view.dart';

import '../../testing/app.dart';
import '../../testing/fakes.dart';
import '../../testing/tour_fakes.dart';

const _id = 'sample-project';

late DateTime _now;

Future<void> _pumpTour(
  WidgetTester tester, {
  FakeProjectRepository? projects,
  FakeTourProgressRepository? tours,
  FakeAiTeacherRepository? ai,
}) async {
  setScreenSize(tester, const Size(800, 1600));
  final viewModel = TourViewModel(
    projectId: _id,
    projectRepository: projects ?? FakeProjectRepository(),
    tourProgressRepository: tours ?? FakeTourProgressRepository(),
    aiTeacherRepository: ai,
    clock: () => _now,
  );
  addTearDown(viewModel.dispose);
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(ThemeChoice.fallback),
    home: TourScreen(viewModel: viewModel),
  ));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

FakeTourProgressRepository _atStop(
  int index, {
  HelpBudget? budget,
  Map<String, StopAnswer> answers = const {},
}) =>
    FakeTourProgressRepository(records: {
      _id: TourRecord(
        projectId: _id,
        attempt: TourAttempt(stopIndex: index, answers: answers),
        budget: budget,
      ),
    });

void main() {
  setUp(() => _now = DateTime.utc(2026, 9, 29, 12));

  testWidgets('shows one stop at a time with its lines highlighted',
      (tester) async {
    await _pumpTour(tester);

    expect(find.text('Stop 1 of 6'), findsOneWidget);
    expect(find.text('Score 0 / 9'), findsOneWidget);
    expect(find.text('Meet greet'), findsOneWidget);
    final code =
        tester.widget<CodeLinesView>(find.byKey(const ValueKey('tour-code')));
    expect(code.highlight, const LineRange(1, 1));
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const ValueKey('tour-back')))
          .onPressed,
      isNull,
    );

    await _tap(tester, 'tour-next');

    expect(find.text('Stop 2 of 6'), findsOneWidget);
  });

  testWidgets('a right answer shows Right, its why and the points',
      (tester) async {
    await _pumpTour(tester, tours: _atStop(1));

    await _tap(tester, 'choice-b');

    expect(find.text('Right'), findsOneWidget);
    expect(find.text('The f-string puts the name between Hello and the !.'),
        findsOneWidget);
    expect(find.text('+3 points'), findsOneWidget);
    expect(find.text('Score 3 / 9'), findsOneWidget);
  });

  testWidgets('a wrong answer shows Not quite and the right answer',
      (tester) async {
    await _pumpTour(tester, tours: _atStop(1));

    await _tap(tester, 'choice-a');

    expect(find.text('Not quite'), findsOneWidget);
    expect(find.textContaining('The answer: "Hello, Ada!"'), findsOneWidget);
    expect(find.text('+0 points'), findsOneWidget);
  });

  testWidgets('a hint before answering costs a point', (tester) async {
    await _pumpTour(tester, tours: _atStop(1));

    await _tap(tester, 'tour-ask');
    expect(find.textContaining('Help left: 3 of 3'), findsOneWidget);
    await _tap(tester, 'show-hint');
    await _tap(tester, 'close-help');
    await _tap(tester, 'choice-b');

    expect(find.text('+2 points'), findsOneWidget);
    expect(find.text('Score 2 / 9'), findsOneWidget);
  });

  testWidgets('a spent budget locks help and counts down to the refill',
      (tester) async {
    await _pumpTour(
      tester,
      tours: _atStop(
        1,
        budget: HelpBudget(
          uses: 0,
          since: _now.subtract(const Duration(minutes: 2, seconds: 18)),
        ),
      ),
    );

    await _tap(tester, 'tour-ask');

    expect(find.text('Help refills in 7:42'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const ValueKey('show-hint')))
          .onPressed,
      isNull,
    );

    _now = _now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Help refills in 7:41'), findsOneWidget);

    _now = _now.add(const Duration(minutes: 8));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Help left: 1 of 3'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const ValueKey('show-hint')))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('a run stop: predict, reveal the recorded run, then mark it',
      (tester) async {
    await _pumpTour(tester, tours: _atStop(3));

    await tester.enterText(
        find.byKey(const ValueKey('run-prediction')), 'Hello twice');
    await _tap(tester, 'run-reveal');

    expect(find.text('Recorded run'), findsOneWidget);
    expect(find.text('Hello, Ada!\nHello, Grace!\n'), findsOneWidget);

    await _tap(tester, 'run-got-it');

    expect(find.text('You got it · +3 points'), findsOneWidget);
  });

  testWidgets('a citation in an AI answer jumps to that stop', (tester) async {
    final ai = FakeAiTeacherRepository(
      reply: const [ReplyText('See the loop [[sample-project.loop]].')],
    );
    await _pumpTour(tester, tours: _atStop(1), ai: ai);

    await _tap(tester, 'tour-ask');
    await tester.enterText(find.byKey(const ValueKey('ask-input')), 'Why?');
    await _tap(tester, 'ask-send');
    await _tap(tester, 'cite-sample-project.loop');

    expect(find.byKey(const ValueKey('help-sheet')), findsNothing);
    expect(find.text('Stop 3 of 6'), findsOneWidget);
  });

  testWidgets('the last stop finishes the tour; a retake starts over',
      (tester) async {
    await _pumpTour(
      tester,
      tours: _atStop(5, answers: const {
        'sample-project.greet': StopAnswer(isRight: true, points: 3),
      }),
    );
    expect(find.text('Finish'), findsOneWidget);

    await _tap(tester, 'tour-next');

    expect(find.text('Tour finished'), findsOneWidget);
    expect(find.text('Score 3 / 9'), findsOneWidget);
    expect(find.text('A new best score!'), findsOneWidget);

    await _tap(tester, 'tour-retake');

    expect(find.text('Stop 1 of 6'), findsOneWidget);
    expect(find.text('Score 0 / 9'), findsOneWidget);
  });

  testWidgets("says when the project can't load, and Retry loads it",
      (tester) async {
    final projects = FakeProjectRepository()..failFiles = true;
    await _pumpTour(tester, projects: projects);

    expect(find.text("Couldn't load this project. Check your connection."),
        findsOneWidget);

    projects.failFiles = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Stop 1 of 6'), findsOneWidget);
  });
}
