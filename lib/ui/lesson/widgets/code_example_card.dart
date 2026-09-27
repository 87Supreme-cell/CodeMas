import 'package:flutter/material.dart';

import '../../../domain/models/lesson.dart';

/// A code example with "predict, then reveal": the learner guesses the
/// output, then sees the real output (verified in CI) and the explanation.
///
/// Code is shown as inert text. Nothing in the app executes it.
class CodeExampleCard extends StatelessWidget {
  const CodeExampleCard({
    required this.sectionId,
    required this.code,
    required this.isRevealed,
    required this.initialPrediction,
    required this.onPredictionChanged,
    required this.onReveal,
    super.key,
  });

  final String sectionId;
  final CodeExample code;
  final bool isRevealed;
  final String initialPrediction;
  final ValueChanged<String> onPredictionChanged;
  final VoidCallback onReveal;

  bool get _hasOutput => code.expectedOutput != null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBad = code.variant == CodeVariant.bad;
    final badgeColor =
        isBad ? theme.colorScheme.error : theme.colorScheme.primary;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(code.language.name, style: theme.textTheme.labelLarge),
                const Spacer(),
                Semantics(
                  label: isBad ? 'Bad example' : 'Good example',
                  child: ExcludeSemantics(
                    child: Text(
                      isBad ? 'BAD' : 'GOOD',
                      style: theme.textTheme.labelLarge
                          ?.copyWith(color: badgeColor),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _CodeBlock(text: code.source),
            const SizedBox(height: 12),
            if (_hasOutput && !isRevealed)
              TextFormField(
                key: ValueKey('prediction-$sectionId'),
                initialValue: initialPrediction,
                onChanged: onPredictionChanged,
                decoration: const InputDecoration(
                  labelText: 'What will this print?',
                  border: OutlineInputBorder(),
                ),
              ),
            if (!isRevealed) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                key: ValueKey('reveal-$sectionId'),
                onPressed: onReveal,
                child: Text(_hasOutput ? 'Reveal output' : 'Show explanation'),
              ),
            ],
            if (isRevealed) ...[
              if (_hasOutput) ...[
                if (initialPrediction.isNotEmpty) ...[
                  Text('You predicted', style: theme.textTheme.labelMedium),
                  const SizedBox(height: 4),
                  _CodeBlock(text: initialPrediction),
                  const SizedBox(height: 8),
                ],
                Text('Actual output', style: theme.textTheme.labelMedium),
                const SizedBox(height: 4),
                _CodeBlock(text: code.expectedOutput!.trimRight()),
                const SizedBox(height: 12),
              ],
              Text(code.explanation, style: theme.textTheme.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}

class _CodeBlock extends StatelessWidget {
  const _CodeBlock({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(12),
        child: Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            fontFamily: 'monospace',
            height: 1.4,
          ),
        ),
      ),
    );
  }
}
