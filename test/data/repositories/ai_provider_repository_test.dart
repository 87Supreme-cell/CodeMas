import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reading_good_code/data/repositories/ai_provider/ai_provider_repository_local.dart';
import 'package:reading_good_code/data/services/ai/ai_provider_service.dart';
import 'package:reading_good_code/data/services/ai/chat_client_factory.dart';
import 'package:reading_good_code/domain/models/ai_provider.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/utils/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _ollama = AiProvider(
  id: 'p1',
  presetId: ProviderPresetId.ollama,
  name: 'Ollama',
  baseUrl: 'http://localhost:11434/v1',
  model: 'llama3.2',
);
const _groq = AiProvider(
  id: 'p2',
  presetId: ProviderPresetId.groq,
  name: 'Groq',
  baseUrl: 'https://api.groq.com/openai/v1',
  model: 'llama-3.1-8b-instant',
);

http.StreamedResponse _sse(String text) => http.StreamedResponse(
      Stream.value(utf8.encode('data: {"choices":[{"delta":{"content":'
          '"$text"}}]}\n\ndata: [DONE]\n\n')),
      200,
      headers: {'content-type': 'text/event-stream'},
    );

Future<(AiProviderRepositoryLocal, SharedPreferences)> _repository({
  Map<String, Object> saved = const {},
  http.Client? client,
}) async {
  SharedPreferences.setMockInitialValues(saved);
  final prefs = await SharedPreferences.getInstance();
  final repository = AiProviderRepositoryLocal(
    service: AiProviderService(prefs),
    clients: ChatClientFactory(
      httpClient: client ?? MockClient.streaming((_, __) async => _sse('ok')),
    ),
  );
  return (repository, prefs);
}

void main() {
  test('the first saved provider becomes active and its key is remembered',
      () async {
    final (repository, prefs) = await _repository();
    await repository.save(_groq, key: 'gsk-1');
    expect(repository.active?.id, 'p2');
    expect(repository.keyFor('p2'), 'gsk-1');
    expect(prefs.getString('ai.key.p2'), 'gsk-1');
  });

  test('a session-only key stays in memory, not in preferences', () async {
    final (repository, prefs) = await _repository();
    await repository.save(_groq.copyWith(rememberKey: false), key: 'gsk-1');
    expect(repository.keyFor('p2'), 'gsk-1');
    expect(prefs.getString('ai.key.p2'), isNull);
  });

  test('switching a remembered key to session-only removes it from storage',
      () async {
    final (repository, prefs) = await _repository();
    await repository.save(_groq, key: 'gsk-1');
    await repository.save(_groq.copyWith(rememberKey: false));
    expect(repository.keyFor('p2'), 'gsk-1');
    expect(prefs.getString('ai.key.p2'), isNull);
  });

  test('switching a session-only key to remembered moves it into storage',
      () async {
    final (repository, prefs) = await _repository();
    await repository.save(_groq.copyWith(rememberKey: false), key: 'gsk-1');
    expect(prefs.getString('ai.key.p2'), isNull);
    await repository.save(_groq.copyWith(rememberKey: true));
    expect(prefs.getString('ai.key.p2'), 'gsk-1');
    expect(repository.keyFor('p2'), 'gsk-1');
  });

  test('a new repository reads the saved providers and active one', () async {
    final (first, prefs) = await _repository();
    await first.save(_ollama);
    await first.save(_groq, key: 'gsk-1');
    await first.setActive('p2');
    final second = AiProviderRepositoryLocal(
      service: AiProviderService(prefs),
      clients: ChatClientFactory(
          httpClient: MockClient((_) async => http.Response('', 200))),
    );
    expect(second.providers.map((p) => p.id), ['p1', 'p2']);
    expect(second.active?.id, 'p2');
    expect(second.keyFor('p2'), 'gsk-1');
  });

  test('removing the active provider makes the first remaining one active',
      () async {
    final (repository, prefs) = await _repository();
    await repository.save(_ollama);
    await repository.save(_groq, key: 'gsk-1');
    await repository.setActive('p2');
    await repository.remove('p2');
    expect(repository.providers.map((p) => p.id), ['p1']);
    expect(repository.active?.id, 'p1');
    expect(prefs.getString('ai.key.p2'), isNull);
  });

  test('forgetKey removes the key', () async {
    final (repository, _) = await _repository();
    await repository.save(_groq, key: 'gsk-1');
    await repository.forgetKey('p2');
    expect(repository.hasKey('p2'), isFalse);
  });

  test('an unreadable saved list is ignored', () async {
    final (repository, _) =
        await _repository(saved: {'ai.providers': 'not json'});
    expect(repository.providers, isEmpty);
    expect(repository.active, isNull);
  });

  test('testConnection succeeds when the model answers', () async {
    final (repository, _) = await _repository();
    expect(await repository.testConnection(_ollama), isA<Ok<void>>());
  });

  test('testConnection needs a key for a key-only preset', () async {
    final (repository, _) = await _repository();
    final result = await repository.testConnection(_groq);
    expect((result as Error<void>).error, isA<KeyMissing>());
  });

  test('testConnection reports the provider error', () async {
    final (repository, _) = await _repository(
      client: MockClient.streaming((_, __) async =>
          http.StreamedResponse(Stream.value(utf8.encode('{}')), 401)),
    );
    final result = await repository.testConnection(_groq, key: 'bad');
    expect((result as Error<void>).error, isA<KeyRejected>());
  });
}
