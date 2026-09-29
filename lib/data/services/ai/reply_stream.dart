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

/// Sends a request (built by [buildRequest]) and turns the reply into [ReplyEvent]s.
/// A streamed reply goes through [fromEvent] (null means "nothing to show");
/// a plain JSON reply, from a server or proxy that ignores `stream`, goes through
/// [fromWholeBody]. Never throws.
///
/// [buildRequest] gets an abort trigger to put on the request. It completes
/// when the listener cancels (Stop) or the reply times out, so the HTTP
/// request is dropped too, even before its first byte.
Stream<ReplyEvent> replyStream({
  required http.Client client,
  required http.BaseRequest Function(Future<void> abortTrigger) buildRequest,
  required bool isLocal,
  required ReplyEvent? Function(SseEvent event) fromEvent,
  required String? Function(Object? json) fromWholeBody,
  Duration idleTimeout = replyIdleTimeout,
}) {
  final abort = Completer<void>();
  void abortRequest() {
    if (!abort.isCompleted) abort.complete();
  }

  return abortOnCancel(
    _replyEvents(
      client: client,
      buildRequest: () => buildRequest(abort.future),
      isLocal: isLocal,
      fromEvent: fromEvent,
      fromWholeBody: fromWholeBody,
      idleTimeout: idleTimeout,
      onTimeout: abortRequest,
    ),
    abortRequest,
  );
}

/// [events], calling [abort] as soon as its listener cancels. An `async*`
/// body only sees a cancel at its next `yield`, which is too late while it
/// waits for a server's first byte.
Stream<T> abortOnCancel<T>(Stream<T> events, void Function() abort) {
  StreamSubscription<T>? subscription;
  var isDone = false;
  late final StreamController<T> controller;
  controller = StreamController<T>(
    onListen: () {
      subscription = events.listen(
        controller.add,
        onError: controller.addError,
        onDone: () {
          isDone = true;
          controller.close();
        },
      );
    },
    onPause: () => subscription?.pause(),
    onResume: () => subscription?.resume(),
    onCancel: () {
      if (isDone) return;
      abort();
      // Not awaited: the body only finishes once the aborted request fails.
      unawaited(subscription?.cancel());
    },
  );
  return controller.stream;
}

Stream<ReplyEvent> _replyEvents({
  required http.Client client,
  required http.BaseRequest Function() buildRequest,
  required bool isLocal,
  required ReplyEvent? Function(SseEvent event) fromEvent,
  required String? Function(Object? json) fromWholeBody,
  required Duration idleTimeout,
  required void Function() onTimeout,
}) async* {
  late http.BaseRequest request;
  try {
    request = buildRequest();
  } on FormatException {
    yield const ReplyFailed(BadAddress());
    return;
  }

  try {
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
    onTimeout();
    yield const ReplyFailed(TimedOut());
  } on http.ClientException {
    yield ReplyFailed(Unreachable(isLocal: isLocal));
  } on FormatException {
    yield const ReplyFailed(BadResponse('unreadable reply'));
  }
}

/// GETs the URI (built by [buildUri]) and decodes its JSON body. Never throws.
Future<Result<Object?>> getJson({
  required http.Client client,
  required Uri Function() buildUri,
  required Map<String, String> headers,
  required bool isLocal,
}) async {
  late Uri uri;
  try {
    uri = buildUri();
  } on FormatException {
    return const Result.error(BadAddress());
  }

  try {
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
    return const Result.error(BadResponse('unreadable reply'));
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
