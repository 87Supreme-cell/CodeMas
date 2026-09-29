import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/services/ai/sse_decoder.dart';

Stream<List<int>> _chunks(List<String> parts) =>
    Stream.fromIterable(parts.map(utf8.encode));

Future<List<(String?, String)>> _decode(Stream<List<int>> bytes) =>
    decodeSse(bytes).map((event) => (event.event, event.data)).toList();

void main() {
  test('decodes events split across chunks', () async {
    final events = await _decode(
      _chunks(['data: {"a":', '1}\n\nevent: ping\nda', 'ta: x\n\n']),
    );
    expect(events, [(null, '{"a":1}'), ('ping', 'x')]);
  });

  test('skips comments and joins multi-line data', () async {
    final events = await _decode(
      _chunks([': keep-alive\n\n', 'data: one\ndata: two\n\n']),
    );
    expect(events, [(null, 'one\ntwo')]);
  });

  test('handles CRLF and a last event with no blank line after it', () async {
    final events = await _decode(_chunks(['data: a\r\n\r\ndata: b']));
    expect(events, [(null, 'a'), (null, 'b')]);
  });

  test('keeps a character whose bytes are split across chunks', () async {
    final bytes = utf8.encode('data: é\n\n');
    final events = await _decode(
      Stream.fromIterable([bytes.sublist(0, 7), bytes.sublist(7)]),
    );
    expect(events, [(null, 'é')]);
  });
}
