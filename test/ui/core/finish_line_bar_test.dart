import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/core/ui/finish_line_bar.dart';

void main() {
  testWidgets('says how many steps are done, as text and as a bar',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(ThemeChoice.fallback),
      home: const Scaffold(
        body: FinishLineBar(
          key: ValueKey('bar'),
          stepsDone: 4,
          stepCount: 9,
        ),
      ),
    ));

    expect(find.text('4 of 9 steps to the finish'), findsOneWidget);
    final bar = tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(bar.value, closeTo(4 / 9, 0.001));
    expect(
      tester.getSemantics(find.byKey(const ValueKey('bar'))),
      isSemantics(label: '4 of 9 steps to the finish', value: '44%'),
    );
    semantics.dispose();
  });

  testWidgets('no steps is an empty bar, not a division by zero',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(ThemeChoice.fallback),
      home: const Scaffold(body: FinishLineBar(stepsDone: 0, stepCount: 0)),
    ));

    final bar = tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(bar.value, 0);
  });
}
