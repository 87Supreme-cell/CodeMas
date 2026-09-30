import 'package:flutter/material.dart';

import '../themes/app_palette.dart';
import 'glass_panel.dart';

const double _barHeight = 8;
const double _percent = 100;
const double _padding = 18;
const double _compactPadding = 12;
const double _gap = 10;

/// "4 of 9 steps to the finish" over a progress bar, read by screen readers
/// as one line with a percentage.
class FinishLineBar extends StatelessWidget {
  const FinishLineBar({
    required this.stepsDone,
    required this.stepCount,
    this.isCompact = false,
    super.key,
  });

  final int stepsDone;
  final int stepCount;

  /// One row instead of two, for where height is scarce: the landing page,
  /// whose language picker must stay in the first screenful.
  final bool isCompact;

  String get _text => '$stepsDone of $stepCount steps to the finish';

  double get _fraction => stepCount == 0 ? 0 : stepsDone / stepCount;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      container: true,
      label: _text,
      value: '${(_fraction * _percent).round()}%',
      child: ExcludeSemantics(
        child: GlassPanel(
          padding: EdgeInsets.all(isCompact ? _compactPadding : _padding),
          child: isCompact ? _row(context, palette) : _column(context, palette),
        ),
      ),
    );
  }

  Widget _title(BuildContext context) => Text(
        _text,
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.w700),
      );

  Widget _bar(AppPalette palette) => ClipRRect(
        borderRadius: BorderRadius.circular(_barHeight / 2),
        child: LinearProgressIndicator(
          value: _fraction,
          minHeight: _barHeight,
          color: palette.accent,
          backgroundColor: palette.track,
        ),
      );

  Widget _column(BuildContext context, AppPalette palette) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(context),
          const SizedBox(height: _gap),
          _bar(palette),
        ],
      );

  Widget _row(BuildContext context, AppPalette palette) => Row(
        children: [
          Flexible(flex: 2, child: _title(context)),
          const SizedBox(width: _gap),
          Expanded(child: _bar(palette)),
        ],
      );
}
