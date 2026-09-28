import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/core/ui/glass_panel.dart';

void main() {
  // A live backdrop blur is recomputed on every frame anything on screen
  // moves (a page slide, a spinner, a scroll). With a dozen panels on the
  // landing page that stalled frames on the web, which read as jitter
  // between menus. The background behind the panels has no sharp detail,
  // so a tint looks the same without the per-frame cost.
  testWidgets('a glass panel draws a tint without a live backdrop blur',
      (tester) async {
    for (final choice in ThemeChoice.values) {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.build(choice),
        home: const Scaffold(body: GlassPanel(child: Text('Hi'))),
      ));

      expect(find.byType(BackdropFilter), findsNothing, reason: choice.name);
      expect(find.text('Hi'), findsOneWidget);
    }
  });
}
