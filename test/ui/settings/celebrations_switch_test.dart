import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../testing/app.dart';
import '../../testing/reward_fakes.dart';

Finder get _switch => find.byKey(const ValueKey('settings-celebrations'));

Future<void> _openSettings(
    WidgetTester tester, FakeRewardsRepository rewards) async {
  await tester.pumpWidget(testApp(rewards: rewards));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('settings-button')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Celebrations is on by default and can be switched off',
      (tester) async {
    final rewards = FakeRewardsRepository();
    await _openSettings(tester, rewards);

    expect(find.text('Celebrations'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(_switch).value, isTrue);

    await tester.tap(_switch);
    await tester.pumpAndSettle();

    expect(tester.widget<SwitchListTile>(_switch).value, isFalse);
    expect(rewards.isOn, isFalse);
  });

  testWidgets('shows the saved choice', (tester) async {
    await _openSettings(tester, FakeRewardsRepository(isOn: false));

    expect(tester.widget<SwitchListTile>(_switch).value, isFalse);
  });
}
