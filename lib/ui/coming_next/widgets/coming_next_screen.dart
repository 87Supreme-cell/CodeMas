import 'package:flutter/material.dart';

import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/pill_chip.dart';
import '../../core/ui/tab_app_bar.dart';

/// A tab whose feature is still being built. It says plainly what the
/// feature will do, rather than pretending to work.
class ComingNextScreen extends StatelessWidget {
  const ComingNextScreen({
    required this.title,
    required this.icon,
    required this.headline,
    required this.points,
    super.key,
  });

  final String title;
  final IconData icon;
  final String headline;
  final List<String> points;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: TabAppBar(title: title),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          GlassPanel(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PillChip(
                  label: 'COMING NEXT',
                  foreground: palette.chipFg,
                  background: palette.chipBg,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(icon, color: palette.accent, size: 28),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        headline,
                        style: textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final point in points)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.check, size: 20, color: palette.accent),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(point, style: textTheme.bodyMedium),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const teacherComingNext = ComingNextScreen(
  title: 'Teacher',
  icon: Icons.forum_outlined,
  headline: 'An AI teacher that answers from your lessons',
  points: [
    "Ask about any lesson or guide and get an answer based only on the app's content",
    'Every answer cites the section it came from, so you can check it',
    'Connect your own OpenAI, Anthropic or Google API key in Settings; it stays on your device',
  ],
);

const extraCreditComingNext = ComingNextScreen(
  title: 'Extra credit',
  icon: Icons.rocket_launch_outlined,
  headline: 'Read and run real open-source projects',
  points: [
    'Load a small, well-written open-source project into the app',
    'Run it in a sandbox, kept separate from your device',
    'Ask the teacher to walk you through the code as you explore',
  ],
);
