import 'package:http/http.dart' as http;

import '../../../domain/models/ai_provider.dart';
import 'anthropic_client.dart';
import 'chat_client.dart';
import 'http_client.dart';
import 'openai_compatible_client.dart';

/// Builds the right [ChatClient] for a saved provider, sharing one HTTP
/// client between them.
class ChatClientFactory {
  ChatClientFactory({http.Client? httpClient})
      : _http = httpClient ?? createHttpClient();

  final http.Client _http;

  ChatClient clientFor(AiProvider provider, {String? apiKey}) =>
      switch (provider.adapter) {
        ChatAdapter.anthropic => AnthropicClient(
            httpClient: _http,
            baseUrl: provider.baseUrl,
            model: provider.model,
            apiKey: apiKey ?? '',
          ),
        ChatAdapter.openAiCompatible => OpenAiCompatibleClient(
            httpClient: _http,
            baseUrl: provider.baseUrl,
            model: provider.model,
            apiKey: apiKey,
            isLocal: provider.isLocal,
            isOpenAi: _isOpenAi(provider),
          ),
      };

  static bool _isOpenAi(AiProvider provider) =>
      provider.presetId == ProviderPresetId.openAi ||
      Uri.tryParse(provider.baseUrl.trim())?.host == 'api.openai.com';
}
