import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/ai_teacher/answer_parser.dart';
import 'package:reading_good_code/domain/ai_teacher/grounding.dart';

const _citable = {
  'l.code': CitationTarget(id: 'l.code', title: 'Some code', lessonId: 'l'),
  'g.key': CitationTarget(id: 'g.key', title: 'Guide: Key', guideId: 'g'),
};

List<Object?> _shape(ParsedAnswer answer) => [
      for (final segment in answer.segments)
        switch (segment) {
          TextSegment(:final text) => ('text', text),
          CodeSegment(:final code, :final language) => ('code', code, language),
          BeyondSegment(:final text) => ('beyond', text),
        },
    ];

void main() {
  test('keeps known citations in order, once, and removes every marker', () {
    final answer = parseAnswer(
      'It checks first [[l.code]]. See the key [[g.key]] and [[l.code]], '
      'not [[made.up]].',
      _citable,
    );
    expect(_shape(answer), [
      ('text', 'It checks first. See the key and, not.'),
    ]);
    expect(answer.citations.map((c) => c.id), ['l.code', 'g.key']);
  });

  test('splits paragraphs and puts Beyond this lesson in its own segment', () {
    final answer = parseAnswer(
      'First.\n\nBeyond this lesson: Rust does it too.\n\nLast.',
      _citable,
    );
    expect(_shape(answer), [
      ('text', 'First.'),
      ('beyond', 'Rust does it too.'),
      ('text', 'Last.'),
    ]);
  });

  test('reads fenced code, with or without a language', () {
    final answer = parseAnswer(
      'Look:\n```dart\nfinal x = 1;\n```\nand\n```\nplain\n```',
      _citable,
    );
    expect(_shape(answer), [
      ('text', 'Look:'),
      ('code', 'final x = 1;', 'dart'),
      ('text', 'and'),
      ('code', 'plain', null),
    ]);
  });

  test('an unclosed fence while streaming is code so far', () {
    final answer = parseAnswer('Look:\n```python\nprint(1)', _citable);
    expect(_shape(answer), [
      ('text', 'Look:'),
      ('code', 'print(1)', 'python'),
    ]);
  });

  test('hides a citation that is still arriving', () {
    final answer = parseAnswer('It checks first [[l.co', _citable);
    expect(_shape(answer), [('text', 'It checks first')]);
  });

  test('an empty reply has no segments', () {
    expect(parseAnswer('', _citable).segments, isEmpty);
  });
}
