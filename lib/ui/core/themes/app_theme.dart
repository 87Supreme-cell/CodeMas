import 'package:flutter/material.dart';

/// Placeholder Material 3 theme. The look-and-feel pass (rounded controls,
/// glass surfaces) replaces this after slice 1 is working end to end.
abstract final class AppTheme {
  static const Color _seed = Color(0xFF3D5AFE);

  static final ThemeData light = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: _seed),
    useMaterial3: true,
  );

  static final ThemeData dark = ThemeData(
    colorScheme:
        ColorScheme.fromSeed(seedColor: _seed, brightness: Brightness.dark),
    useMaterial3: true,
  );
}
