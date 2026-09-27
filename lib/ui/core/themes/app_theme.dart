import 'package:flutter/material.dart';

import '../../../domain/models/theme_choice.dart';
import 'app_palette.dart';

/// Bundled monospace font for code. The generic 'monospace' family isn't
/// resolved on web or iOS, so code would lose its alignment there.
const String codeFontFamily = 'JetBrainsMono';

const double _minTapHeight = 48;
const double _fieldRadius = 16;

/// Builds Material theme data from an [AppPalette]: pill-shaped buttons,
/// transparent scaffolds (so the themed background shows through) and the
/// palette attached as a theme extension.
abstract final class AppTheme {
  static ThemeData build(ThemeChoice choice) {
    final p = AppPalette.forChoice(choice);
    final scheme = ColorScheme.fromSeed(
      seedColor: p.primary,
      brightness: p.brightness,
    ).copyWith(
      primary: p.primary,
      onPrimary: p.onPrimary,
      secondary: p.accent,
      error: p.incorrect,
      surface: p.bgMid,
      onSurface: p.text,
      onSurfaceVariant: p.muted,
      outline: p.secondaryBorder,
      outlineVariant: p.glassBorder,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    const pill = StadiumBorder();
    const minSize = Size(64, _minTapHeight);
    const label = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(_fieldRadius),
      borderSide: BorderSide(color: p.glassBorder),
    );

    return base.copyWith(
      extensions: [p],
      scaffoldBackgroundColor: Colors.transparent,
      textTheme: base.textTheme.apply(bodyColor: p.text, displayColor: p.text),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: p.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: p.onPrimary,
          shape: pill,
          minimumSize: minSize,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          textStyle: label,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          side: BorderSide(color: p.secondaryBorder),
          shape: pill,
          minimumSize: minSize,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          textStyle: label,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.text,
          shape: pill,
          minimumSize: minSize,
          textStyle: label,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.choiceBg,
        labelStyle: TextStyle(color: p.muted),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: p.accent, width: 2),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.accent,
        linearTrackColor: p.track,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.bgMid,
        dragHandleColor: p.muted,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }
}
