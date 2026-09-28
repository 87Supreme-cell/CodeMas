import 'package:flutter/material.dart';

import '../../../domain/models/teacher_notes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/themes/app_theme.dart';

const double _blockRadius = 16;
const double _highlightAlpha = 0.22;
const double _lineNumberAlpha = 0.55;

TextStyle _monospace(Color color) => TextStyle(
      fontFamily: codeFontFamily,
      fontSize: 13,
      height: 1.55,
      color: color,
    );

/// Lines of code on the solid code background, numbered from
/// [firstLineNumber], with the lines in [highlight] tinted. Like the lesson's
/// code card, it is inert text: nothing runs it.
class CodeLinesView extends StatelessWidget {
  const CodeLinesView({
    required this.lines,
    this.firstLineNumber = 1,
    this.highlight,
    super.key,
  });

  final List<String> lines;
  final int firstLineNumber;
  final LineRange? highlight;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final width = '${firstLineNumber + lines.length - 1}'.length;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.codeBg,
        borderRadius: BorderRadius.circular(_blockRadius),
        border: Border.all(color: palette.codeBorder, width: 2),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: IntrinsicWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, line) in lines.indexed)
                _CodeLine(
                  number: '${firstLineNumber + index}'.padLeft(width),
                  text: line,
                  isHighlighted:
                      highlight?.contains(firstLineNumber + index) ?? false,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CodeLine extends StatelessWidget {
  const _CodeLine({
    required this.number,
    required this.text,
    required this.isHighlighted,
  });

  final String number;
  final String text;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      selected: isHighlighted,
      child: ColoredBox(
        color: isHighlighted
            ? palette.accent.withValues(alpha: _highlightAlpha)
            : Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text.rich(
            TextSpan(children: [
              TextSpan(
                text: '$number  ',
                style: _monospace(
                  palette.codeText.withValues(alpha: _lineNumberAlpha),
                ),
              ),
              TextSpan(text: text, style: _monospace(palette.codeText)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A program's verified output, shown the way the lesson shows it.
class OutputView extends StatelessWidget {
  const OutputView({required this.text, super.key});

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
