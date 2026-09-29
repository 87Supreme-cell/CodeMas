import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/ai_provider.dart';

import '../../testing/app.dart';
import '../../testing/fakes.dart';

Finder _key(String key) => find.byKey(ValueKey(key));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openSettings(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await _tap(tester, _key('settings-button'));
  await tester.ensureVisible(_key('settings-ai'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('add an Ollama provider, fetch a model and save it',
      (tester) async {
    final providers = FakeAiProviderRepository();
    await tester.pumpWidget(testApp(aiProviders: providers));
    await _openSettings(tester);

    await _tap(tester, _key('ai-add-provider'));
    await _tap(tester, _key('provider-preset'));
    await _tap(tester, find.text('Ollama (on this computer)').last);
    expect(_key('provider-key'), findsNothing);
    expect(_key('provider-tip'), findsOneWidget);

    await _tap(tester, _key('provider-fetch-models'));
    await _tap(tester, _key('model-model-b'));
    await _tap(tester, _key('provider-test'));
    expect(find.text('Connected. The model answered.'), findsOneWidget);
    await _tap(tester, _key('provider-save'));

    final saved = providers.providers.single;
    expect(saved.presetId, ProviderPresetId.ollama);
    expect(saved.model, 'model-b');
    expect(_key('ai-provider-${saved.id}'), findsOneWidget);
  });

  testWidgets('a cloud provider shows the key note and needs a key',
      (tester) async {
    await tester.pumpWidget(testApp());
    await _openSettings(tester);
    await _tap(tester, _key('ai-add-provider'));

    expect(_key('provider-key-note'), findsOneWidget);
    expect(find.text('Enter your API key'), findsOneWidget);
    final save = tester.widget<FilledButton>(_key('provider-save'));
    expect(save.onPressed, isNull);
  });

  testWidgets('switch the active provider and remove one', (tester) async {
    final providers = FakeAiProviderRepository(providers: [
      sampleProvider,
      const AiProvider(
        id: 'p2',
        presetId: ProviderPresetId.lmStudio,
        name: 'LM Studio',
        baseUrl: 'http://localhost:1234/v1',
        model: 'qwen',
      ),
    ]);
    await tester.pumpWidget(testApp(aiProviders: providers));
    await _openSettings(tester);

    await _tap(tester, _key('ai-provider-p2'));
    expect(providers.active?.id, 'p2');
    await _tap(tester, _key('ai-remove-p1'));
    await _tap(tester, _key('confirm-remove'));
    expect(providers.providers.map((p) => p.id), ['p2']);
  });
}
