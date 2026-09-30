import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/help_budget.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/domain/models/tour_score.dart';
import 'package:reading_good_code/ui/extra_credit/view_models/tour_viewmodel.dart';

import '../../testing/fakes.dart';
import '../../testing/tour_fakes.dart';

final _t0 = DateTime.utc(2026, 9, 29, 12);

const _id = 'sample-project';

Future<TourViewModel> _loaded({
  FakeProjectRepository? projects,
  FakeTourProgressRepository? tours,
  FakeAiTeacherRepository? ai,
  DateTime Function()? clock,
}) async {
  final viewModel = TourViewModel(
    projectId: _id,
    projectRepository: projects ?? FakeProjectRepository(),
    tourProgressRepository: tours ?? FakeTourProgressRepository(),
    aiTeacherRepository: ai,
    clock: clock ?? () => _t0,
  );
  addTearDown(viewModel.dispose);
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

FakeTourProgressRepository _toursWith(TourRecord record) =>
    FakeTourProgressRepository(records: {_id: record});

const _three = StopAnswer(isRight: true, points: 3, choiceId: 'b');

void main() {
  test('a first visit starts at stop 1 with a full budget, and saves it',
      () async {
    final tours = FakeTourProgressRepository();
    final viewModel = await _loaded(tours: tours);

    expect(viewModel.positionText, 'Stop 1 of 6');
    expect(viewModel.scoreText, 'Score 0 / 9');
    expect(viewModel.usesLeft, 3);
    expect(viewModel.refillIn, isNull);
    expect(tours.records[_id]!.attempt!.stopIndex, 0);
    expect(tours.records[_id]!.budget!.usesAt(_t0), HelpBudget.maxUses);
  });

  test("shows the stop's lines with up to 3 lines around them", () async {
    final viewModel = await _loaded();

    expect(viewModel.window.firstLine, 1);
    expect(viewModel.window.lines, hasLength(3));
    expect(viewModel.window.highlight, const LineRange(1, 1));

    await viewModel.goToStop('sample-project.loop');

    expect(viewModel.window.lines.first, 'from greet import greet');
    expect(viewModel.window.highlight, const LineRange(3, 4));
  });

  test('resumes where the learner left off, score included', () async {
    final viewModel = await _loaded(
      tours: _toursWith(TourRecord(
        projectId: _id,
        attempt: const TourAttempt(stopIndex: 3)
            .withAnswer('sample-project.greet', _three),
      )),
    );

    expect(viewModel.index, 3);
    expect(viewModel.score, 3);
  });

  test('a saved position past the end starts again at stop 1', () async {
    final viewModel = await _loaded(
      tours: _toursWith(const TourRecord(
        projectId: _id,
        attempt: TourAttempt(stopIndex: 42),
      )),
    );

    expect(viewModel.index, 0);
  });

  test('Next and Back move and save the position', () async {
    final tours = FakeTourProgressRepository();
    final viewModel = await _loaded(tours: tours);

    await viewModel.next();
    expect(viewModel.positionText, 'Stop 2 of 6');
    expect(tours.records[_id]!.attempt!.stopIndex, 1);

    await viewModel.back();
    await viewModel.back();
    expect(viewModel.index, 0);
  });

  test('right first time scores 3; a second pick changes nothing', () async {
    final viewModel = await _loaded();
    await viewModel.next();

    await viewModel.choose('b');
    await viewModel.choose('a');

    expect(viewModel.answerFor(viewModel.stop)!.points, 3);
    expect(viewModel.answerFor(viewModel.stop)!.choiceId, 'b');
    expect(viewModel.scoreText, 'Score 3 / 9');
  });

  test('a wrong answer scores 0 and opens the stop', () async {
    final viewModel = await _loaded();
    await viewModel.next();

    await viewModel.choose('a');

    expect(viewModel.answerFor(viewModel.stop)!.points, 0);
    expect(viewModel.isOpen(viewModel.stop), isTrue);
  });

  test('each help use before answering costs a point', () async {
    final viewModel = await _loaded();
    await viewModel.next();

    expect(viewModel.spendHelp('sample-project.greet'), isTrue);
    await viewModel.choose('b');

    expect(viewModel.answerFor(viewModel.stop)!.points, 2);
    expect(viewModel.usesLeft, 2);
    expect(viewModel.refillIn, HelpBudget.refillEvery);
  });

  test('help is free on read stops and after answering', () async {
    final viewModel = await _loaded();

    expect(viewModel.isHelpLimited('sample-project.intro'), isFalse);
    expect(viewModel.spendHelp('sample-project.intro'), isTrue);
    await viewModel.next();
    await viewModel.choose('b');
    expect(viewModel.spendHelp('sample-project.greet'), isTrue);

    expect(viewModel.usesLeft, 3);
  });

  test('the budget locks at zero and gives one back after 10 minutes',
      () async {
    var now = _t0;
    final viewModel = await _loaded(clock: () => now);
    await viewModel.next();
    final gate = viewModel.gateFor(viewModel.stop);

    for (var i = 0; i < 3; i++) {
      expect(gate.trySpend(), isTrue);
    }
    expect(gate.trySpend(), isFalse);
    expect(gate.isLocked, isTrue);
    expect(gate.refillIn, const Duration(minutes: 10));

    now = _t0.add(const Duration(minutes: 10));

    expect(gate.usesLeft, 1);
    expect(gate.isLocked, isFalse);
  });

  test('a run stop scores once revealed and marked', () async {
    final viewModel = await _loaded();
    await viewModel.goToStop('sample-project.output');

    await viewModel.markRun(gotIt: true);
    expect(viewModel.answerFor(viewModel.stop), isNull);

    await viewModel.reveal();
    expect(viewModel.isRevealed(viewModel.stop), isTrue);
    expect(viewModel.isHelpLimited('sample-project.output'), isFalse);

    await viewModel.markRun(gotIt: true);
    expect(viewModel.answerFor(viewModel.stop)!.points, 3);
  });

  test('finishing keeps a higher earlier best and marks the project done',
      () async {
    final tours = _toursWith(TourRecord(
      projectId: _id,
      bestScore: 8,
      isFinished: true,
      attempt: const TourAttempt(stopIndex: 5)
          .withAnswer('sample-project.greet', _three),
    ));
    final viewModel = await _loaded(tours: tours);

    await viewModel.next();

    expect(viewModel.isAtEnd, isTrue);
    expect(viewModel.finalScore, 3);
    expect(viewModel.isNewBest, isFalse);
    expect(viewModel.bestScore, 8);
    expect(tours.records[_id]!.isFinished, isTrue);
    expect(tours.records[_id]!.attempt, isNull);
  });

  test('a first finish is a new best', () async {
    final tours = FakeTourProgressRepository();
    final viewModel = await _loaded(tours: tours);
    await viewModel.next();
    await viewModel.choose('b');

    await viewModel.finish();

    expect(viewModel.isNewBest, isTrue);
    expect(tours.records[_id]!.bestScore, 3);
  });

  test('a retake starts a fresh score and a full budget', () async {
    final viewModel = await _loaded();
    await viewModel.next();
    viewModel.spendHelp('sample-project.greet');
    await viewModel.choose('b');
    await viewModel.finish();

    await viewModel.retake();

    expect(viewModel.isAtEnd, isFalse);
    expect(viewModel.index, 0);
    expect(viewModel.score, 0);
    expect(viewModel.usesLeft, 3);
    expect(viewModel.bestScore, 2);
  });

  test('a citation jumps to its stop; an unknown id does nothing', () async {
    final viewModel = await _loaded();

    await viewModel.goToStop('sample-project.loop');
    await viewModel.goToStop('sample-project.nope');

    expect(viewModel.positionText, 'Stop 3 of 6');
  });

  test("files that can't be fetched make the load an error", () async {
    final viewModel =
        await _loaded(projects: FakeProjectRepository()..failFiles = true);

    expect(viewModel.load.error, isTrue);
  });

  test('askFor: none without an AI teacher; the tour context otherwise',
      () async {
    final plain = await _loaded();
    expect(plain.askFor(plain.stop), isNull);

    final ai = FakeAiTeacherRepository();
    final viewModel = await _loaded(ai: ai);
    await viewModel.next();
    final ask = viewModel.askFor(viewModel.stop)!();
    addTearDown(ask.dispose);

    await ask.ask('Why?');
    await pumpEventQueue();

    expect(ai.groundedTours.single.answered, isFalse);
    expect(ai.groundedTours.single.stop.id, 'sample-project.greet');
    expect(viewModel.usesLeft, 2);
  });

  test('a failed save does not crash and keeps the answer in memory', () async {
    final tours = FakeTourProgressRepository()..failSaves = true;
    final viewModel = await _loaded(tours: tours);
    await viewModel.next();

    await viewModel.choose('b');

    expect(viewModel.answerFor(viewModel.stop)!.points, 3);
  });

  test('resumes a partially spent budget and lets it refill', () async {
    final since = _t0;
    final tours = _toursWith(TourRecord(
      projectId: _id,
      attempt: const TourAttempt(),
      budget: HelpBudget(uses: 0, since: since),
    ));
    final viewModel = await _loaded(
      tours: tours,
      clock: () => since.add(const Duration(minutes: 20)),
    );

    expect(viewModel.usesLeft, 2);
  });

  test('help used on a stop is restored on resume and lowers its score',
      () async {
    final viewModel = await _loaded(
      tours: _toursWith(const TourRecord(
        projectId: _id,
        attempt: TourAttempt(
          stopIndex: 1,
          helpUsed: {'sample-project.greet': 1},
        ),
      )),
    );

    await viewModel.choose('b');

    expect(viewModel.answerFor(viewModel.stop)!.points, 2);
  });

  test('"Not quite" on a run stop scores 0', () async {
    final viewModel = await _loaded();
    await viewModel.goToStop('sample-project.output');
    await viewModel.reveal();

    await viewModel.markRun(gotIt: false);

    expect(viewModel.answerFor(viewModel.stop)!.points, 0);
  });

  test('help used on a run stop is deducted from "I got it"', () async {
    final viewModel = await _loaded();
    await viewModel.goToStop('sample-project.output');
    expect(viewModel.spendHelp('sample-project.output'), isTrue);
    await viewModel.reveal();

    await viewModel.markRun(gotIt: true);

    expect(viewModel.answerFor(viewModel.stop)!.points, 2);
  });

  test('disposing while the files are still loading does not throw', () async {
    final projects = FakeProjectRepository()..holdFiles = Completer<void>();
    final viewModel = TourViewModel(
      projectId: _id,
      projectRepository: projects,
      tourProgressRepository: FakeTourProgressRepository(),
      clock: () => _t0,
    );
    await pumpEventQueue();

    viewModel.dispose();
    projects.holdFiles!.complete();
    await pumpEventQueue();
  });

  test('a double finish keeps the first isNewBest result', () async {
    final viewModel = await _loaded();
    await viewModel.next();
    await viewModel.choose('b');
    await viewModel.finish();

    await viewModel.finish();

    expect(viewModel.isNewBest, isTrue);
    expect(viewModel.finalScore, 3);
  });

  test(
      'back at the end view does nothing, and does not resurrect the '
      'attempt', () async {
    final tours = FakeTourProgressRepository();
    final viewModel = await _loaded(tours: tours);
    await viewModel.next();
    await viewModel.finish();

    await viewModel.back();

    expect(viewModel.isAtEnd, isTrue);
    expect(viewModel.index, 1);
    expect(tours.records[_id]!.attempt, isNull);
  });

  test(
      'help cannot be spent once the tour has ended, even on a stop left '
      'unanswered', () async {
    final tours = FakeTourProgressRepository();
    final viewModel = await _loaded(tours: tours);
    await viewModel.finish();

    final spent = viewModel.spendHelp('sample-project.greet');

    expect(spent, isFalse);
    expect(viewModel.usesLeft, 3);
    expect(tours.records[_id]!.attempt, isNull);
  });
}
