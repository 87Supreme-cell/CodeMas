import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reading_good_code/data/services/ai/chat_client_factory.dart';
import 'package:reading_good_code/domain/models/ai_provider.dart';
import 'package:reading_good_code/domain/models/chat.dart';

Future<Map<String, Object?>> _bodyFor(AiProvider provider) async {
  late Map<String, Object?> body;
  final mock = MockClient.streaming((_, bodyStream) async {
    body = jsonDecode(await bodyStream.bytesToString()) as Map<String, Object?>;
    return http.StreamedResponse(
      Stream.value(utf8.encode('data: [DONE]\n\n')),
      200,
      headers: {'content-type': 'text/event-stream'},
    );
  });
  await ChatClientFactory(httpClient: mock)
      .clientFor(provider, apiKey: 'sk-test')
      .streamReply(
          system: 'Rules',
          turns: const [ChatTurn(ChatRole.user, 'Why?')]).toList();
  return body;
}

AiProvider _provider(ProviderPresetId presetId, String baseUrl) => AiProvider(
      id: 'p1',
      presetId: presetId,
      name: 'Test',
      baseUrl: baseUrl,
      model: 'm1',
    );

void main() {
  test('the OpenAI preset sends max_completion_tokens', () async {
    final body = await _bodyFor(
        _provider(ProviderPresetId.openAi, 'https://proxy.example.com/v1'));
    expect(body['max_completion_tokens'], 1024);
    expect(body['reasoning_effort'], 'low');
    expect(body.containsKey('max_tokens'), isFalse);
  });

  test('a custom provider on api.openai.com sends max_completion_tokens',
      () async {
    final body = await _bodyFor(
        _provider(ProviderPresetId.custom, 'https://api.openai.com/v1/'));
    expect(body['max_completion_tokens'], 1024);
    expect(body.containsKey('max_tokens'), isFalse);
  });

  test('other OpenAI-compatible servers send max_tokens', () async {
    final body = await _bodyFor(
        _provider(ProviderPresetId.groq, 'https://api.groq.com/openai/v1'));
    expect(body['max_tokens'], 1024);
    expect(body.containsKey('max_completion_tokens'), isFalse);
  });
}
