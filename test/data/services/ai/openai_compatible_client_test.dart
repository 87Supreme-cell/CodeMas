import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reading_good_code/data/services/ai/openai_compatible_client.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/utils/result.dart';

http.StreamedResponse _sse(List<String> events) => http.StreamedResponse(
      Stream.fromIterable(
          [for (final e in events) utf8.encode('data: $e\n\n')]),
      200,
      headers: {'content-type': 'text/event-stream'},
    );

OpenAiCompatibleClient _client(
  http.Client mock, {
  String? key = 'sk-test',
  bool isLocal = false,
  Duration idleTimeout = const Duration(seconds: 60),
}) =>
    OpenAiCompatibleClient(
      httpClient: mock,
      baseUrl: 'https://api.example.com/v1/',
      model: 'm1',
      apiKey: key,
      isLocal: isLocal,
      idleTimeout: idleTimeout,
    );

const _turns = [ChatTurn(ChatRole.user, 'Why?')];

Future<List<ReplyEvent>> _reply(OpenAiCompatibleClient client) =>
    client.streamReply(system: 'Rules', turns: _turns).toList();

Matcher _failedWith(Matcher error) =>
    isA<ReplyFailed>().having((e) => e.error, 'error', error);

void main() {
  test('streams text and sends the prompt, turns, model and key', () async {
    late http.BaseRequest sent;
    late Map<String, Object?> body;
    final mock = MockClient.streaming((request, bodyStream) async {
      sent = request;
      body =
          jsonDecode(await bodyStream.bytesToString()) as Map<String, Object?>;
      return _sse([
        '{"choices":[{"delta":{"content":"Hel"}}]}',
        '{"choices":[{"delta":{"role":"assistant"}}]}',
        '{"choices":[{"delta":{"content":"lo"}}]}',
        '[DONE]',
      ]);
    });

    final events = await _reply(_client(mock));

    expect(events.whereType<ReplyText>().map((e) => e.text).join(), 'Hello');
    expect(events.whereType<ReplyFailed>(), isEmpty);
    expect(sent.url.toString(), 'https://api.example.com/v1/chat/completions');
    expect(sent.headers['authorization'], 'Bearer sk-test');
    expect(body['model'], 'm1');
    expect(body['stream'], true);
    expect(body['max_tokens'], 1024);
    expect(body['messages'], [
      {'role': 'system', 'content': 'Rules'},
      {'role': 'user', 'content': 'Why?'},
    ]);
  });

  test('sends no authorization header without a key', () async {
    late http.BaseRequest sent;
    final mock = MockClient.streaming((request, _) async {
      sent = request;
      return _sse(['[DONE]']);
    });
    await _reply(_client(mock, key: null));
    expect(sent.headers.containsKey('authorization'), isFalse);
  });

  test('reads a whole JSON reply when the server does not stream', () async {
    final mock = MockClient.streaming((_, __) async => http.StreamedResponse(
          Stream.value(utf8.encode(
              '{"choices":[{"message":{"role":"assistant","content":"Hi"}}]}')),
          200,
          headers: {'content-type': 'application/json'},
        ));
    final events = await _reply(_client(mock));
    expect(events.single, isA<ReplyText>().having((e) => e.text, 'text', 'Hi'));
  });

  test('maps HTTP statuses to AI errors', () async {
    final cases = <(int, Map<String, String>, Matcher)>[
      (401, {}, isA<KeyRejected>()),
      (403, {}, isA<KeyRejected>()),
      (404, {}, isA<ModelNotFound>()),
      (
        429,
        {'retry-after': '7'},
        isA<RateLimited>().having(
            (e) => e.retryAfter, 'retryAfter', const Duration(seconds: 7)),
      ),
      (500, {}, isA<BadResponse>()),
    ];
    for (final (status, headers, matcher) in cases) {
      final mock = MockClient.streaming((_, __) async => http.StreamedResponse(
            Stream.value(utf8.encode('{}')),
            status,
            headers: headers,
          ));
      final events = await _reply(_client(mock));
      expect(events.single, _failedWith(matcher), reason: 'status $status');
    }
  });

  test('a network failure is Unreachable, marked local for local servers',
      () async {
    final mock = MockClient.streaming(
        (_, __) async => throw http.ClientException('refused'));
    final events = await _reply(_client(mock, isLocal: true));
    expect(
      events.single,
      _failedWith(isA<Unreachable>().having((e) => e.isLocal, 'isLocal', true)),
    );
  });

  test('an error event ends the reply', () async {
    final mock = MockClient.streaming((_, __) async => _sse([
          '{"choices":[{"delta":{"content":"Par"}}]}',
          '{"error":{"message":"overloaded"}}',
          '{"choices":[{"delta":{"content":"never"}}]}',
        ]));
    final events = await _reply(_client(mock));
    expect(events, hasLength(2));
    expect(events.last, _failedWith(isA<BadResponse>()));
  });

  test('no data for too long is TimedOut', () async {
    final silent = StreamController<List<int>>();
    addTearDown(silent.close);
    final mock = MockClient.streaming((_, __) async => http.StreamedResponse(
          silent.stream,
          200,
          headers: {'content-type': 'text/event-stream'},
        ));
    final events = await _reply(
        _client(mock, idleTimeout: const Duration(milliseconds: 50)));
    expect(events.single, _failedWith(isA<TimedOut>()));
  });

  test('listModels returns the ids, sorted', () async {
    late Uri asked;
    final mock = MockClient((request) async {
      asked = request.url;
      return http.Response('{"data":[{"id":"b"},{"id":"a"},{"x":1}]}', 200);
    });
    final result = await _client(mock).listModels();
    expect(asked.toString(), 'https://api.example.com/v1/models');
    expect((result as Ok<List<String>>).value, ['a', 'b']);
  });

  test('listModels maps a rejected key', () async {
    final mock = MockClient((_) async => http.Response('{}', 401));
    final result = await _client(mock).listModels();
    expect((result as Error<List<String>>).error, isA<KeyRejected>());
  });

  test('streamReply with malformed baseUrl yields BadAddress', () async {
    final mock = MockClient.streaming((_, __) async => _sse([]));
    final client = OpenAiCompatibleClient(
      httpClient: mock,
      baseUrl: 'http://localhost:abc/v1',
      model: 'm1',
      apiKey: 'sk-test',
      isLocal: false,
    );
    final events = await _reply(client);
    expect(events, hasLength(1));
    expect(
      events.single,
      _failedWith(isA<BadAddress>()),
    );
  });

  test('listModels with malformed baseUrl returns BadAddress', () async {
    final mock = MockClient((_) async => http.Response('{}', 200));
    final client = OpenAiCompatibleClient(
      httpClient: mock,
      baseUrl: 'http://localhost:abc/v1',
      model: 'm1',
      apiKey: 'sk-test',
      isLocal: false,
    );
    final result = await client.listModels();
    expect(
      (result as Error<List<String>>).error,
      isA<BadAddress>(),
    );
  });

  test('non-streaming reply with bad JSON yields unreadable reply', () async {
    final mock = MockClient.streaming((_, __) async => http.StreamedResponse(
          Stream.value(utf8.encode('not json')),
          200,
          headers: {'content-type': 'application/json'},
        ));
    final events = await _reply(_client(mock));
    expect(
      events.single,
      _failedWith(isA<BadResponse>()
          .having((e) => e.detail, 'detail', 'unreadable reply')),
    );
  });

  test('listModels with bad JSON returns unreadable reply', () async {
    final mock = MockClient((_) async => http.Response('not json', 200));
    final result = await _client(mock).listModels();
    expect(
      (result as Error<List<String>>).error,
      isA<BadResponse>().having((e) => e.detail, 'detail', 'unreadable reply'),
    );
  });

  group('token limit fields', () {
    Future<Map<String, Object?>> sentBody({required bool isOpenAi}) async {
      late Map<String, Object?> body;
      final mock = MockClient.streaming((_, bodyStream) async {
        body = jsonDecode(await bodyStream.bytesToString())
            as Map<String, Object?>;
        return _sse(['[DONE]']);
      });
      await _reply(OpenAiCompatibleClient(
        httpClient: mock,
        baseUrl: 'https://api.openai.com/v1',
        model: 'gpt-5-mini',
        apiKey: 'sk-test',
        isLocal: false,
        isOpenAi: isOpenAi,
      ));
      return body;
    }

    test('OpenAI gets max_completion_tokens and low reasoning effort',
        () async {
      final body = await sentBody(isOpenAi: true);
      expect(body['max_completion_tokens'], 1024);
      expect(body['reasoning_effort'], 'low');
      expect(body.containsKey('max_tokens'), isFalse);
    });

    test('other servers get max_tokens', () async {
      final body = await sentBody(isOpenAi: false);
      expect(body['max_tokens'], 1024);
      expect(body.containsKey('max_completion_tokens'), isFalse);
      expect(body.containsKey('reasoning_effort'), isFalse);
    });
  });

  group('aborting the request', () {
    test('cancelling before the first byte completes the abort trigger',
        () async {
      final sent = Completer<http.BaseRequest>();
      final never = Completer<http.StreamedResponse>();
      final mock = MockClient.streaming((request, _) {
        sent.complete(request);
        return never.future;
      });
      final subscription = _client(mock)
          .streamReply(system: 'Rules', turns: _turns)
          .listen((_) {});
      final request = await sent.future;
      final trigger = (request as http.Abortable).abortTrigger!;
      var aborted = false;
      unawaited(trigger.then((_) => aborted = true));

      await subscription.cancel();
      await pumpEventQueue();

      expect(aborted, isTrue);
    });

    test('a timeout completes the abort trigger', () async {
      final sent = Completer<http.BaseRequest>();
      final never = Completer<http.StreamedResponse>();
      final mock = MockClient.streaming((request, _) {
        sent.complete(request);
        return never.future;
      });
      final events =
          _reply(_client(mock, idleTimeout: const Duration(milliseconds: 50)));
      final trigger = ((await sent.future) as http.Abortable).abortTrigger!;
      var aborted = false;
      unawaited(trigger.then((_) => aborted = true));

      expect((await events).single, _failedWith(isA<TimedOut>()));
      await pumpEventQueue();
      expect(aborted, isTrue);
    });

    test('a finished reply does not abort', () async {
      late http.BaseRequest sent;
      final mock = MockClient.streaming((request, _) async {
        sent = request;
        return _sse(['{"choices":[{"delta":{"content":"Hi"}}]}', '[DONE]']);
      });
      await _reply(_client(mock));
      var aborted = false;
      unawaited(
          (sent as http.Abortable).abortTrigger!.then((_) => aborted = true));
      await pumpEventQueue();
      expect(aborted, isFalse);
    });
  });
}
