import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../domain/models/chat.dart';
import '../../../utils/result.dart';
import 'sse_decoder.dart';

/// How long a reply may go with no data before it counts as timed out.
const Duration replyIdleTimeout = Duration(seconds: 60);

const Duration _listTimeout = Duration(seconds: 15);

/// The [AiError] for a non-200 [status].
AiError errorForStatus(int status, Map<String, String> headers) =>
    switch (status) {
      401 || 403 => const KeyRejected(),
      404 => const ModelNotFound(),
      429 => RateLimited(retryAfter: _seconds(headers['retry-after'])),
      _ => BadResponse('HTTP $status'),
    };

Duration? _seconds(String? value) {
  final seconds = int.tryParse(value?.trim() ?? '');
  return seconds == null ? null : Duration(seconds: seconds);
}

/// [baseUrl] with any trailing slashes removed, then [path].
Uri endpoint(String baseUrl, String path) =>
    Uri.parse('${baseUrl.trim().replaceFirst(RegExp(r'/+$'), '')}$path');

/// Sends [request] and turns the reply into [ReplyEvent]s. A streamed reply
/// goes through [fromEvent] (null means "nothing to show"); a plain JSON
/// reply, from a server or proxy that ignores `stream`, goes through
/// [fromWholeBody]. Never throws.
Stream<ReplyEvent> replyStream({
  required http.Client client,
  required http.BaseRequest Function() buildRequest,
  required bool isLocal,
  required ReplyEvent? Function(SseEvent event) fromEvent,
  required String? Function(Object? json) fromWholeBody,
  Duration idleTimeout = replyIdleTimeout,
}) async* {
  try {
    final request = buildRequest();
    final response = await client.send(request).timeout(idleTimeout);
    if (response.statusCode != 200) {
      yield ReplyFailed(errorForStatus(response.statusCode, response.headers));
      return;
    }
    final type = response.headers['content-type'] ?? '';
    if (!type.contains('text/event-stream')) {
      final body = await response.stream.bytesToString().timeout(idleTimeout);
      final text = fromWholeBody(jsonDecode(body));
      yield text == null
          ? const ReplyFailed(BadResponse('no text in the reply'))
          : ReplyText(text);
      return;
    }
    await for (final event in decodeSse(response.stream.timeout(idleTimeout))) {
      final reply = fromEvent(event);
      if (reply == null) continue;
      yield reply;
      if (reply is ReplyFailed) return;
    }
  } on TimeoutException {
    yield const ReplyFailed(TimedOut());
  } on http.ClientException {
    yield ReplyFailed(Unreachable(isLocal: isLocal));
  } on FormatException {
    // Distinguish build-time errors (invalid URL) from parse-time errors (bad JSON)
    yield ReplyFailed(BadResponse('invalid server address'));
  }
}

/// GETs the URI and decodes its JSON body. Never throws.
Future<Result<Object?>> getJson({
  required http.Client client,
  required Uri Function() buildUri,
  required Map<String, String> headers,
  required bool isLocal,
}) async {
  try {
    final uri = buildUri();
    final response =
        await client.get(uri, headers: headers).timeout(_listTimeout);
    if (response.statusCode != 200) {
      return Result.error(
          errorForStatus(response.statusCode, response.headers));
    }
    return Result.ok(jsonDecode(response.body));
  } on TimeoutException {
    return const Result.error(TimedOut());
  } on http.ClientException {
    return Result.error(Unreachable(isLocal: isLocal));
  } on FormatException {
    // Distinguish build-time errors (invalid URL) from parse-time errors (bad JSON)
    return const Result.error(BadResponse('invalid server address'));
  }
}

/// The `data[].id` values of a model list, sorted. Both adapters' model
/// lists have this shape.
List<String> modelIds(Object? json) {
  if (json case {'data': final List<Object?> models}) {
    final ids = [
      for (final model in models)
        if (model case {'id': final String id}) id,
    ]..sort();
    return List.unmodifiable(ids);
  }
  return const [];
}
