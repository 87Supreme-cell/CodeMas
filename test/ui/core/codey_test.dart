import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_palette.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/core/ui/codey.dart';

Widget _app(
  Widget codey, {
  bool reduceMotion = false,
  ThemeChoice theme = ThemeChoice.fallback,
}) =>
    MaterialApp(
      theme: AppTheme.build(theme),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: child!,
      ),
      home: Scaffold(body: Center(child: codey)),
    );

Finder get _paint => find.descendant(
      of: find.byType(Codey),
      matching: find.byType(CustomPaint),
    );

CodeyPose _pose(WidgetTester tester) =>
    codeyPoseOf(tester.widget<CustomPaint>(_paint));

void main() {
  testWidgets('is an image labelled with its mood', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final mood in CodeyMood.values) {
      await tester.pumpWidget(_app(Codey(mood: mood)));

      expect(
        tester.getSemantics(find.byType(Codey)),
        isSemantics(label: 'CODEy, ${mood.name}', isImage: true),
      );
    }
    semantics.dispose();
  });

  testWidgets('idle: the cursor blinks at 1 Hz and the eyes every 3 seconds',
      (tester) async {
    await tester.pumpWidget(_app(const Codey(mood: CodeyMood.idle)));
    expect(_pose(tester).cursorOn, isTrue);

    await tester.pump(codeyCursorFlip);
    expect(_pose(tester).cursorOn, isFalse);
    await tester.pump(codeyCursorFlip);
    expect(_pose(tester).cursorOn, isTrue);
    expect(_pose(tester).progress, 0);

    // 3 seconds in, a blink starts.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 80));
    expect(_pose(tester).progress, greaterThan(0));

    await tester.pump(codeyBlinkLength);
    expect(_pose(tester).progress, 0);
  });

  testWidgets('happy holds still', (tester) async {
    await tester.pumpWidget(_app(const Codey(mood: CodeyMood.happy)));
    await tester.pump(const Duration(seconds: 4));

    expect(_pose(tester).progress, 0);
    expect(_pose(tester).cursorOn, isTrue);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('celebrating plays once, then rests', (tester) async {
    await tester.pumpWidget(_app(const Codey(mood: CodeyMood.celebrating)));
    await tester.pump(const Duration(milliseconds: 1200));
    expect(_pose(tester).progress, closeTo(0.5, 0.05));

    await tester.pumpAndSettle();

    expect(_pose(tester).progress, 0);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a new mood starts its own motion', (tester) async {
    await tester.pumpWidget(_app(const Codey(mood: CodeyMood.happy)));
    await tester.pumpWidget(_app(const Codey(mood: CodeyMood.celebrating)));
    await tester.pump(const Duration(milliseconds: 600));

    expect(_pose(tester).mood, CodeyMood.celebrating);
    expect(_pose(tester).progress, greaterThan(0));
  });

  testWidgets('with reduced motion every mood holds its still pose',
      (tester) async {
    for (final mood in CodeyMood.values) {
      await tester.pumpWidget(_app(Codey(mood: mood), reduceMotion: true));
      await tester.pump(const Duration(seconds: 4));

      expect(_pose(tester).progress, 0, reason: mood.name);
      expect(_pose(tester).cursorOn, isTrue, reason: mood.name);
      expect(tester.binding.hasScheduledFrame, isFalse, reason: mood.name);
    }
  });

  testWidgets('paints every mood in every theme, small and large',
      (tester) async {
    final semantics = tester.ensureSemantics();
    for (final choice in ThemeChoice.values) {
      for (final mood in CodeyMood.values) {
        for (final size in [40.0, 160.0]) {
          final reason = '${choice.label} ${mood.name} $size';
          await tester
              .pumpWidget(_app(Codey(mood: mood, size: size), theme: choice));
          await tester.pump(const Duration(milliseconds: 600));

          expect(tester.takeException(), isNull, reason: reason);
          expect(tester.getSize(_paint), Size(size, size * codeyAspect),
              reason: reason);
          expect(_pose(tester).mood, mood, reason: reason);
          expect(
            tester.getSemantics(find.byType(Codey)),
            isSemantics(label: 'CODEy, ${mood.name}', isImage: true),
            reason: reason,
          );
        }
      }
    }
    semantics.dispose();
  });

  for (final choice in ThemeChoice.values) {
    test('${choice.label}: the face reaches WCAG AA and the shape shows', () {
      final palette = AppPalette.forChoice(choice);
      final colors = CodeyColors.of(palette);

      expect(
          contrastRatio(colors.face, colors.screen), greaterThanOrEqualTo(4.5));
      final shape = math.max(
        contrastRatio(colors.shell, palette.bgMid),
        contrastRatio(colors.outline, palette.bgMid),
      );
      expect(shape, greaterThanOrEqualTo(3));
    });
  }
}
