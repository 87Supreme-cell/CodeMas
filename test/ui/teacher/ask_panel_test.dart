import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/ai_teacher/grounding.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/ui/teacher/view_models/ask_viewmodel.dart';
import 'package:reading_good_code/ui/teacher/widgets/ask_panel.dart';

import '../../testing/fakes.dart';

Future<(List<CitationTarget>, List<String>)> _pump(
  WidgetTester tester,
  FakeAiTeacherRepository repository,
) async {
  final viewModel = AskViewModel(
    repository: repository,
    context: AskContext(
      lesson: sampleLesson,
      section: sampleLesson.sections[1],
      help: sampleTeacherNotes.helpFor('sample.code'),
    ),
  );
  addTearDown(viewModel.dispose);
  final cited = <CitationTarget>[];
  final opened = <String>[];
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: AskPanel(
          viewModel: viewModel,
          onCite: cited.add,
          onOpenSettings: () => opened.add('settings'),
        ),
      ),
    ),
  ));
  return (cited, opened);
}

Future<void> _ask(WidgetTester tester, String question) async {
  await tester.enterText(find.byKey(const ValueKey('ask-input')), question);
  await tester.tap(find.byKey(const ValueKey('ask-send')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the answer, a citation chip and the disclaimer',
      (tester) async {
    final (cited, _) = await _pump(tester, FakeAiTeacherRepository());
    expect(find.byKey(const ValueKey('ask-provider')), findsOneWidget);

    await _ask(tester, 'Why check first?');

    expect(find.text('Why check first?'), findsOneWidget);
    expect(find.text('Check for it first.'), findsOneWidget);
    expect(find.byKey(const ValueKey('ask-disclaimer')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cite-sample.code')));
    expect(cited.single.id, 'sample.code');
  });

  testWidgets('a Beyond paragraph gets its own labelled box', (tester) async {
    await _pump(
      tester,
      FakeAiTeacherRepository(reply: const [
        ReplyText('Yes.\n\nBeyond this lesson: Kotlin has this too.'),
      ]),
    );
    await _ask(tester, 'Others?');
    expect(find.byKey(const ValueKey('ask-beyond')), findsOneWidget);
    expect(find.text('Kotlin has this too.'), findsOneWidget);
  });

  testWidgets('an error shows in words', (tester) async {
    await _pump(
      tester,
      FakeAiTeacherRepository(reply: const [ReplyFailed(KeyRejected())]),
    );
    await _ask(tester, 'Why?');
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('ask-error')),
        matching: find.textContaining('rejected the key'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Stop appears while answering and ends the answer',
      (tester) async {
    final repository = FakeAiTeacherRepository()..holdReply = true;
    await _pump(tester, repository);
    await tester.enterText(find.byKey(const ValueKey('ask-input')), 'Why?');
    await tester.tap(find.byKey(const ValueKey('ask-send')));
    await tester.pump();
    await tester.pump();
    repository.held!.add(const ReplyText('Half'));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('ask-stop')));
    await tester.pump();
    expect(find.byKey(const ValueKey('ask-send')), findsOneWidget);
    expect(find.text('Half'), findsOneWidget);
    expect(find.text('(Stopped)'), findsOneWidget);
  });

  testWidgets('Stop stays while the 10th answer arrives; then the chat is full',
      (tester) async {
    final repository = FakeAiTeacherRepository()..holdReply = true;
    await _pump(tester, repository);
    for (var i = 1; i <= AskViewModel.maxQuestions; i++) {
      await tester.enterText(find.byKey(const ValueKey('ask-input')), 'Q$i');
      await tester.ensureVisible(find.byKey(const ValueKey('ask-send')));
      await tester.tap(find.byKey(const ValueKey('ask-send')));
      await tester.pump();
      await tester.pump();
      if (i < AskViewModel.maxQuestions) {
        repository.held!.add(const ReplyText('A'));
        await repository.held!.close();
        await tester.pumpAndSettle();
      }
    }
    repository.held!.add(const ReplyText('Last'));
    await tester.pump();

    expect(find.byKey(const ValueKey('ask-stop')), findsOneWidget);
    expect(find.byKey(const ValueKey('ask-start-over')), findsNothing);

    await tester.ensureVisible(find.byKey(const ValueKey('ask-stop')));
    await tester.tap(find.byKey(const ValueKey('ask-stop')));
    await tester.pump();
    expect(find.byKey(const ValueKey('ask-start-over')), findsOneWidget);
    expect(find.byKey(const ValueKey('ask-stop')), findsNothing);
  });

  testWidgets('without a provider it offers Settings instead', (tester) async {
    final (_, opened) =
        await _pump(tester, FakeAiTeacherRepository(provider: null));
    expect(find.byKey(const ValueKey('ask-input')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('ask-setup')));
    expect(opened, ['settings']);
  });
}
