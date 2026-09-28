import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/core/ui/themed_background.dart';

void main() {
  // The background sits behind every screen, so an image filter on it is
  // re-applied on every frame anything moves. Soft radial gradients give
  // the same soft shapes for free.
  testWidgets('the background draws its soft shapes without image filters',
      (tester) async {
    for (final choice in ThemeChoice.values) {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.build(choice),
        home: const ThemedBackground(child: Text('Hi')),
      ));

      expect(find.byType(ImageFiltered), findsNothing, reason: choice.name);
      expect(find.text('Hi'), findsOneWidget);
    }
  });
}
