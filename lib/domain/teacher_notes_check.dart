import 'dart:math' as math;

import 'models/lesson.dart';
import 'models/quiz.dart';
import 'models/teacher_notes.dart';

const int _minHints = 2;
const int _maxHints = 3;
const int _maxMistakes = 3;
const int _minQuestions = 2;
const int _maxQuestions = 4;
const int _minMainPath = 8;
const int _maxMainPath = 16;
const int _minAsks = 2;
const int _maxRejoinHops = 4;

/// Every rule in the "Teacher notes" section of `docs/contract.md` that
/// [notes] breaks for [lesson] and its [quiz], each in words a content
/// author can act on. Empty when the notes are good. The contract test runs
/// this; the app does not.
List<String> checkTeacherNotes(TeacherNotes notes, Lesson lesson, Quiz quiz) =>
    List.unmodifiable([
      if (notes.lessonId != lesson.id)
        'lessonId "${notes.lessonId}" does not match lesson "${lesson.id}"',
      ..._checkSections(notes, lesson),
      ..._checkQuiz(notes, lesson, quiz),
      ..._checkSession(notes.session, lesson),
    ]);

bool _sameIds(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

Section? _section(Lesson lesson, String id) {
  for (final section in lesson.sections) {
    if (section.id == id) return section;
  }
  return null;
}

Question? _question(Quiz quiz, String id) {
  for (final question in quiz.questions) {
    if (question.id == id) return question;
  }
  return null;
}

List<String> _checkSections(TeacherNotes notes, Lesson lesson) {
  final expected = [for (final section in lesson.sections) section.id];
  final actual = [for (final help in notes.sections) help.sectionId];
  return [
    for (final help in notes.sections)
      if (_section(lesson, help.sectionId) case final section?)
        ..._checkSectionHelp(help, section)
      else
        'sections: "${help.sectionId}" is not a section of this lesson',
    if (!_sameIds(actual, expected))
      'sections: need one entry per lesson section, in lesson order: '
          '${expected.join(', ')}',
  ];
}

List<String> _checkSectionHelp(SectionHelp help, Section section) {
  final id = help.sectionId;
  final code = section.code;
  final hints = help.hints.length;
  final questions = help.questions.length;
  return [
    if (code == null && hints > 0) '$id: only code sections have hints',
    if (code != null && (hints < _minHints || hints > _maxHints))
      '$id: a code section needs $_minHints to $_maxHints hints',
    if (code == null && help.walkthrough.isNotEmpty)
      '$id: only code sections have a walkthrough',
    if (code != null && help.walkthrough.isEmpty)
      '$id: a code section needs at least one walkthrough step',
    if (code != null)
      ..._checkWalkthrough(id, help.walkthrough, codeLines(code.source).length),
    if (help.mistakes.length > _maxMistakes)
      '$id: at most $_maxMistakes common mistakes',
    if (questions < _minQuestions || questions > _maxQuestions)
      '$id: needs $_minQuestions to $_maxQuestions learner questions',
  ];
}

List<String> _checkWalkthrough(
  String id,
  List<Walkthrough> steps,
  int lineCount,
) =>
    [
      for (final (index, step) in steps.indexed) ...[
        if (step.lines.end > lineCount)
          '$id: walkthrough lines ${step.lines} go past line $lineCount, '
              'the last line of the code',
        if (index > 0 && step.lines.start <= steps[index - 1].lines.end)
          '$id: walkthrough lines ${step.lines} overlap or come before the '
              'step before them',
      ],
    ];

List<String> _checkQuiz(TeacherNotes notes, Lesson lesson, Quiz quiz) {
  final expected = [for (final question in quiz.questions) question.id];
  final actual = [for (final coaching in notes.quiz) coaching.questionId];
  return [
    for (final coaching in notes.quiz)
      if (_question(quiz, coaching.questionId) case final question?)
        ..._checkCoaching(coaching, question, lesson)
      else
        'quiz: "${coaching.questionId}" is not a question in quiz "${quiz.id}"',
    if (!_sameIds(actual, expected))
      'quiz: need one entry per question, in quiz order: '
          '${expected.join(', ')}',
  ];
}

List<String> _checkCoaching(
  QuestionCoaching coaching,
  Question question,
  Lesson lesson,
) {
  final id = question.id;
  final choiceIds = {for (final choice in question.choices) choice.id};
  final coached = [for (final choice in coaching.choices) choice.choiceId];
  return [
    for (final choice in coaching.choices) ...[
      if (!choiceIds.contains(choice.choiceId))
        '$id: "${choice.choiceId}" is not a choice of this question'
      else if (question.isCorrect(choice.choiceId))
        '$id: "${choice.choiceId}" is the correct answer; '
            'coach only wrong choices',
      if (_section(lesson, choice.reread) == null)
        '$id: reread "${choice.reread}" is not a section of this lesson',
    ],
    for (final choice in question.choices)
      if (!question.isCorrect(choice.id) && !coached.contains(choice.id))
        '$id: missing coaching for wrong choice "${choice.id}"',
    if (coached.toSet().length != coached.length)
      '$id: coach each wrong choice only once',
  ];
}

List<String> _checkSession(TutorSession session, Lesson lesson) {
  final steps = {for (final step in session.steps) step.id: step};
  final links = [
    if (!steps.containsKey(session.start))
      'session: start "${session.start}" is not a step',
    for (final step in session.steps)
      for (final next in step.nextIds)
        if (!steps.containsKey(next))
          'step "${step.id}": next "$next" is not a step in this session',
  ];
  return [
    ...links,
    for (final step in session.steps)
      if (step is SayStep) ..._checkSayStep(step, lesson),
    // The graph rules need every link to land on a step.
    if (links.isEmpty) ..._checkGraph(session.start, steps),
  ];
}

List<String> _checkSayStep(SayStep step, Lesson lesson) {
  final id = step.id;
  final sectionId = step.sectionId;
  final section = sectionId == null ? null : _section(lesson, sectionId);
  final code = section?.code;
  final lineCount = code == null ? 0 : codeLines(code.source).length;
  final lines = step.lines;
  final outputId = step.showOutput;
  final output = outputId == null
      ? null
      : _section(lesson, outputId)?.code?.expectedOutput;
  return [
    if (sectionId != null && section == null)
      'step "$id": sectionId "$sectionId" is not a section of this lesson',
    if (lines != null && code == null)
      'step "$id": lines need a code section in sectionId',
    if (lines != null && code != null && lines.end > lineCount)
      'step "$id": lines $lines go past line $lineCount, '
          'the last line of the code',
    if (outputId != null && output == null)
      'step "$id": showOutput "$outputId" is not a code section with an '
          'expected output',
  ];
}

List<String> _checkGraph(String start, Map<String, TutorStep> steps) {
  final reachable = _reachable(start, steps);
  final cycleAt = _cycleEntry(start, steps);
  return [
    for (final id in steps.keys)
      if (!reachable.contains(id)) 'step "$id" cannot be reached from start',
    if (cycleAt != null)
      'session: steps form a cycle through "$cycleAt"; '
          'a retry must be a new step'
    else
      ..._checkPaths(start, steps, reachable),
  ];
}

Set<String> _reachable(String start, Map<String, TutorStep> steps) {
  final seen = <String>{};
  final pending = [start];
  while (pending.isNotEmpty) {
    final id = pending.removeLast();
    if (seen.add(id)) pending.addAll(steps[id]!.nextIds);
  }
  return seen;
}

/// The first step found on a cycle, walking depth-first from [start]; null
/// when there is no cycle.
String? _cycleEntry(String start, Map<String, TutorStep> steps) {
  final done = <String>{};
  final onPath = <String>{};
  String? visit(String id) {
    if (onPath.contains(id)) return id;
    if (done.contains(id)) return null;
    onPath.add(id);
    for (final next in steps[id]!.nextIds) {
      final found = visit(next);
      if (found != null) return found;
    }
    onPath.remove(id);
    done.add(id);
    return null;
  }

  return visit(start);
}

/// Main-path length, ask count and rejoin rules; the graph has no cycles.
List<String> _checkPaths(
  String start,
  Map<String, TutorStep> steps,
  Set<String> reachable,
) {
  final main = _mainPath(start, steps);
  final mainIds = {for (final step in main) step.id};
  final asks = main.whereType<AskStep>().length;
  final memo = <String, int?>{};
  return [
    if (main.length < _minMainPath || main.length > _maxMainPath)
      'session: the main path has ${main.length} steps; '
          'it needs $_minMainPath to $_maxMainPath',
    if (asks < _minAsks)
      'session: the main path has $asks ask steps; it needs at least $_minAsks',
    for (final id in reachable)
      if (!mainIds.contains(id) &&
          !_rejoinsInTime(_hopsToMain(id, steps, mainIds, memo)))
        'step "$id" does not rejoin the main path within $_maxRejoinHops steps',
  ];
}

bool _rejoinsInTime(int? hops) => hops != null && hops <= _maxRejoinHops;

/// The steps a learner meets by taking every ask step's correct choice.
List<TutorStep> _mainPath(String start, Map<String, TutorStep> steps) {
  final path = <TutorStep>[];
  TutorStep? step = steps[start];
  while (step != null) {
    path.add(step);
    step = switch (step) {
      SayStep(:final next) => steps[next],
      AskStep(:final correctChoice) => steps[correctChoice.next],
      EndStep() => null,
    };
  }
  return List.unmodifiable(path);
}

/// The most `next` hops any path from [id] takes to reach a main-path step;
/// null when some path ends without reaching one. [memo] caches results.
int? _hopsToMain(
  String id,
  Map<String, TutorStep> steps,
  Set<String> main,
  Map<String, int?> memo,
) {
  if (main.contains(id)) return 0;
  if (memo.containsKey(id)) return memo[id];
  final nexts = steps[id]!.nextIds;
  // An end step off the main path never rejoins it.
  int? longest = nexts.isEmpty ? null : 0;
  for (final next in nexts) {
    final hops = _hopsToMain(next, steps, main, memo);
    longest =
        hops == null || longest == null ? null : math.max(longest, hops + 1);
  }
  memo[id] = longest;
  return longest;
}
