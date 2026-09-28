import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/progress_report.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/card_grid.dart';
import '../../core/ui/glass_panel.dart';

/// Shortcuts on the landing page. Recent and Progress appear once there is
/// something to show.
class ShortcutTiles extends StatelessWidget {
  const ShortcutTiles({
    required this.recentCount,
    required this.progress,
    required this.hasLanguage,
    required this.onShowLanguages,
    required this.onReturn,
    super.key,
  });

  final int recentCount;
  final ProgressReport progress;

  /// Resources needs a chosen language; without one its tile shows the
  /// language grid via [onShowLanguages] instead.
  final bool hasLanguage;
  final VoidCallback onShowLanguages;

  /// Runs when a pushed page (Settings, Recent, Progress) closes, so the
  /// landing can reload what that page may have changed.
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    Future<void> open(String location) async {
      await context.push(location);
      onReturn();
    }

    return CardGrid(
      minCardWidth: 200,
      children: [
        if (recentCount > 0)
          _Tile(
            tileKey: const ValueKey('tile-recent'),
            icon: Icons.history,
            title: 'Recent',
            subtitle: recentCount == 1
                ? '1 recent lesson'
                : '$recentCount recent lessons',
            onTap: () => open(Routes.recent),
          ),
        if (progress.hasAnyProgress)
          _Tile(
            tileKey: const ValueKey('tile-progress'),
            icon: Icons.insights,
            title: 'Progress',
            subtitle:
                '${progress.lessonsDone} of ${progress.rows.length} lessons done',
            onTap: () => open(Routes.progress),
          ),
        _Tile(
          tileKey: const ValueKey('tile-resources'),
          icon: Icons.public,
          title: 'Resources',
          subtitle:
              hasLanguage ? 'Official sites and docs' : 'Pick a language first',
          onTap: hasLanguage
              ? () => context.go(Routes.resources)
              : onShowLanguages,
        ),
        _Tile(
          tileKey: const ValueKey('tile-settings'),
          icon: Icons.settings_outlined,
          title: 'Settings',
          subtitle: 'Theme, language, reset',
          onTap: () => open(Routes.settings),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.tileKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Key tileKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return GlassPanel(
      inkKey: tileKey,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(icon, color: palette.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                Text(subtitle,
                    style: textTheme.bodySmall?.copyWith(color: palette.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
