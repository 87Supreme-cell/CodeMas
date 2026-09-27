import 'package:flutter/material.dart';

import '../../../domain/models/real_world_example.dart';
import '../themes/app_palette.dart';
import 'pill_chip.dart';

const double _radius = 18;

/// "In the real world": where the idea just learned shows up in a real
/// product or process. Shown after a reveal or an answer, never before, so
/// it reinforces the idea rather than giving it away.
class RealWorldCard extends StatelessWidget {
  const RealWorldCard({required this.example, super.key});

  final RealWorldExample example;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      container: true,
      label: 'In the real world: ${example.setting}',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.choiceBg,
          borderRadius: BorderRadius.circular(_radius),
          border: Border.all(color: palette.glassBorder),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.public, size: 18, color: palette.accent),
                  const SizedBox(width: 8),
                  Text(
                    'IN THE REAL WORLD',
                    style: textTheme.labelMedium?.copyWith(
                      color: palette.muted,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: PillChip(
                        label: example.setting,
                        foreground: palette.chipFg,
                        background: palette.chipBg,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                example.scenario,
                style: textTheme.bodyMedium?.copyWith(height: 1.5),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.arrow_forward, size: 18, color: palette.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      example.takeaway,
                      style: textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w700, height: 1.5),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
