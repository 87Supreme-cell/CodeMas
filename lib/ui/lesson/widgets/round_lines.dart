import 'package:flutter/material.dart';

import '../../core/themes/app_palette.dart';
import '../../core/themes/app_theme.dart';
import '../view_models/mistake_round.dart';

const double _blockRadius = 16;
const double _tintAlpha = 0.22;
const double _lineNumberAlpha = 0.55;
const double _pickBorderAlpha = 0.7;
const double _markSlotWidth = 22;
const double _rowPadding = 4;

TextStyle _monospace(Color color) => TextStyle(
      fontFamily: codeFontFamily,
      fontSize: 13,
      height: 1.55,
      color: color,
    );

/// A find-the-mistake snippet as one button per line. Before the round is
/// played every line can be tapped; after it, [round] marks the lines with
/// an icon and a tint (never colour alone), and screen readers hear the
/// mark in each line's label.
class RoundLines extends StatelessWidget {
  const RoundLines({
    required this.sectionId,
    required this.lines,
    required this.round,
    required this.onTapLine,
    super.key,
  });

  final String sectionId;
  final List<String> lines;
  final MistakeRound round;

  /// Called with the 1-based line tapped; ignored once [round] is locked.
  final ValueChanged<int> onTapLine;

  @override
  Widget build(BuildContext context) => _CodeBlock(
        children: [
          for (final (index, text) in lines.indexed)
            _RoundLine(
              key: ValueKey('round-$sectionId-line-${index + 1}'),
              number: index + 1,
              width: '${lines.length}'.length,
              text: text,
              mark: round.markFor(index + 1),
              onTap: round.isLocked ? null : () => onTapLine(index + 1),
            ),
        ],
      );
}

/// The corrected snippet, with each line in [changedLines] marked by a pen
/// icon and a tint, and announced as changed.
class FixedLines extends StatelessWidget {
  const FixedLines({
    required this.lines,
    required this.changedLines,
    super.key,
  });

  final List<String> lines;
  final List<int> changedLines;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return _CodeBlock(
      children: [
        for (final (index, text) in lines.indexed)
          _FixedLine(
            number: index + 1,
            width: '${lines.length}'.length,
            text: text,
            isChanged: changedLines.contains(index + 1),
            tint: palette.correct.withValues(alpha: _tintAlpha),
          ),
      ],
    );
  }
}

class _CodeBlock extends StatelessWidget {
  const _CodeBlock({required this.children});

  final List<Widget> children;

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
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: IntrinsicWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

class _RoundLine extends StatelessWidget {
  const _RoundLine({
    required this.number,
    required this.width,
    required this.text,
    required this.mark,
    required this.onTap,
    super.key,
  });

  final int number;
  final int width;
  final String text;
  final LineMark mark;
  final VoidCallback? onTap;

  String get _label {
    final note = switch (mark) {
      LineMark.none => '',
      LineMark.found => ' (you found it)',
      LineMark.picked => ' (your pick)',
      LineMark.missed => ' (the mistake)',
    };
    return 'Line $number$note: ${text.trim()}';
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final tint = switch (mark) {
      LineMark.found => palette.correct.withValues(alpha: _tintAlpha),
      LineMark.missed => palette.incorrect.withValues(alpha: _tintAlpha),
      LineMark.none || LineMark.picked => Colors.transparent,
    };
    final border = mark == LineMark.picked
        ? Border.all(
            color: palette.codeText.withValues(alpha: _pickBorderAlpha),
            width: 1.5,
          )
        : null;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: _label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(color: tint, border: border),
          // Taller than a plain code line, so each row is an easy target.
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: _rowPadding),
            child: _LineText(
              number: number,
              width: width,
              text: text,
              icon: _iconFor(mark),
            ),
          ),
        ),
      ),
    );
  }
}

IconData? _iconFor(LineMark mark) => switch (mark) {
      LineMark.none => null,
      LineMark.found => Icons.check_circle,
      LineMark.picked => Icons.touch_app_outlined,
      LineMark.missed => Icons.arrow_forward,
    };

class _FixedLine extends StatelessWidget {
  const _FixedLine({
    required this.number,
    required this.width,
    required this.text,
    required this.isChanged,
    required this.tint,
  });

  final int number;
  final int width;
  final String text;
  final bool isChanged;
  final Color tint;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Line $number${isChanged ? ' (changed)' : ''}: ${text.trim()}',
        excludeSemantics: true,
        child: ColoredBox(
          color: isChanged ? tint : Colors.transparent,
          child: _LineText(
            number: number,
            width: width,
            text: text,
            icon: isChanged ? Icons.edit : null,
          ),
        ),
      );
}

/// A mark slot (an icon or nothing), the line number, then the code.
class _LineText extends StatelessWidget {
  const _LineText({
    required this.number,
    required this.width,
    required this.text,
    required this.icon,
  });

  final int number;
  final int width;
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: _markSlotWidth,
            child: icon == null
                ? null
                : Icon(icon, size: 16, color: palette.codeText),
          ),
          Text.rich(
            TextSpan(children: [
              TextSpan(
                text: '${'$number'.padLeft(width)}  ',
                style: _monospace(
                  palette.codeText.withValues(alpha: _lineNumberAlpha),
                ),
              ),
              TextSpan(text: text, style: _monospace(palette.codeText)),
            ]),
          ),
        ],
      ),
    );
  }
}
