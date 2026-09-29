import 'package:flutter/material.dart';

import '../../../domain/models/lesson.dart';
import '../themes/app_palette.dart';
import '../themes/app_theme.dart';
import 'pill_chip.dart';
import 'real_world_card.dart';

const double _blockRadius = 16;

/// A code example with "predict, then reveal": the learner guesses the
/// output, then sees the real output (verified in CI), the explanation and,
/// when the lesson has one, where this shows up in the real world.
///
/// Code is shown as inert text on a solid background, never glass, so it
/// stays readable in every theme. Nothing in the app executes it.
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
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isBad = code.variant == CodeVariant.bad;
    final labelStyle = textTheme.labelMedium?.copyWith(
      color: palette.muted,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.5,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(code.language.label.toUpperCase(), style: labelStyle),
            const Spacer(),
            Semantics(
              label: isBad ? 'Bad example' : 'Good example',
              child: ExcludeSemantics(
                child: PillChip(
                  label: isBad ? 'Bad version' : 'Good version',
                  icon: isBad ? Icons.close : Icons.check,
                  foreground: isBad ? palette.incorrect : palette.correct,
                  outlined: true,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _CodeBlock(text: code.source.trimRight()),
        const SizedBox(height: 12),
        if (_hasOutput && !isRevealed) ...[
          TextFormField(
            key: ValueKey('prediction-$sectionId'),
            initialValue: initialPrediction,
            onChanged: onPredictionChanged,
            decoration: const InputDecoration(
              labelText: 'What will this print?',
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (!isRevealed)
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              key: ValueKey('reveal-$sectionId'),
              onPressed: onReveal,
              child: Text(_hasOutput ? 'Reveal output' : 'Show explanation'),
            ),
          ),
        if (isRevealed) ...[
          if (_hasOutput) ...[
            if (initialPrediction.isNotEmpty) ...[
              Text('You predicted', style: labelStyle),
              const SizedBox(height: 4),
              _OutputBlock(text: initialPrediction),
              const SizedBox(height: 10),
            ],
            Text('Actual output', style: labelStyle),
            const SizedBox(height: 4),
            _OutputBlock(text: code.expectedOutput!.trimRight()),
            const SizedBox(height: 12),
          ],
          if (code.explanation case final explanation?)
            Text(
              explanation,
              style: textTheme.bodyMedium?.copyWith(height: 1.5),
            ),
          if (code.realWorld case final example?) ...[
            const SizedBox(height: 12),
            RealWorldCard(
              key: ValueKey('real-world-$sectionId'),
              example: example,
            ),
          ],
        ],
      ],
    );
  }
}

TextStyle _monospace(Color color) => TextStyle(
      fontFamily: codeFontFamily,
      fontSize: 13,
      height: 1.55,
      color: color,
    );

class _CodeBlock extends StatelessWidget {
  const _CodeBlock({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.codeBg,
        borderRadius: BorderRadius.circular(_blockRadius),
        border: Border.all(color: palette.codeBorder, width: 2),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(14),
        child: Text(text, style: _monospace(palette.codeText)),
      ),
    );
  }
}

class _OutputBlock extends StatelessWidget {
  const _OutputBlock({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.outputBg,
        borderRadius: BorderRadius.circular(_blockRadius - 2),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Text(text, style: _monospace(palette.text)),
      ),
    );
  }
}
