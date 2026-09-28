import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Lays [children] out in as many equal columns as fit at [minCardWidth].
class CardGrid extends StatelessWidget {
  const CardGrid({
    required this.children,
    this.minCardWidth = 260,
    this.spacing = 14,
    super.key,
  });

  final List<Widget> children;
  final double minCardWidth;
  final double spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final columns =
              math.max(1, (constraints.maxWidth / minCardWidth).floor());
          final width =
              (constraints.maxWidth - spacing * (columns - 1)) / columns;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final child in children)
                SizedBox(width: width, child: child),
            ],
          );
        },
      );
}
