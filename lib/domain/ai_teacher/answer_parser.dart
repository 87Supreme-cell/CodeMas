import 'grounding.dart';

const String beyondPrefix = 'Beyond this lesson:';

sealed class AnswerSegment {
  const AnswerSegment();
}

final class TextSegment extends AnswerSegment {
  const TextSegment(this.text);

  final String text;
}

final class CodeSegment extends AnswerSegment {
  const CodeSegment(this.code, {this.language});

  final String code;
  final String? language;
}

/// A paragraph the model marked as going beyond the lesson material.
final class BeyondSegment extends AnswerSegment {
  const BeyondSegment(this.text);

  final String text;
}

class ParsedAnswer {
  const ParsedAnswer({required this.segments, required this.citations});

  final List<AnswerSegment> segments;

  /// Known sections the answer cited, in first-cited order.
  final List<CitationTarget> citations;
}

// A fence runs to its closing ``` or, while a reply is still arriving, to
// the end of the text.
final RegExp _fence = RegExp(r'```([\w+#.-]*)[ \t]*\n([\s\S]*?)(?:```|$)');
final RegExp _citation = RegExp(r'\[\[([^\[\]\s]+)\]\]');
final RegExp _citationArriving = RegExp(r'\s*\[\[[^\]]*$');
final RegExp _spaceBeforePunctuation = RegExp(r'[ \t]+([.,;:!?])');
final RegExp _doubleSpaces = RegExp(r'[ \t]{2,}');
final RegExp _paragraphBreak = RegExp(r'\n\s*\n');

/// Splits a (possibly partial) reply into segments. Citation markers are
/// removed from the text; only ids in [citable] are kept as citations.
ParsedAnswer parseAnswer(String raw, Map<String, CitationTarget> citable) {
  final cited = <String>{};
  String clean(String text) => text
      .replaceAllMapped(_citation, (match) {
        final id = match[1]!;
        if (citable.containsKey(id)) cited.add(id);
        return '';
      })
      .replaceFirst(_citationArriving, '')
      .replaceAllMapped(_spaceBeforePunctuation, (match) => match[1]!)
      .replaceAll(_doubleSpaces, ' ');

  final segments = <AnswerSegment>[];
  var start = 0;
  for (final match in _fence.allMatches(raw)) {
    segments.addAll(_prose(clean(raw.substring(start, match.start))));
    final code = match[2]!.replaceFirst(RegExp(r'\n$'), '');
    if (code.trim().isNotEmpty) {
      final language = match[1]!;
      segments
          .add(CodeSegment(code, language: language.isEmpty ? null : language));
    }
    start = match.end;
  }
  segments.addAll(_prose(clean(raw.substring(start))));
  return ParsedAnswer(
    segments: List.unmodifiable(segments),
    citations: List.unmodifiable([for (final id in cited) citable[id]!]),
  );
}

Iterable<AnswerSegment> _prose(String text) sync* {
  for (final paragraph in text.split(_paragraphBreak)) {
    final trimmed = paragraph.trim();
    if (trimmed.isEmpty) continue;
    yield trimmed.startsWith(beyondPrefix)
        ? BeyondSegment(trimmed.substring(beyondPrefix.length).trim())
        : TextSegment(trimmed);
  }
}
