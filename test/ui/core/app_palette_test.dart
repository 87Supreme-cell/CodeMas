// Guards readability as palettes change: every theme must keep WCAG AA
// contrast (4.5:1) for the text learners actually read. Glass is translucent,
// so text is checked against the theme's mid background colour.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_palette.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';

const double _wcagAaText = 4.5;

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (light, dark) = la > lb ? (la, lb) : (lb, la);
  return (light + 0.05) / (dark + 0.05);
}

void main() {
  for (final choice in ThemeChoice.values) {
    group(choice.label, () {
      final p = AppPalette.forChoice(choice);

      final pairs = <String, (Color, Color)>{
        'text on background': (p.text, p.bgMid),
        'muted text on background': (p.muted, p.bgMid),
        'chip text on background': (p.chipFg, p.bgMid),
        'code on code background': (p.codeText, p.codeBg),
        'button label on button': (p.onPrimary, p.primary),
        'picker label on selection': (p.onPick, p.pick),
        'correct on background': (p.correct, p.bgMid),
        'incorrect on background': (p.incorrect, p.bgMid),
      };

      for (final MapEntry(key: name, value: (fg, bg)) in pairs.entries) {
        test('$name meets WCAG AA', () {
          expect(_contrast(fg, bg), greaterThanOrEqualTo(_wcagAaText));
        });
      }

      test('builds a theme that carries its palette', () {
        final theme = AppTheme.build(choice);

        expect(theme.extension<AppPalette>(), same(p));
        expect(theme.colorScheme.brightness, p.brightness);
      });
    });
  }
}
