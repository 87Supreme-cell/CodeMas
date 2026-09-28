import 'package:flutter/material.dart';

import '../core/themes/app_palette.dart';
import '../core/ui/themed_background.dart';

/// The shortest time the splash stays up on launch.
const Duration minSplashDuration = Duration(milliseconds: 800);

/// How long the splash takes to fade into the app.
const Duration splashFadeDuration = Duration(milliseconds: 300);

/// The launch screen: the app's mark, name and tagline.
class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    // Shown from `MaterialApp.builder`, above any Material, so it supplies
    // its own for text styling.
    return Material(
      type: MaterialType.transparency,
      child: ThemedBackground(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: Text(
                    '‹/›',
                    style: textTheme.displayMedium?.copyWith(
                      color: palette.accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'CodeMas',
                  style: textTheme.headlineLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  'Learn to read code the way reviewers do',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge?.copyWith(color: palette.muted),
                ),
                const SizedBox(height: 24),
                const SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
