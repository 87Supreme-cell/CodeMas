import 'package:flutter/material.dart';

import '../../../domain/models/code_lines.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/planted_mistake.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/pill_chip.dart';
import '../../core/ui/real_world_card.dart';
import '../view_models/mistake_round.dart';
import 'round_lines.dart';

/// Who checked a round's mistake, in the words the tag under the answer
/// uses.
String checkedByLabel(CodeLanguage language, MistakeCheck checkedBy) =>
    switch (checkedBy) {
      MistakeCheck.review => 'Reviewed: a readability mistake',
      MistakeCheck.validator => language == CodeLanguage.html
          ? 'Checked by the HTML validator'
          : 'Checked by the JSON parser',
    };

/// A find-the-mistake round: the snippet as tappable lines, then, once a
/// line is tapped, whether it was right, why, who checked it, the fixed
/// snippet with its changed lines marked, and the real-world card.
///
/// Like the code card, the snippet is inert text: nothing runs it.
class FindMistakeCard extends StatelessWidget {
  const FindMistakeCard({
    required this.sectionId,
    required this.code,
    required this.mistake,
    required this.round,
    required this.onTapLine,
    super.key,
  });

  final String sectionId;
  final CodeExample code;
  final PlantedMistake mistake;
  final MistakeRound round;
  final ValueChanged<int> onTapLine;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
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
            PillChip(
              label: 'Find the mistake',
              icon: Icons.search,
              foreground: palette.incorrect,
              outlined: true,
            ),
          ],
        ),
        const SizedBox(height: 10),
        RoundLines(
          sectionId: sectionId,
          lines: codeLines(code.source),
          round: round,
          onTapLine: onTapLine,
        ),
        if (round.isLocked) ..._answer(context, labelStyle),
      ],
    );
  }

  List<Widget> _answer(BuildContext context, TextStyle? labelStyle) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return [
      const SizedBox(height: 12),
      _Verdict(round: round),
      const SizedBox(height: 12),
      Align(
        alignment: Alignment.centerLeft,
        child: PillChip(
          key: ValueKey('checked-by-$sectionId'),
          label: checkedByLabel(code.language, mistake.checkedBy),
          icon: mistake.checkedBy == MistakeCheck.validator
              ? Icons.verified_outlined
              : Icons.rate_review_outlined,
          foreground: palette.chipFg,
          background: palette.chipBg,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        mistake.explanation,
        style: textTheme.bodyMedium?.copyWith(height: 1.5),
      ),
      const SizedBox(height: 12),
      Text('Fixed', style: labelStyle),
      const SizedBox(height: 4),
      FixedLines(
        key: ValueKey('fixed-$sectionId'),
        lines: codeLines(mistake.fixed),
        changedLines: mistake.changedLines,
      ),
      if (code.realWorld case final example?) ...[
        const SizedBox(height: 12),
        RealWorldCard(key: ValueKey('real-world-$sectionId'), example: example),
      ],
    ];
  }
}

/// "You found it." or "Not quite: it's line `<n>`.", with an icon.
class _Verdict extends StatelessWidget {
  const _Verdict({required this.round});

  final MistakeRound round;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final isRight = round.isRight;
    final color = isRight ? palette.correct : palette.incorrect;
    return Semantics(
      liveRegion: true,
      child: Row(
        children: [
          Icon(isRight ? Icons.check_circle : Icons.info_outline, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isRight
                  ? 'You found it.'
                  : "Not quite: it's line ${round.mistakeLine}.",
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
