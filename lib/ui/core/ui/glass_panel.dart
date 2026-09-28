import 'package:flutter/material.dart';

import '../themes/app_palette.dart';

const double _defaultRadius = 24;

/// A glass surface: the theme's translucent glass colour over the soft
/// background, with a thin border. Pass [onTap] to make the whole panel a
/// button.
///
/// There is deliberately no live backdrop blur: it is recomputed on every
/// frame anything on screen moves, and with many panels that stalled page
/// transitions and scrolling on the web. The background has no sharp detail
/// for a blur to soften, so the tint alone reads the same.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = _defaultRadius,
    this.onTap,
    this.inkKey,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;

  /// Key for the tappable area, for tests that tap the panel.
  final Key? inkKey;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final shape = BorderRadius.circular(radius);
    final content = Padding(padding: padding, child: child);

    return ClipRRect(
      borderRadius: shape,
      child: Material(
        color: palette.glass,
        shape: RoundedRectangleBorder(
          borderRadius: shape,
          side: BorderSide(color: palette.glassBorder),
        ),
        child: onTap == null
            ? content
            : InkWell(key: inkKey, onTap: onTap, child: content),
      ),
    );
  }
}
