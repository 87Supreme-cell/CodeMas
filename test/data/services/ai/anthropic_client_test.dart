import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reading_good_code/data/services/ai/anthropic_client.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/utils/result.dart';

http.StreamedResponse _sse(List<(String, String)> events) =>
    http.StreamedResponse(
      Stream.fromIterable([
        for (final (name, data) in events)
          utf8.encode('event: $name\ndata: $data\n\n'),
      ]),
      200,
      headers: {'content-type': 'text/event-stream; charset=utf-8'},
    );

AnthropicClient _client(http.Client mock,
        {String model = 'claude-haiku-4-5'}) =>
    AnthropicClient(
      httpClient: mock,
      baseUrl: 'https://api.anthropic.com',
      model: model,
      apiKey: 'sk-ant-test',
    );

const _turns = [
  ChatTurn(ChatRole.user, 'Why?'),
  ChatTurn(ChatRole.assistant, 'Because.'),
  ChatTurn(ChatRole.user, 'And?'),
];

const _delta = '{"type":"content_block_delta","index":0,'
    '"delta":{"type":"text_delta","text":"';

void main() {
  test('streams text deltas with the browser-access headers', () async {
    late http.BaseRequest sent;
    late Map<String, Object?> body;
    final mock = MockClient.streaming((request, bodyStream) async {
      sent = request;
      body =
          jsonDecode(await bodyStream.bytesToString()) as Map<String, Object?>;
      return _sse([
        ('message_start', '{"type":"message_start","message":{"id":"m"}}'),
        ('content_block_delta', '${_delta}Hel"}}'),
        ('ping', '{"type":"ping"}'),
        ('content_block_delta', '${_delta}lo"}}'),
        ('message_stop', '{"type":"message_stop"}'),
      ]);
    });

    final events = await _client(mock)
        .streamReply(system: 'Rules', turns: _turns)
        .toList();

    expect(events.whereType<ReplyText>().map((e) => e.text).join(), 'Hello');
    expect(sent.url.toString(), 'https://api.anthropic.com/v1/messages');
    expect(sent.headers['x-api-key'], 'sk-ant-test');
    expect(sent.headers['anthropic-version'], '2023-06-01');
    expect(sent.headers['anthropic-dangerous-direct-browser-access'], 'true');
    expect(body['model'], 'claude-haiku-4-5');
    expect(body['system'], 'Rules');
    expect(body['stream'], true);
    expect(body['max_tokens'], 1024);
    expect(body['thinking'], {'type': 'disabled'});
    expect(body['messages'], [
      {'role': 'user', 'content': 'Why?'},
      {'role': 'assistant', 'content': 'Because.'},
      {'role': 'user', 'content': 'And?'},
    ]);
  });

  test('leaves thinking unset for other model families', () async {
    late Map<String, Object?> body;
    final mock = MockClient.streaming((_, bodyStream) async {
      body =
          jsonDecode(await bodyStream.bytesToString()) as Map<String, Object?>;
      return _sse([]);
    });
    await _client(mock, model: 'claude-opus-5')
        .streamReply(system: 'Rules', turns: _turns)
        .toList();
    expect(body.containsKey('thinking'), isFalse);
  });

  test('a rate-limit error event is RateLimited; others are BadResponse',
      () async {
    for (final (type, matcher) in [
      ('rate_limit_error', isA<RateLimited>()),
      ('overloaded_error', isA<BadResponse>()),
    ]) {
      final mock = MockClient.streaming((_, __) async => _sse([
            (
              'error',
              '{"type":"error","error":{"type":"$type","message":"busy"}}'
            ),
          ]));
      final events =
          await _client(mock).streamReply(system: 'R', turns: _turns).toList();
      expect(events.single,
          isA<ReplyFailed>().having((e) => e.error, 'error', matcher));
    }
  });

  test('reads a whole JSON reply when not streamed', () async {
    final mock = MockClient.streaming((_, __) async => http.StreamedResponse(
          Stream.value(utf8.encode('{"content":[{"type":"text","text":"Hi "},'
              '{"type":"text","text":"there"}]}')),
          200,
          headers: {'content-type': 'application/json'},
        ));
    final events =
        await _client(mock).streamReply(system: 'R', turns: _turns).toList();
    expect(events.single,
        isA<ReplyText>().having((e) => e.text, 'text', 'Hi there'));
  });

  test('listModels reads /v1/models with the same headers', () async {
    late http.Request asked;
    final mock = MockClient((request) async {
      asked = request;
      return http.Response(
          '{"data":[{"id":"claude-sonnet-5"},{"id":"claude-haiku-4-5"}]}', 200);
    });
    final result = await _client(mock).listModels();
    expect(asked.url.toString(), 'https://api.anthropic.com/v1/models');
    expect(asked.headers['x-api-key'], 'sk-ant-test');
    expect((result as Ok<List<String>>).value,
        ['claude-haiku-4-5', 'claude-sonnet-5']);
  });

  test(
      'a bad baseUrl makes streamReply yield exactly one ReplyFailed(BadResponse) with detail "invalid server address"',
      () async {
    final mock = MockClient((request) async {
      throw Exception('should not be called');
    });
    final client = AnthropicClient(
      httpClient: mock,
      baseUrl: 'http://localhost:abc',
      model: 'claude-haiku-4-5',
      apiKey: 'sk-ant-test',
    );
    final events =
        await client.streamReply(system: 'R', turns: _turns).toList();
    expect(events, hasLength(1));
    expect(
      events.single,
      isA<ReplyFailed>()
          .having((e) => e.error, 'error', isA<BadResponse>())
          .having(
            (e) => (e.error as BadResponse).detail,
            'detail',
            'invalid server address',
          ),
    );
  });
}
