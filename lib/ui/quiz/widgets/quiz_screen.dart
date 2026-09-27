import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/quiz.dart';
import '../../core/ui/load_state_view.dart';
import '../view_models/quiz_viewmodel.dart';

class QuizScreen extends StatelessWidget {
  const QuizScreen({required this.viewModel, super.key});

  final QuizViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          builder: (context) => ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => viewModel.isFinished
                ? _QuizResult(viewModel: viewModel)
                : _QuestionView(viewModel: viewModel),
          ),
        ),
      );
}

class _QuestionView extends StatelessWidget {
  const _QuestionView({required this.viewModel});

  final QuizViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quiz = viewModel.quiz!;
    final question = viewModel.currentQuestion!;
    final selected = viewModel.selectedChoiceId;
    final isLast = viewModel.questionIndex == quiz.questions.length - 1;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Question ${viewModel.questionIndex + 1} of ${quiz.questions.length}',
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        Text(question.prompt, style: theme.textTheme.titleLarge),
        const SizedBox(height: 16),
        for (final choice in question.choices)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ChoiceButton(
              choice: choice,
              state: _choiceState(question, choice, selected),
              onPressed: selected == null
                  ? () => viewModel.selectChoice(choice.id)
                  : null,
            ),
          ),
        if (selected != null) ...[
          const SizedBox(height: 8),
          Text(
            question.isCorrect(selected) ? 'Correct' : 'Not quite',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(question.explanation, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('next-question'),
            onPressed: viewModel.next,
            child: Text(isLast ? 'See results' : 'Next question'),
          ),
        ],
      ],
    );
  }

  _ChoiceState _choiceState(Question question, Choice choice, String? selected) {
    if (selected == null) return _ChoiceState.open;
    if (question.isCorrect(choice.id)) return _ChoiceState.correct;
    if (choice.id == selected) return _ChoiceState.wrong;
    return _ChoiceState.other;
  }
}

enum _ChoiceState { open, correct, wrong, other }

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    required this.choice,
    required this.state,
    required this.onPressed,
  });

  final Choice choice;
  final _ChoiceState state;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (icon, color, label) = switch (state) {
      _ChoiceState.correct => (Icons.check_circle, colors.primary, 'correct answer'),
      _ChoiceState.wrong => (Icons.cancel, colors.error, 'your answer, incorrect'),
      _ChoiceState.open || _ChoiceState.other => (null, null, null),
    };

    return Semantics(
      value: label,
      child: OutlinedButton(
        key: ValueKey('choice-${choice.id}'),
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.all(16),
          side: color == null ? null : BorderSide(color: color, width: 2),
        ),
        child: Row(
          children: [
            Expanded(child: Text(choice.text)),
            if (icon != null) Icon(icon, color: color),
          ],
        ),
      ),
    );
  }
}

class _QuizResult extends StatelessWidget {
  const _QuizResult({required this.viewModel});

  final QuizViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quiz = viewModel.quiz!;
    final saveFailed = viewModel.submit.error;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${viewModel.score} of ${quiz.questions.length} correct',
              key: const ValueKey('quiz-score'),
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              viewModel.passed
                  ? 'Passed. Nice work.'
                  : 'You need ${quiz.passMark} to pass. Review the lesson and try again.',
              textAlign: TextAlign.center,
            ),
            if (saveFailed) ...[
              const SizedBox(height: 8),
              Text(
                "Your result couldn't be saved.",
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: viewModel.restart,
              child: const Text('Try again'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Back to lesson'),
            ),
          ],
        ),
      ),
    );
  }
}
