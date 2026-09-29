import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/ai_provider.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/ui/settings/view_models/provider_form_viewmodel.dart';
import 'package:reading_good_code/utils/result.dart';

import '../../testing/fakes.dart';

ProviderFormViewModel _form(FakeAiProviderRepository repository,
    {AiProvider? editing}) {
  final form = ProviderFormViewModel(repository: repository, editing: editing);
  addTearDown(form.dispose);
  return form;
}

void main() {
  test('starts on Anthropic with Haiku and asks for a key', () {
    final form = _form(FakeAiProviderRepository());
    expect(form.preset.id, ProviderPresetId.anthropic);
    expect(form.model, 'claude-haiku-4-5');
    expect(form.showsKey, isTrue);
    expect(form.showsBaseUrl, isFalse);
    expect(form.problem, 'Enter your API key');
  });

  test('choosing a local preset fills its URL and needs no key', () {
    final form = _form(FakeAiProviderRepository())
      ..choosePreset(ProviderPresetId.ollama);
    expect(form.baseUrl, 'http://localhost:11434/v1');
    expect(form.showsKey, isFalse);
    expect(form.showsBaseUrl, isTrue);
    expect(form.problem, 'Enter a model name, or use Fetch models');
    form.setModel('llama3.2');
    expect(form.problem, isNull);
  });

  test('the GGUF preset is not offered in the form', () {
    expect(
      ProviderFormViewModel.choosablePresets.map((p) => p.id),
      isNot(contains(ProviderPresetId.huggingFaceGguf)),
    );
  });

  test('rejects a base URL that is not http or https', () {
    final form = _form(FakeAiProviderRepository())
      ..choosePreset(ProviderPresetId.custom)
      ..setModel('m')
      ..setBaseUrl('ftp://x');
    expect(form.problem, startsWith('Enter a web address'));
  });

  test('Fetch models fills the model list', () async {
    final form = _form(FakeAiProviderRepository())
      ..choosePreset(ProviderPresetId.ollama);
    await form.fetchModels.execute();
    expect(form.models, ['model-a', 'model-b']);
  });

  test('save stores the provider and key with a stable id', () async {
    final repository = FakeAiProviderRepository();
    final form = _form(repository)..setKey(' sk-ant-1 ');
    await form.testConnection.execute();
    await form.save.execute();
    expect(form.save.completed, isTrue);
    final saved = repository.providers.single;
    expect(saved.presetId, ProviderPresetId.anthropic);
    expect(repository.keyFor(saved.id), 'sk-ant-1');
    expect(repository.keysUsed, ['sk-ant-1']);
  });

  test('editing keeps the id and changes the model', () async {
    final repository = FakeAiProviderRepository(
      providers: [sampleProvider.copyWith(model: 'old')],
    );
    final form = _form(repository, editing: repository.providers.single)
      ..setModel('new');
    await form.save.execute();
    expect(repository.providers.single.id, 'p1');
    expect(repository.providers.single.model, 'new');
  });

  test('editing with a saved key leaves it in place when left blank', () async {
    final repository = FakeAiProviderRepository(
      providers: [
        const AiProvider(
          id: 'p9',
          presetId: ProviderPresetId.anthropic,
          baseUrl: 'https://api.anthropic.com',
          name: 'Anthropic (Claude)',
          model: 'claude-haiku-4-5',
        ),
      ],
      keys: {'p9': 'sk-ant-saved'},
    );
    final form = _form(repository, editing: repository.providers.single);
    expect(form.hasSavedKey, isTrue);
    expect(form.problem, isNull);

    form.setModel('claude-sonnet-5');
    await form.save.execute();

    expect(form.save.completed, isTrue);
    expect(repository.providers.single.model, 'claude-sonnet-5');
    expect(repository.keyFor('p9'), 'sk-ant-saved');
  });

  test('a failed test connection keeps the error', () async {
    final repository = FakeAiProviderRepository()
      ..testResult = const Result.error(KeyRejected());
    final form = _form(repository)..setKey('bad');
    await form.testConnection.execute();
    expect(
        (form.testConnection.result! as Error<void>).error, isA<KeyRejected>());
  });

  test('choosing another preset drops the typed key', () async {
    final repository = FakeAiProviderRepository();
    final form = _form(repository)
      ..setKey('sk-ant-1')
      ..choosePreset(ProviderPresetId.openAi)
      ..setModel('gpt-5-mini');
    await form.testConnection.execute();
    expect(repository.keysUsed, [null]);
  });

  test('disposing while Fetch models runs does not throw', () async {
    final repository = FakeAiProviderRepository()..holdRequests = Completer();
    final form = ProviderFormViewModel(repository: repository)
      ..choosePreset(ProviderPresetId.ollama);
    final fetching = form.fetchModels.execute();
    await pumpEventQueue();
    form.dispose();
    repository.holdRequests!.complete();
    await fetching;
  });
}
