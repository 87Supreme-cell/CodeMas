import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/ai_provider.dart';

void main() {
  const provider = AiProvider(
    id: 'p1',
    presetId: ProviderPresetId.ollama,
    name: 'Ollama',
    baseUrl: 'http://localhost:11434/v1',
    model: 'llama3.2',
    rememberKey: false,
  );

  test('round-trips through JSON', () {
    final copy = AiProvider.fromJson(provider.toJson());
    expect(copy.toJson(), provider.toJson());
  });

  test('rejects JSON with a missing field or an unknown preset', () {
    expect(() => AiProvider.fromJson({'id': 'p1'}), throwsFormatException);
    expect(
      () => AiProvider.fromJson({...provider.toJson(), 'preset': 'nope'}),
      throwsFormatException,
    );
  });

  test('a local preset or a localhost custom URL counts as local', () {
    expect(provider.isLocal, isTrue);
    const custom = AiProvider(
      id: 'p2',
      presetId: ProviderPresetId.custom,
      name: 'Mine',
      baseUrl: 'http://127.0.0.1:8080/v1',
      model: 'm',
    );
    expect(custom.isLocal, isTrue);
    expect(
      custom.copyWith(baseUrl: 'https://example.com/v1').isLocal,
      isFalse,
    );
  });

  test('every preset is listed once, and Anthropic defaults to Haiku', () {
    expect(
      providerPresets.map((p) => p.id).toSet(),
      ProviderPresetId.values.toSet(),
    );
    expect(providerPresets, hasLength(ProviderPresetId.values.length));
    final anthropic = presetFor(ProviderPresetId.anthropic);
    expect(anthropic.defaultModel, 'claude-haiku-4-5');
    expect(anthropic.suggestedModels, contains('claude-sonnet-5'));
    expect(anthropic.adapter, ChatAdapter.anthropic);
  });

  test('keys: cloud presets need one, local ones take none', () {
    expect(presetFor(ProviderPresetId.openRouter).keyRule, KeyRule.required);
    expect(presetFor(ProviderPresetId.ollama).keyRule, KeyRule.none);
    expect(presetFor(ProviderPresetId.custom).keyRule, KeyRule.optional);
  });
}
