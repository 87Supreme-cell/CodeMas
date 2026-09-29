import 'dart:convert';

/// One server-sent event: its `event:` name, if any, and its `data:` lines
/// joined with newlines.
class SseEvent {
  const SseEvent({required this.data, this.event});

  final String? event;
  final String data;
}

/// Splits a `text/event-stream` body into events. Tolerates events split
/// across chunks, CRLF line endings, comment lines and a final event with
/// no blank line after it.
Stream<SseEvent> decodeSse(Stream<List<int>> bytes) async* {
  String? event;
  var data = <String>[];
  final lines = bytes.transform(utf8.decoder).transform(const LineSplitter());
  await for (final line in lines) {
    if (line.isEmpty) {
      if (data.isNotEmpty) yield SseEvent(event: event, data: data.join('\n'));
      event = null;
      data = [];
      continue;
    }
    if (line.startsWith(':')) continue;
    final colon = line.indexOf(':');
    final field = colon == -1 ? line : line.substring(0, colon);
    var value = colon == -1 ? '' : line.substring(colon + 1);
    if (value.startsWith(' ')) value = value.substring(1);
    if (field == 'event') event = value;
    if (field == 'data') data = [...data, value];
  }
  if (data.isNotEmpty) yield SseEvent(event: event, data: data.join('\n'));
}
