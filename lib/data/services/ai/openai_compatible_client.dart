import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../domain/models/chat.dart';
import '../../../utils/result.dart';
import 'chat_client.dart';
import 'reply_stream.dart';
import 'sse_decoder.dart';

/// The chat-completions API that OpenAI, Gemini's OpenAI endpoint,
/// OpenRouter, Groq, Ollama, LM Studio and llama.cpp's server all speak.
class OpenAiCompatibleClient implements ChatClient {
  OpenAiCompatibleClient({
    required http.Client httpClient,
    required String baseUrl,
    required String model,
    required bool isLocal,
    String? apiKey,
    bool isOpenAi = false,
    Duration idleTimeout = replyIdleTimeout,
  })  : _http = httpClient,
        _baseUrl = baseUrl,
        _model = model,
        _isLocal = isLocal,
        _apiKey = apiKey,
        _isOpenAi = isOpenAi,
        _idleTimeout = idleTimeout;

  final http.Client _http;
  final String _baseUrl;
  final String _model;
  final bool _isLocal;
  final String? _apiKey;

  /// OpenAI's own API, whose GPT-5 models reject `max_tokens`: it gets
  /// `max_completion_tokens` and low reasoning effort instead.
  final bool _isOpenAi;
  final Duration _idleTimeout;

  Map<String, String> get _headers => {
        'content-type': 'application/json',
        if (_apiKey case final key? when key.isNotEmpty)
          'authorization': 'Bearer $key',
      };

  @override
  Stream<ReplyEvent> streamReply({
    required String system,
    required List<ChatTurn> turns,
  }) {
    return replyStream(
      client: _http,
      buildRequest: (abortTrigger) {
        final request = http.AbortableRequest(
          'POST',
          endpoint(_baseUrl, '/chat/completions'),
          abortTrigger: abortTrigger,
        )
          ..headers.addAll(_headers)
          ..body = jsonEncode({
            'model': _model,
            'stream': true,
            if (_isOpenAi) ...{
              'max_completion_tokens': answerMaxTokens,
              'reasoning_effort': 'low',
            } else
              'max_tokens': answerMaxTokens,
            'messages': [
              {'role': 'system', 'content': system},
              for (final turn in turns)
                {'role': turn.role.name, 'content': turn.text},
            ],
          });
        return request;
      },
      isLocal: _isLocal,
      fromEvent: _fromEvent,
      fromWholeBody: _fromWholeBody,
      idleTimeout: _idleTimeout,
    );
  }

  static ReplyEvent? _fromEvent(SseEvent event) {
    if (event.data.trim() == '[DONE]') return null;
    final json = jsonDecode(event.data);
    if (json case {'error': {'message': final String message}}) {
      return ReplyFailed(BadResponse(message));
    }
    if (json case {'choices': [{'delta': {'content': final String text}}, ...]}
        when text.isNotEmpty) {
      return ReplyText(text);
    }
    return null;
  }

  static String? _fromWholeBody(Object? json) => switch (json) {
        {'choices': [{'message': {'content': final String text}}, ...]}
            when text.isNotEmpty =>
          text,
        _ => null,
      };

  @override
  Future<Result<List<String>>> listModels() async {
    final result = await getJson(
      client: _http,
      buildUri: () => endpoint(_baseUrl, '/models'),
      headers: _headers,
      isLocal: _isLocal,
    );
    return switch (result) {
      Ok(:final value) => Result.ok(modelIds(value)),
      Error(:final error) => Result.error(error),
    };
  }
}
