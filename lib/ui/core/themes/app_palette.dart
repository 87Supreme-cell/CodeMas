import 'package:flutter/material.dart';

import '../../../domain/models/theme_choice.dart';

/// Every colour a screen needs, per theme. Widgets read it with
/// `AppPalette.of(context)` rather than hard-coding colours, so a new theme
/// is one more const below.
///
/// Rules every palette keeps (enforced by test/ui/core/app_palette_test.dart):
/// body text, muted text and answer colours reach WCAG AA against [bgMid];
/// code is always solid [codeBg], never glass, for readability.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brightness,
    required this.bgTop,
    required this.bgMid,
    required this.bgBottom,
    required this.blobA,
    required this.blobB,
    required this.glass,
    required this.glassBorder,
    required this.blurSigma,
    required this.text,
    required this.muted,
    required this.chipBg,
    required this.chipFg,
    required this.accent,
    required this.track,
    required this.primary,
    required this.onPrimary,
    required this.secondaryBorder,
    required this.pick,
    required this.onPick,
    required this.codeBg,
    required this.codeBorder,
    required this.codeText,
    required this.outputBg,
    required this.correct,
    required this.incorrect,
    required this.choiceBg,
    this.gridLine,
  });

  final Brightness brightness;

  /// Background gradient, top-left to bottom-right.
  final Color bgTop;
  final Color bgMid;
  final Color bgBottom;

  /// Soft colour shapes behind the glass; they are what the blur shows.
  final Color blobA;
  final Color blobB;

  final Color glass;
  final Color glassBorder;
  final double blurSigma;

  final Color text;
  final Color muted;
  final Color chipBg;
  final Color chipFg;

  /// Progress bars, focus rings and small highlights.
  final Color accent;
  final Color track;

  final Color primary;
  final Color onPrimary;
  final Color secondaryBorder;

  /// The selected option in pickers.
  final Color pick;
  final Color onPick;

  final Color codeBg;
  final Color codeBorder;
  final Color codeText;
  final Color outputBg;

  /// Right and wrong answers. Blue and orange rather than green and red, so
  /// colour-blind learners can tell them apart; icons back them up.
  final Color correct;
  final Color incorrect;
  final Color choiceBg;

  /// Faint background grid; only Cyberpunk has one.
  final Color? gridLine;

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>()!;

  static AppPalette forChoice(ThemeChoice choice) => switch (choice) {
        ThemeChoice.classroom => classroom,
        ThemeChoice.cyberpunk => cyberpunk,
        ThemeChoice.deepFocus => deepFocus,
        ThemeChoice.sageStudio => sageStudio,
      };

  /// Chalkboard green, vanilla and wood brown; code sits on vanilla paper.
  static const AppPalette classroom = AppPalette(
    brightness: Brightness.dark,
    bgTop: Color(0xFF33604A),
    bgMid: Color(0xFF23432F),
    bgBottom: Color(0xFF1A3325),
    blobA: Color(0x38F3E5C4),
    blobB: Color(0x8C8B5E3C),
    glass: Color(0x17F3E5C4),
    glassBorder: Color(0x3DF3E5C4),
    blurSigma: 18,
    text: Color(0xFFF6F1E3),
    muted: Color(0xFFD2C9AE),
    chipBg: Color(0x29F2D675),
    chipFg: Color(0xFFF2D675),
    accent: Color(0xFFF2D675),
    track: Color(0x2EF3E5C4),
    primary: Color(0xFFF3E5C4),
    onPrimary: Color(0xFF3A2716),
    secondaryBorder: Color(0x80F3E5C4),
    pick: Color(0xFFF3E5C4),
    onPick: Color(0xFF3A2716),
    codeBg: Color(0xFFF7EFDD),
    codeBorder: Color(0xFF6B4A2E),
    codeText: Color(0xFF2E2117),
    outputBg: Color(0x40000000),
    correct: Color(0xFF9CCBEF),
    incorrect: Color(0xFFF2A65A),
    choiceBg: Color(0x0FF3E5C4),
  );

  /// VS Code High Contrast: black, cyan borders, orange focus, neon accents.
  static const AppPalette cyberpunk = AppPalette(
    brightness: Brightness.dark,
    bgTop: Color(0xFF000000),
    bgMid: Color(0xFF000000),
    bgBottom: Color(0xFF000000),
    blobA: Color(0x4DFF2BD6),
    blobB: Color(0x426FC3DF),
    glass: Color(0x9E000000),
    glassBorder: Color(0xFF6FC3DF),
    blurSigma: 10,
    text: Color(0xFFFFFFFF),
    muted: Color(0xFFD6D6D6),
    chipBg: Color(0x24FF2BD6),
    chipFg: Color(0xFFFF6BE4),
    accent: Color(0xFFFFE600),
    track: Color(0xFF262626),
    primary: Color(0xFFFFE600),
    onPrimary: Color(0xFF000000),
    secondaryBorder: Color(0xFF6FC3DF),
    pick: Color(0xFFF38518),
    onPick: Color(0xFF000000),
    codeBg: Color(0xFF000000),
    codeBorder: Color(0xFF6FC3DF),
    codeText: Color(0xFFFFFFFF),
    outputBg: Color(0xFF111111),
    correct: Color(0xFF6FC3DF),
    incorrect: Color(0xFFF38518),
    choiceBg: Color(0x9E000000),
    gridLine: Color(0x146FC3DF),
  );

  /// Deep indigo (blue supports open, creative thinking) with amber, its
  /// complement, for actions.
  static const AppPalette deepFocus = AppPalette(
    brightness: Brightness.dark,
    bgTop: Color(0xFF2A3478),
    bgMid: Color(0xFF161B45),
    bgBottom: Color(0xFF0B0E26),
    blobA: Color(0x735C6EFF),
    blobB: Color(0x4D14B8A6),
    glass: Color(0x12FFFFFF),
    glassBorder: Color(0x26FFFFFF),
    blurSigma: 22,
    text: Color(0xFFEEF0FF),
    muted: Color(0xFFB0B7DD),
    chipBg: Color(0x24FFB547),
    chipFg: Color(0xFFFFC56E),
    accent: Color(0xFFFFB547),
    track: Color(0x1FFFFFFF),
    primary: Color(0xFFFFB547),
    onPrimary: Color(0xFF1C1200),
    secondaryBorder: Color(0x59EEF0FF),
    pick: Color(0xFFEEF0FF),
    onPick: Color(0xFF161B45),
    codeBg: Color(0xFF0A0D22),
    codeBorder: Color(0x1FFFFFFF),
    codeText: Color(0xFFE6E8F5),
    outputBg: Color(0x4D000000),
    correct: Color(0xFF7CC4FF),
    incorrect: Color(0xFFFF9F5A),
    choiceBg: Color(0x0AFFFFFF),
  );

  /// Light sage and sky blue (green primes creative work); the daytime theme.
  static const AppPalette sageStudio = AppPalette(
    brightness: Brightness.light,
    bgTop: Color(0xFFE3F0E6),
    bgMid: Color(0xFFF3F6F0),
    bgBottom: Color(0xFFE4ECF6),
    blobA: Color(0x7378BE96),
    blobB: Color(0x738CB4EB),
    glass: Color(0x99FFFFFF),
    glassBorder: Color(0x1A17241E),
    blurSigma: 20,
    text: Color(0xFF17241E),
    muted: Color(0xFF4A5B53),
    chipBg: Color(0x1F2F6B4F),
    chipFg: Color(0xFF245A41),
    accent: Color(0xFF2F6B4F),
    track: Color(0x1A17241E),
    primary: Color(0xFF2F6B4F),
    onPrimary: Color(0xFFFFFFFF),
    secondaryBorder: Color(0x4717241E),
    pick: Color(0xFF17241E),
    onPick: Color(0xFFFFFFFF),
    codeBg: Color(0xFFFFFFFF),
    codeBorder: Color(0xFFD3DDD7),
    codeText: Color(0xFF1B2420),
    outputBg: Color(0x0F17241E),
    correct: Color(0xFF1F6FB2),
    incorrect: Color(0xFFA84A14),
    choiceBg: Color(0x80FFFFFF),
  );

  // Palettes are swapped whole, never edited, so copyWith has nothing to do.
  @override
  AppPalette copyWith() => this;

  // Themes switch instantly; there is no cross-fade to interpolate.
  @override
  AppPalette lerp(AppPalette? other, double t) =>
      other != null && t >= 0.5 ? other : this;
}
