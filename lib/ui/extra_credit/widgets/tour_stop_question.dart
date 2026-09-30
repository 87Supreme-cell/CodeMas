import 'package:flutter/material.dart';

import '../../../domain/models/project.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../teacher/widgets/code_lines_view.dart';
import '../view_models/tour_viewmodel.dart';

const double _choiceRadius = 12;

String _pointsText(int points) => points == 1 ? '+1 point' : '+$points points';

/// A predict stop's choices; once one is picked, Right or Not quite with
/// the why. Only the first pick counts.
class PredictCard extends StatelessWidget {
  const PredictCard({required this.viewModel, super.key});

  final TourViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final stop = viewModel.stop;
    final question = stop.question!;
    final answer = viewModel.answerFor(stop);
    final picked =
        answer == null ? null : question.choice(answer.choiceId ?? '');
    return GlassPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(question.prompt, style: textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final choice in question.choices)
            _ChoiceTile(
              choice: choice,
              isRight: question.isCorrect(choice.id),
              isPicked: answer?.choiceId == choice.id,
              isAnswered: answer != null,
              onTap: () => viewModel.choose(choice.id),
            ),
          if (answer != null) ...[
            const SizedBox(height: 8),
            Text(
              answer.isRight ? 'Right' : 'Not quite',
              key: const ValueKey('predict-verdict'),
              style: textTheme.titleMedium?.copyWith(
                color: answer.isRight ? palette.correct : palette.incorrect,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (picked != null)
              Text(picked.why, key: const ValueKey('predict-why')),
            if (!answer.isRight)
              Text(
                'The answer: ${question.correctChoice.text}. '
                '${question.correctChoice.why}',
                key: const ValueKey('predict-answer'),
              ),
            const SizedBox(height: 4),
            Text(
              _pointsText(answer.points),
              key: const ValueKey('stop-points'),
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.choice,
    required this.isRight,
    required this.isPicked,
    required this.isAnswered,
    required this.onTap,
  });

  final TourChoice choice;
  final bool isRight;
  final bool isPicked;
  final bool isAnswered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final Color? mark = !isAnswered
        ? null
        : isRight
            ? palette.correct
            : isPicked
                ? palette.incorrect
                : null;
    final shape = BorderRadius.circular(_choiceRadius);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: palette.choiceBg,
        shape: RoundedRectangleBorder(
          borderRadius: shape,
          side: BorderSide(
            color: mark ?? palette.glassBorder,
            width: mark == null ? 1 : 2,
          ),
        ),
        child: InkWell(
          key: ValueKey('choice-${choice.id}'),
          borderRadius: shape,
          onTap: isAnswered ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(child: Text(choice.text)),
                if (isAnswered && isRight)
                  Icon(Icons.check_circle, color: palette.correct),
                if (isAnswered && isPicked && !isRight)
                  Icon(Icons.cancel, color: palette.incorrect),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A run stop: the learner's prediction, Reveal, the recorded run, then
/// "I got it" or "Not quite".
class RunCard extends StatefulWidget {
  const RunCard({required this.viewModel, super.key});

  final TourViewModel viewModel;

  @override
  State<RunCard> createState() => _RunCardState();
}

class _RunCardState extends State<RunCard> {
  late final TextEditingController _prediction = TextEditingController(
    text: widget.viewModel.predictionFor(widget.viewModel.stop),
  );

  @override
  void dispose() {
    _prediction.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final viewModel = widget.viewModel;
    final stop = viewModel.stop;
    final run = stop.run!;
    final isRevealed = viewModel.isRevealed(stop);
    final answer = viewModel.answerFor(stop);
    return GlassPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(run.prompt, style: textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('run-prediction'),
            controller: _prediction,
            enabled: !isRevealed,
            minLines: 2,
            maxLines: 6,
            onChanged: viewModel.setPrediction,
            decoration: const InputDecoration(
              hintText: 'Type what you think it prints',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          if (!isRevealed)
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                key: const ValueKey('run-reveal'),
                onPressed: viewModel.reveal,
                child: const Text('Reveal'),
              ),
            )
          else ...[
            Text(
              'Recorded run',
              key: const ValueKey('recorded-run'),
              style:
                  textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              'What ${run.entry} printed when CI ran it at the pinned commit.',
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: 6),
            OutputView(text: run.expectedOutput),
            const SizedBox(height: 8),
            if (answer == null)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    key: const ValueKey('run-got-it'),
                    onPressed: () => viewModel.markRun(gotIt: true),
                    child: const Text('I got it'),
                  ),
                  OutlinedButton(
                    key: const ValueKey('run-not-quite'),
                    onPressed: () => viewModel.markRun(gotIt: false),
                    child: const Text('Not quite'),
                  ),
                ],
              )
            else
              Text(
                '${answer.isRight ? 'You got it' : 'Not quite this time'} · '
                '${_pointsText(answer.points)}',
                key: const ValueKey('stop-points'),
              ),
          ],
        ],
      ),
    );
  }
}
