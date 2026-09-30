import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/core/ui/codey.dart';
import 'package:reading_good_code/ui/teacher/widgets/help_sheet.dart';

import '../../testing/app.dart';
import 'demo_help.dart';

void main() {
  testWidgets('the Ask the teacher sheet has an idle CODEy in its header',
      (tester) async {
    setScreenSize(tester, const Size(800, 1600));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(ThemeChoice.fallback),
      home: const Scaffold(
        body: AskTeacherButton(section: demoSection, help: demoHelp),
      ),
    ));
    await tester.tap(find.byKey(const ValueKey('ask-teacher-demo.code')));
    await tester.pumpAndSettle();

    final codey = tester.widget<Codey>(find.descendant(
      of: find.byKey(const ValueKey('help-sheet')),
      matching: find.byType(Codey),
    ));
    expect(codey.mood, CodeyMood.idle);
    expect(codey.size, 40);
  });
}
