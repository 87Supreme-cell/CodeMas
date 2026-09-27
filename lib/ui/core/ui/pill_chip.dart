import 'package:flutter/material.dart';

/// A small rounded label: lesson numbers, good/bad badges, settings.
class PillChip extends StatelessWidget {
  const PillChip({
    required this.label,
    required this.foreground,
    this.background = Colors.transparent,
    this.outlined = false,
    this.icon,
    super.key,
  });

  final String label;
  final Color foreground;
  final Color background;
  final bool outlined;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: ShapeDecoration(
          color: background,
          shape: StadiumBorder(
            side: outlined ? BorderSide(color: foreground) : BorderSide.none,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: foreground),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
