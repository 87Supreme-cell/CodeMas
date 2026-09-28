import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/quiz.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/real_world_card.dart';
import '../../core/ui/settings_button.dart';
import '../view_models/quiz_viewmodel.dart';
import 'quiz_coaching_sheet.dart';

const double _choiceRadius = 16;

class QuizScreen extends StatelessWidget {
  const QuizScreen({required this.viewModel, super.key});

  final QuizViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Quiz'),
          actions: [
            _AskTeacherAction(viewModel: viewModel),
            const SettingsButton(),
          ],
        ),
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

/// The quiz's "Ask the teacher". It only coaches a question once it has
/// been answered, so it never gives the answer away.
class _AskTeacherAction extends StatelessWidget {
  const _AskTeacherAction({required this.viewModel});

  final QuizViewModel viewModel;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          if (!viewModel.hasTeacherNotes || viewModel.isFinished) {
            return const SizedBox.shrink();
          }
          final canAsk =
              viewModel.isAnswered && viewModel.currentCoaching.isNotEmpty;
          return IconButton(
            key: const ValueKey('ask-teacher-quiz'),
            tooltip: canAsk
                ? 'Ask the teacher'
                : 'Answer first, then ask the teacher',
            icon: const Icon(Icons.forum_outlined),
            onPressed:
                canAsk ? () => showQuizCoaching(context, viewModel) : null,
          );
        },
      );
}

class _QuestionView extends StatelessWidget {
  const _QuestionView({required this.viewModel});

  final QuizViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final quiz = viewModel.quiz!;
    final question = viewModel.currentQuestion!;
    final selected = viewModel.selectedChoiceId;
    final isLast = viewModel.questionIndex == quiz.questions.length - 1;
    final gotIt = selected != null && question.isCorrect(selected);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'QUESTION ${viewModel.questionIndex + 1} OF '
                '${quiz.questions.length}',
                style: textTheme.labelMedium?.copyWith(
                  color: palette.muted,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                question.prompt,
                style:
                    textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              for (final (index, choice) in question.choices.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _ChoiceButton(
                    choice: choice,
                    letter: String.fromCharCode('A'.codeUnitAt(0) + index),
                    state: _choiceState(question, choice, selected),
                    onPressed: selected == null
                        ? () => viewModel.selectChoice(choice.id)
                        : null,
                  ),
                ),
              if (selected != null) ...[
                const SizedBox(height: 8),
                Text(
                  gotIt ? 'Correct' : 'Not quite',
                  style: textTheme.titleMedium?.copyWith(
                    color: gotIt ? palette.correct : palette.incorrect,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  question.explanation,
                  style: textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
                if (question.realWorld case final example?) ...[
                  const SizedBox(height: 12),
                  RealWorldCard(
                    key: ValueKey('real-world-${question.id}'),
                    example: example,
                  ),
                ],
                if (viewModel.selectedCoaching case final coaching?) ...[
                  const SizedBox(height: 12),
                  TemptingNote(
                    coaching: coaching,
                    sectionTitle: viewModel.sectionTitle(coaching.reread),
                    onReread: () => rereadSection(
                        context, viewModel.lessonId, coaching.reread),
                  ),
                ],
              ],
            ],
          ),
        ),
        if (selected != null) ...[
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

  _ChoiceState _choiceState(
      Question question, Choice choice, String? selected) {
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
    required this.letter,
    required this.state,
    required this.onPressed,
  });

  final Choice choice;
  final String letter;
  final _ChoiceState state;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final (icon, color, label) = switch (state) {
      _ChoiceState.correct => (
          Icons.check_circle,
          palette.correct,
          'correct answer'
        ),
      _ChoiceState.wrong => (
          Icons.cancel,
          palette.incorrect,
          'your answer, incorrect'
        ),
      _ChoiceState.open || _ChoiceState.other => (null, null, null),
    };

    return Semantics(
      value: label,
      child: OutlinedButton(
        key: ValueKey('choice-${choice.id}'),
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.all(14),
          backgroundColor: palette.choiceBg,
          foregroundColor: palette.text,
          // Answered choices stay fully readable, not greyed out.
          disabledBackgroundColor: palette.choiceBg,
          disabledForegroundColor: palette.text,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_choiceRadius),
          ),
          side: BorderSide(
            color: color ?? palette.glassBorder,
            width: color == null ? 1 : 2,
          ),
          textStyle: const TextStyle(fontSize: 15),
        ),
        child: Row(
          children: [
            _LetterBadge(letter: letter),
            const SizedBox(width: 12),
            Expanded(child: Text(choice.text)),
            if (icon != null) Icon(icon, color: color),
          ],
        ),
      ),
    );
  }
}

class _LetterBadge extends StatelessWidget {
  const _LetterBadge({required this.letter});

  final String letter;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ExcludeSemantics(
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: palette.glassBorder),
        ),
        child: Text(
          letter,
          style: TextStyle(
            color: palette.muted,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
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
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final quiz = viewModel.quiz!;
    final saveFailed = viewModel.submit.error;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: GlassPanel(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                viewModel.passed ? Icons.emoji_events_outlined : Icons.refresh,
                size: 40,
                color: palette.accent,
              ),
              const SizedBox(height: 12),
              Text(
                '${viewModel.score} of ${quiz.questions.length} correct',
                key: const ValueKey('quiz-score'),
                style: textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                viewModel.passed
                    ? 'Passed. Nice work.'
                    : 'You need ${quiz.passMark} to pass. Review the lesson '
                        'and try again.',
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(color: palette.muted),
              ),
              if (saveFailed) ...[
                const SizedBox(height: 8),
                Text(
                  "Your result couldn't be saved.",
                  style: TextStyle(color: palette.incorrect),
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
      ),
    );
  }
}
