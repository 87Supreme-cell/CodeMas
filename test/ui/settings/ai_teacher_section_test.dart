import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/ai_provider.dart';
import 'package:reading_good_code/utils/result.dart';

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

  testWidgets('the key note follows Remember this key', (tester) async {
    await tester.pumpWidget(testApp());
    await _openSettings(tester);
    await _tap(tester, _key('ai-add-provider'));

    Text note() => tester.widget<Text>(_key('provider-key-note'));
    expect(
        note().data,
        'Your key is stored in this browser and sent only to '
        'Anthropic (Claude).');
    await _tap(tester, _key('provider-remember'));
    expect(
        note().data,
        'Your key is kept only for this visit and sent only to '
        'Anthropic (Claude).');
  });

  testWidgets('choosing another preset clears the typed key', (tester) async {
    await tester.pumpWidget(testApp());
    await _openSettings(tester);
    await _tap(tester, _key('ai-add-provider'));
    await tester.enterText(_key('provider-key'), 'sk-ant-1');
    await tester.pumpAndSettle();

    await _tap(tester, _key('provider-preset'));
    await _tap(tester, find.text('OpenAI').last);
    final field = tester.widget<TextField>(_key('provider-key'));
    expect(field.controller!.text, isEmpty);
  });

  Future<void> saveWith(WidgetTester tester, Exception error) async {
    final providers = FakeAiProviderRepository()
      ..saveResult = Result.error(error);
    await tester.pumpWidget(testApp(aiProviders: providers));
    await _openSettings(tester);
    await _tap(tester, _key('ai-add-provider'));
    await tester.enterText(_key('provider-key'), 'sk-ant-1');
    await tester.pumpAndSettle();
    await _tap(tester, _key('provider-save'));
  }

  testWidgets('a failed save says so without an exception name',
      (tester) async {
    await saveWith(tester, Exception('disk full'));
    final text = tester.widget<Text>(_key('provider-save-error'));
    expect(text.data, "Couldn't save. Please try again.");
  });

  testWidgets('a save refused as invalid shows the reason', (tester) async {
    await saveWith(tester, const FormatException('Bad address'));
    final text = tester.widget<Text>(_key('provider-save-error'));
    expect(text.data, "Couldn't save: Bad address");
  });

  testWidgets('the active provider is announced as selected', (tester) async {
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

    expect(tester.getSemantics(_key('ai-provider-p1')),
        isSemantics(isSelected: true));
    expect(tester.getSemantics(_key('ai-provider-p2')),
        isSemantics(isSelected: false));
  });
}
