import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../domain/models/chat.dart';
import '../../../utils/result.dart';
import 'chat_client.dart';
import 'reply_stream.dart';
import 'sse_decoder.dart';

const String anthropicVersion = '2023-06-01';

/// Anthropic's Messages API, called straight from the browser. There is no
/// official Dart SDK, so this is plain HTTP.
class AnthropicClient implements ChatClient {
  AnthropicClient({
    required http.Client httpClient,
    required String baseUrl,
    required String model,
    required String apiKey,
    Duration idleTimeout = replyIdleTimeout,
  })  : _http = httpClient,
        _baseUrl = baseUrl,
        _model = model,
        _apiKey = apiKey,
        _idleTimeout = idleTimeout;

  final http.Client _http;
  final String _baseUrl;
  final String _model;
  final String _apiKey;
  final Duration _idleTimeout;

  Map<String, String> get _headers => {
        'content-type': 'application/json',
        'x-api-key': _apiKey,
        'anthropic-version': anthropicVersion,
        // Anthropic refuses browser calls without this opt-in.
        'anthropic-dangerous-direct-browser-access': 'true',
      };

  /// Haiku and Sonnet accept thinking turned off, which keeps these short
  /// answers cheap. Other families (Opus 5.5, Fable) reject it, so they get
  /// no `thinking` field at all.
  bool get _canDisableThinking =>
      _model.startsWith('claude-haiku-') || _model.startsWith('claude-sonnet-');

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
          endpoint(_baseUrl, '/v1/messages'),
          abortTrigger: abortTrigger,
        )
          ..headers.addAll(_headers)
          ..body = jsonEncode({
            'model': _model,
            'max_tokens': answerMaxTokens,
            'stream': true,
            'system': system,
            if (_canDisableThinking) 'thinking': {'type': 'disabled'},
            'messages': [
              for (final turn in turns)
                {'role': turn.role.name, 'content': turn.text},
            ],
          });
        return request;
      },
      isLocal: false,
      fromEvent: _fromEvent,
      fromWholeBody: _fromWholeBody,
      idleTimeout: _idleTimeout,
    );
  }

  static ReplyEvent? _fromEvent(SseEvent event) =>
      switch (jsonDecode(event.data)) {
        {
          'type': 'content_block_delta',
          'delta': {'type': 'text_delta', 'text': final String text},
        } =>
          ReplyText(text),
        {'type': 'error', 'error': {'type': 'rate_limit_error'}} =>
          const ReplyFailed(RateLimited()),
        {'type': 'error', 'error': {'message': final String message}} =>
          ReplyFailed(BadResponse(message)),
        _ => null,
      };

  static String? _fromWholeBody(Object? json) {
    if (json case {'content': final List<Object?> blocks}) {
      final text = [
        for (final block in blocks)
          if (block case {'type': 'text', 'text': final String part}) part,
      ].join();
      return text.isEmpty ? null : text;
    }
    return null;
  }

  @override
  Future<Result<List<String>>> listModels() async {
    final result = await getJson(
      client: _http,
      buildUri: () => endpoint(_baseUrl, '/v1/models'),
      headers: _headers,
      isLocal: false,
    );
    return switch (result) {
      Ok(:final value) => Result.ok(modelIds(value)),
      Error(:final error) => Result.error(error),
    };
  }
}
