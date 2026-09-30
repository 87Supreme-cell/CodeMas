import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/ai_teacher/grounding.dart';
import 'package:reading_good_code/domain/ai_teacher/tour_grounding.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/ui/teacher/view_models/ask_viewmodel.dart';

import '../../testing/fakes.dart';
import '../../testing/project_fixture.dart';
import '../../testing/tour_fakes.dart';

final _context = AskContext(
  lesson: sampleLesson,
  section: sampleLesson.sections[1],
  help: sampleTeacherNotes.helpFor('sample.code'),
);

AskViewModel _viewModel(FakeAiTeacherRepository repository) {
  final viewModel = AskViewModel(repository: repository, context: _context);
  addTearDown(viewModel.dispose);
  return viewModel;
}

void main() {
  test('answers a question and parses its citations', () async {
    final viewModel = _viewModel(FakeAiTeacherRepository());
    await viewModel.ask('  Why check first?  ');
    await pumpEventQueue();

    final exchange = viewModel.exchanges.single;
    expect(exchange.question, 'Why check first?');
    expect(exchange.answer, 'Check for it first [[sample.code]].');
    expect(exchange.finished, isTrue);
    expect(viewModel.isAnswering, isFalse);
    expect(viewModel.parsed(exchange).citations.single.id, 'sample.code');
  });

  test('sends earlier questions and answers with the next one', () async {
    final repository = FakeAiTeacherRepository();
    final viewModel = _viewModel(repository);
    await viewModel.ask('One');
    await pumpEventQueue();
    await viewModel.ask('Two');
    await pumpEventQueue();

    expect(repository.asked.last.map((t) => (t.role, t.text)), [
      (ChatRole.user, 'One'),
      (ChatRole.assistant, 'Check for it first [[sample.code]].'),
      (ChatRole.user, 'Two'),
    ]);
  });

  test('a failed reply keeps its error and is left out of the history',
      () async {
    final repository =
        FakeAiTeacherRepository(reply: const [ReplyFailed(KeyRejected())]);
    final viewModel = _viewModel(repository);
    await viewModel.ask('One');
    await pumpEventQueue();
    expect(viewModel.exchanges.single.error, isA<KeyRejected>());

    repository.reply = const [ReplyText('ok')];
    await viewModel.ask('Two');
    await pumpEventQueue();
    expect(repository.asked.last.map((t) => t.text), ['Two']);
  });

  test('Stop keeps the partial answer and ends answering', () async {
    final repository = FakeAiTeacherRepository()..holdReply = true;
    final viewModel = _viewModel(repository);
    await viewModel.ask('One');
    repository.held!.add(const ReplyText('Half'));
    await pumpEventQueue();
    expect(viewModel.isAnswering, isTrue);

    viewModel.stop();
    expect(viewModel.isAnswering, isFalse);
    expect(viewModel.exchanges.single.answer, 'Half');
    expect(viewModel.exchanges.single.stopped, isTrue);
  });

  test('ignores blank questions and questions while answering', () async {
    final repository = FakeAiTeacherRepository()..holdReply = true;
    final viewModel = _viewModel(repository);
    await viewModel.ask('   ');
    expect(viewModel.exchanges, isEmpty);
    await viewModel.ask('One');
    await viewModel.ask('Two');
    expect(viewModel.exchanges, hasLength(1));
  });

  test('is full after ten questions; Start over clears it', () async {
    final viewModel = _viewModel(FakeAiTeacherRepository());
    for (var i = 0; i < AskViewModel.maxQuestions; i++) {
      await viewModel.ask('Q$i');
      await pumpEventQueue();
    }
    expect(viewModel.isFull, isTrue);
    expect(viewModel.canAsk, isFalse);
    viewModel.startOver();
    expect(viewModel.exchanges, isEmpty);
    expect(viewModel.canAsk, isTrue);
  });

  test('is not set up without an active provider', () {
    final viewModel = _viewModel(FakeAiTeacherRepository(provider: null));
    expect(viewModel.isSetUp, isFalse);
    expect(viewModel.canAsk, isFalse);
  });

  test('Stop while grounding, then asking again, sends only the new question',
      () async {
    final repository = FakeAiTeacherRepository()..holdGround = Completer();
    final viewModel = _viewModel(repository);
    final first = viewModel.ask('One');
    viewModel.stop();
    final second = viewModel.ask('Two');
    repository.holdGround!.complete();
    await first;
    await second;
    await pumpEventQueue();

    expect(repository.asked, hasLength(1));
    expect(repository.asked.single.map((t) => t.text), ['Two']);
    expect(viewModel.exchanges.map((e) => e.question), ['One', 'Two']);
    expect(viewModel.exchanges.first.stopped, isTrue);
    expect(
        viewModel.exchanges.last.answer, 'Check for it first [[sample.code]].');
    expect(viewModel.exchanges.last.finished, isTrue);
    expect(viewModel.isAnswering, isFalse);
  });

  test('grounding that throws becomes an error and ends answering', () async {
    final repository = FakeAiTeacherRepository()
      ..groundError = StateError('boom');
    final viewModel = _viewModel(repository);
    await viewModel.ask('One');
    await pumpEventQueue();

    expect(viewModel.exchanges.single.error, isA<BadResponse>());
    expect(viewModel.exchanges.single.finished, isTrue);
    expect(viewModel.isAnswering, isFalse);
    expect(repository.asked, isEmpty);
  });

  test('a limited gate spends a use per question and locks at zero', () async {
    final gate = FakeHelpGate(usesLeft: 1);
    final viewModel = AskViewModel(
      repository: FakeAiTeacherRepository(),
      context: _context,
      gate: gate,
    );
    addTearDown(viewModel.dispose);

    await viewModel.ask('One');
    await pumpEventQueue();
    await viewModel.ask('Two');
    await pumpEventQueue();

    expect(gate.spent, 1);
    expect(viewModel.isLocked, isTrue);
    expect(viewModel.canAsk, isFalse);
    expect(viewModel.exchanges, hasLength(1));
  });

  test('forTour grounds questions in the tour stop', () async {
    final repository = FakeAiTeacherRepository();
    final viewModel = AskViewModel.forTour(
      repository: repository,
      context: TourAskContext(
        project: sampleProject,
        stop: sampleProject.tour[1],
        fileText: sampleGreetPy,
      ),
    );
    addTearDown(viewModel.dispose);

    await viewModel.ask('Why?');
    await pumpEventQueue();

    expect(repository.groundedTours.single.stop.id, 'sample-project.greet');
    expect(repository.grounded, isEmpty);
  });
}
