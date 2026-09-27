import 'dart:ui';

import 'package:flutter/material.dart';

import '../themes/app_palette.dart';

const double _defaultRadius = 24;

/// A frosted-glass surface: blurs whatever is behind it and tints it with
/// the theme's glass colour. Pass [onTap] to make the whole panel a button.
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
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: palette.blurSigma,
          sigmaY: palette.blurSigma,
        ),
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
      ),
    );
  }
}
