import 'dart:math' as math;

import '../models/project.dart';
import '../models/teacher_notes.dart';
import 'grounding.dart';

/// Lines shown above and below a stop's own lines.
const int _nearbyLines = 10;

// "Beyond this lesson:" is the marker parseAnswer looks for, so the tour
// prompt uses it too.
const String _rules = '''
You are the teacher in CodeMas, an app that teaches beginners to read code.
The learner is on a guided tour of a real open-source project. Answer their question using the tour material below.
- After each fact you take from the material, cite its stop id in double square brackets, like [[<id>]]. Only cite ids that appear in the material.
- If you need to go beyond the material, put that part in its own paragraph that starts with "Beyond this lesson:".
- If the question is not about code, programming or this project, say in one friendly sentence that you can only help with the tour.
- Never say what the program prints unless you quote its recorded output from the material.
- Keep answers short (under 150 words) and simple. Use plain text; put code in backticks or fenced code blocks.''';

const String _hintOnlyRule = '- The learner has not answered this stop yet. '
    'Give hints only. Never say which choice is right or what the program '
    'prints.';

/// What the learner is asking about on a tour.
class TourAskContext {
  const TourAskContext({
    required this.project,
    required this.stop,
    required this.fileText,
    this.answered = false,
  });

  final Project project;
  final TourStop stop;

  /// The whole text of the stop's file.
  final String fileText;

  /// The predict stop has been answered or the run stop revealed.
  final bool answered;

  /// The answer may be shown: a read stop, or a scored stop [answered].
  bool get isOpen => !stop.isScored || answered;
}

/// What is left out when the prompt is over budget, least useful first.
/// Each level also leaves out everything the earlier ones did.
enum _Trim { none, nearbyCode, notes, stops }

Grounding buildTourGrounding(
  TourAskContext context, {
  int budget = groundingCharBudget,
}) {
  var trim = _Trim.none;
  var system = _prompt(context, trim);
  while (system.length > budget && trim != _Trim.stops) {
    trim = _Trim.values[trim.index + 1];
    system = _prompt(context, trim);
  }
  return Grounding(system: system, citable: _citable(context.project));
}

String _prompt(TourAskContext context, _Trim trim) {
  final TourAskContext(:project, :stop, :isOpen) = context;
  final out = StringBuffer()..writeln(_rules);
  if (!isOpen) out.writeln(_hintOnlyRule);
  out
    ..writeln()
    ..writeln(_projectText(project))
    ..writeln()
    ..writeln('# The stop the learner is on')
    ..writeln(_stopText(context, includeNearby: trim == _Trim.none))
    ..writeln(_notesText(
      stop.help,
      isOpen: isOpen,
      includeExtras: trim.index < _Trim.notes.index,
    ));
  if (trim != _Trim.stops) {
    out
      ..writeln()
      ..writeln("# The tour's stops");
    for (final (index, other) in project.tour.indexed) {
      if (other.id != stop.id) {
        out.writeln('[[${other.id}]] Stop ${index + 1}: ${other.title}');
      }
    }
  }
  return out.toString().trim();
}

String _projectText(Project project) {
  final out = StringBuffer()
    ..writeln('# The project: ${project.title} (${project.language.label})')
    ..writeln(project.summary)
    ..writeln('From ${project.repo} at commit ${project.commit}, under the '
        '${project.licence} licence.')
    ..writeln('Files: ${project.allPaths.join(', ')}');
  if (project.excerpt case final excerpt?) out.writeln(excerpt);
  if (project.driver case final driver?) {
    out.writeln('${driver.path} was written for this tour; it is not part '
        'of the original project.');
  }
  return out.toString().trimRight();
}

String _stopText(TourAskContext context, {required bool includeNearby}) {
  final stop = context.stop;
  final lines = codeLines(context.fileText);
  final margin = includeNearby ? _nearbyLines : 0;
  final first = math.max(1, stop.lines.start - margin);
  final last = math.min(lines.length, stop.lines.end + margin);
  final out = StringBuffer()
    ..writeln('[[${stop.id}]] ${stop.title}')
    ..writeln(stop.explanation)
    ..writeln('Code from ${stop.file}, lines $first to $last. The lines '
        'this stop is about start with >.')
    ..writeln('```${context.project.language.name}');
  for (var number = first; number <= last; number++) {
    final mark = stop.lines.contains(number) ? '>' : ' ';
    out.writeln('$mark $number | ${lines[number - 1]}');
  }
  out.writeln('```');
  if (stop.question case final question?) {
    out.write(_questionText(question, isOpen: context.isOpen));
  }
  if (stop.run case final run?) {
    out.write(_runText(run, isOpen: context.isOpen));
  }
  return out.toString().trimRight();
}

String _questionText(TourQuestion question, {required bool isOpen}) {
  final out = StringBuffer()..writeln('Question: ${question.prompt}');
  for (final choice in question.choices) {
    out.writeln('- ${choice.text}');
  }
  if (isOpen) {
    out.writeln('Right answer: ${question.correctChoice.text}');
    for (final choice in question.choices) {
      out.writeln('Why "${choice.text}": ${choice.why}');
    }
  }
  return out.toString();
}

String _runText(RecordedRun run, {required bool isOpen}) {
  final out = StringBuffer()
    ..writeln('The learner predicts what ${run.entry} prints: ${run.prompt}');
  if (isOpen) {
    final output = run.expectedOutput;
    out
      ..writeln('Recorded output:')
      ..writeln('```')
      ..write(output.endsWith('\n') ? output : '$output\n')
      ..writeln('```');
  }
  return out.toString();
}

String _notesText(
  SectionHelp help, {
  required bool isOpen,
  required bool includeExtras,
}) {
  // Before the answer the last hint is nearly the answer, and the sheet
  // hides mistakes and questions, so the AI doesn't get them either.
  final hints = isOpen || help.hints.isEmpty
      ? help.hints
      : help.hints.sublist(0, help.hints.length - 1);
  final out = StringBuffer()..writeln('## Teacher notes for this stop');
  if (hints.isNotEmpty) {
    out.writeln('Hints:');
    for (final hint in hints) {
      out.writeln('- $hint');
    }
  }
  if (isOpen && includeExtras && help.mistakes.isNotEmpty) {
    out.writeln('Common mistakes:');
    for (final mistake in help.mistakes) {
      out.writeln('- ${mistake.mistake} ${mistake.why}');
    }
  }
  if (isOpen && includeExtras && help.questions.isNotEmpty) {
    out.writeln('Questions learners ask:');
    for (final question in help.questions) {
      out.writeln('- Q: ${question.question} A: ${question.answer}');
    }
  }
  return out.toString().trimRight();
}

Map<String, CitationTarget> _citable(Project project) => Map.unmodifiable({
      for (final (index, stop) in project.tour.indexed)
        stop.id: CitationTarget(
          id: stop.id,
          title: 'Stop ${index + 1}: ${stop.title}',
          projectId: project.id,
        ),
    });
