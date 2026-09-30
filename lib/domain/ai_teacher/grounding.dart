import '../models/lesson.dart';
import '../models/library_guide.dart';
import '../models/teacher_notes.dart';

/// About 4,000 tokens at 4 characters a token: small enough for local
/// models with short context windows.
const int groundingCharBudget = 16000;

const String _rules = '''
You are the teacher in CodeMas, an app that teaches beginners to read code.
Answer the learner's question using the lesson material below.
- After each fact you take from the material, cite its section id in double square brackets, like [[<id>]]. Only cite ids that appear in the material.
- If you need to go beyond the material, put that part in its own paragraph that starts with "Beyond this lesson:".
- If the question is not about code, programming or this lesson, say in one friendly sentence that you can only help with the lesson.
- Never say what a program prints unless you quote its verified output from the material.
- Keep answers short (under 150 words) and simple. Use plain text; put code in backticks or fenced code blocks.''';

const String _roundRule = '- The learner is still looking for the mistake '
    'in this round. Give hints only. Never name the line number, the '
    'mistake or the fix.';

/// What the learner is asking about.
class AskContext {
  const AskContext({
    required this.lesson,
    required this.section,
    this.help,
    this.language,
    this.roundAnswered = false,
  });

  final Lesson lesson;
  final Section section;

  /// The section's teacher notes, when it has any.
  final SectionHelp? help;

  /// The learner's language, for its Library reading key.
  final CodeLanguage? language;

  /// For a find-the-mistake round: whether the learner has tapped a line.
  final bool roundAnswered;
}

/// Something an answer may cite: a lesson section, a Library section or a
/// tour stop.
class CitationTarget {
  const CitationTarget({
    required this.id,
    required this.title,
    this.lessonId,
    this.guideId,
    this.projectId,
  });

  final String id;
  final String title;

  /// Set for a lesson section.
  final String? lessonId;

  /// Set for a Library guide section.
  final String? guideId;

  /// Set for a tour stop.
  final String? projectId;
}

/// The system prompt for one question, and the ids it made citable.
class Grounding {
  const Grounding({required this.system, required this.citable});

  final String system;
  final Map<String, CitationTarget> citable;
}

/// What is left out when the prompt is over budget, least useful first.
/// Each level also leaves out everything the earlier ones did.
enum _Trim { none, guideCode, walkthrough, questions, guide }

Grounding buildGrounding(
  AskContext context, {
  LibraryGuide? readingKey,
  int budget = groundingCharBudget,
}) {
  var trim = _Trim.none;
  var system = _prompt(context, readingKey, trim);
  while (system.length > budget && trim != _Trim.guide) {
    trim = _Trim.values[trim.index + 1];
    system = _prompt(context, readingKey, trim);
  }
  final guide = trim == _Trim.guide ? null : readingKey;
  return Grounding(system: system, citable: _citable(context.lesson, guide));
}

String _prompt(AskContext context, LibraryGuide? guide, _Trim trim) {
  final section = context.section;
  final isOpenRound = section.mistake != null && !context.roundAnswered;
  final out = StringBuffer()..writeln(_rules);
  if (isOpenRound) out.writeln(_roundRule);
  out
    ..writeln()
    ..writeln('# The section the learner is on')
    ..writeln(_sectionText(section, showMistake: context.roundAnswered));
  if (context.help case final help?) {
    out.writeln(_notesText(help, trim, isOpenRound: isOpenRound));
  }
  out
    ..writeln()
    ..writeln('# Other sections of this lesson (${context.lesson.title})');
  for (final other in context.lesson.sections) {
    if (other.id != section.id) out.writeln('[[${other.id}]] ${other.title}');
  }
  if (guide != null && trim != _Trim.guide) {
    out
      ..writeln()
      ..writeln('# Reading key: ${guide.title}');
    for (final part in guide.sections) {
      out.writeln(_sectionText(
        part,
        showMistake: false,
        includeCode: trim == _Trim.none,
      ));
    }
  }
  return out.toString().trim();
}

String _sectionText(
  Section section, {
  required bool showMistake,
  bool includeCode = true,
}) {
  final out = StringBuffer()
    ..writeln('[[${section.id}]] ${section.title}')
    ..writeln(section.body);
  for (final item in section.items ?? const <String>[]) {
    out.writeln('- $item');
  }
  final code = section.code;
  if (code != null && includeCode) {
    final numbered = section.mistake == null
        ? code.source
        : [
            for (final (i, line) in codeLines(code.source).indexed)
              '${i + 1} | $line',
          ].join('\n');
    out
      ..writeln('Code (${code.language.label}, ${code.variant.name} version):')
      ..writeln('```${code.language.name}')
      ..writeln(numbered)
      ..writeln('```');
    if (code.expectedOutput case final output?) {
      out
        ..writeln('Verified output:')
        ..writeln('```')
        ..write(output.endsWith('\n') ? output : '$output\n')
        ..writeln('```');
    }
    if (code.explanation case final why?) out.writeln('Why: $why');
  }
  if (section.mistake case final mistake? when showMistake) {
    out
      ..writeln(
          'The mistake is on line ${mistake.line}: ${mistake.explanation}')
      ..writeln('Fixed version:')
      ..writeln('```')
      ..writeln(mistake.fixed)
      ..writeln('```');
  }
  return out.toString().trimRight();
}

String _notesText(SectionHelp help, _Trim trim, {required bool isOpenRound}) {
  // In an open round the last hint names the line, and the walkthrough,
  // common mistakes, and learner questions can give the answer away.
  final hints = isOpenRound && help.hints.isNotEmpty
      ? help.hints.sublist(0, help.hints.length - 1)
      : help.hints;
  final keepWalkthrough = !isOpenRound && trim.index < _Trim.walkthrough.index;
  final keepQuestions = !isOpenRound && trim.index < _Trim.questions.index;
  final out = StringBuffer()..writeln('## Teacher notes for this section');
  if (hints.isNotEmpty) {
    out.writeln('Hints:');
    for (final hint in hints) {
      out.writeln('- $hint');
    }
  }
  if (keepWalkthrough && help.walkthrough.isNotEmpty) {
    out.writeln('Walkthrough:');
    for (final step in help.walkthrough) {
      out.writeln('- lines ${step.lines}: ${step.text}');
    }
  }
  if (!isOpenRound && help.mistakes.isNotEmpty) {
    out.writeln('Common mistakes:');
    for (final mistake in help.mistakes) {
      out.writeln('- ${mistake.mistake} ${mistake.why}');
    }
  }
  if (keepQuestions && help.questions.isNotEmpty) {
    out.writeln('Questions learners ask:');
    for (final question in help.questions) {
      out.writeln('- Q: ${question.question} A: ${question.answer}');
    }
  }
  return out.toString().trimRight();
}

Map<String, CitationTarget> _citable(Lesson lesson, LibraryGuide? guide) =>
    Map.unmodifiable({
      for (final section in lesson.sections)
        section.id: CitationTarget(
          id: section.id,
          title: section.title,
          lessonId: lesson.id,
        ),
      if (guide != null)
        for (final section in guide.sections)
          section.id: CitationTarget(
            id: section.id,
            title: '${guide.title}: ${section.title}',
            guideId: guide.id,
          ),
    });
