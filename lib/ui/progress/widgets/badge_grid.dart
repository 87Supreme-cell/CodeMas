import 'package:flutter/material.dart';

import '../../../domain/models/badge.dart';
import '../../../domain/models/finish_line.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';

const double _tileWidth = 160;

/// All five badges: earned ones lit, the rest dimmed with how to earn them.
class BadgeGrid extends StatelessWidget {
  const BadgeGrid({required this.line, super.key});

  final FinishLine line;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Badges',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final badge in RewardBadge.values)
                BadgeTile(
                  key: ValueKey('badge-${badge.id}'),
                  badge: badge,
                  isEarned: badge.isEarnedBy(line),
                ),
            ],
          ),
        ],
      );
}

/// Dimmed means the muted text colour, which reaches WCAG AA in every
/// theme, rather than lowered opacity, which would not.
class BadgeTile extends StatelessWidget {
  const BadgeTile({required this.badge, required this.isEarned, super.key});

  final RewardBadge badge;
  final bool isEarned;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    // Semantics outermost, so the tile owns its node (and tests keyed on
    // the tile find it).
    return Semantics(
      container: true,
      label: isEarned
          ? '${badge.title}, earned'
          : '${badge.title}, not earned yet. ${badge.howToEarn}',
      child: ExcludeSemantics(
        child: SizedBox(
          width: _tileWidth,
          child: GlassPanel(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  isEarned ? Icons.emoji_events : Icons.lock_outline,
                  color: isEarned ? palette.accent : palette.muted,
                ),
                const SizedBox(height: 6),
                Text(
                  badge.title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isEarned ? palette.text : palette.muted,
                  ),
                ),
                if (!isEarned) ...[
                  const SizedBox(height: 4),
                  Text(
                    badge.howToEarn,
                    style: textTheme.bodySmall?.copyWith(color: palette.muted),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
