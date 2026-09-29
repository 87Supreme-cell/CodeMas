import 'json_fields.dart';
import 'schema_version.dart';

const int _minAskChoices = 2;
const int _maxAskChoices = 4;
const int _lineRangeLength = 2;

// The keys each object in a teacher-notes file may have; any other key is
// rejected, so a typo like "showOuput" fails instead of being ignored.
const Set<String> _notesKeys = {
  'schemaVersion',
  'lessonId',
  'sections',
  'quiz',
  'session',
};
const Set<String> _sectionHelpKeys = {
  'sectionId',
  'hints',
  'walkthrough',
  'mistakes',
  'questions',
};
const Set<String> _walkthroughKeys = {'lines', 'text'};
const Set<String> _mistakeKeys = {'mistake', 'why'};
const Set<String> _learnerQuestionKeys = {'question', 'answer'};
const Set<String> _questionCoachingKeys = {'questionId', 'choices'};
const Set<String> _choiceCoachingKeys = {'choiceId', 'tempting', 'reread'};
const Set<String> _sessionKeys = {'start', 'steps'};
const Set<String> _sayStepKeys = {
  'id',
  'kind',
  'text',
  'next',
  'sectionId',
  'lines',
  'showOutput',
};
const Set<String> _askStepKeys = {'id', 'kind', 'text', 'choices'};
const Set<String> _endStepKeys = {'id', 'kind', 'text', 'openFocusedGood'};
const Set<String> _tutorChoiceKeys = {'text', 'correct', 'reaction', 'next'};

/// The lines of [source] as the lesson's code card shows them, with trailing
/// blank lines dropped, so line numbers in teacher notes match the card.
List<String> codeLines(String source) =>
    List.unmodifiable(source.trimRight().split('\n'));

/// A lesson's teacher notes, as described in `docs/contract.md`: help for
/// every section, coaching for every quiz question, and a tutor session.
class TeacherNotes {
  const TeacherNotes({
    required this.lessonId,
    required this.sections,
    required this.quiz,
    required this.session,
  });

  factory TeacherNotes.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json)..onlyKeys(_notesKeys);
    fields.schemaVersion(
      oldest: teacherNotesSinceVersion,
      newest: newestSchemaVersion,
    );
    return TeacherNotes(
      lessonId: fields.string('lessonId'),
      sections: List.unmodifiable(
        fields.objects('sections').map(SectionHelp._fromFields),
      ),
      quiz: List.unmodifiable(
        fields.objects('quiz').map(QuestionCoaching._fromFields),
      ),
      session: TutorSession._fromFields(fields.object('session')),
    );
  }

  final String lessonId;
  final List<SectionHelp> sections;
  final List<QuestionCoaching> quiz;
  final TutorSession session;

  SectionHelp? helpFor(String sectionId) {
    for (final help in sections) {
      if (help.sectionId == sectionId) return help;
    }
    return null;
  }

  QuestionCoaching? coachingFor(String questionId) {
    for (final coaching in quiz) {
      if (coaching.questionId == questionId) return coaching;
    }
    return null;
  }
}

/// The help behind one section's "Ask the teacher" button.
class SectionHelp {
  const SectionHelp({
    required this.sectionId,
    required this.hints,
    required this.walkthrough,
    required this.mistakes,
    required this.questions,
  });

  factory SectionHelp._fromFields(JsonFields fields) {
    fields.onlyKeys(_sectionHelpKeys);
    return SectionHelp(
      sectionId: fields.string('sectionId'),
      hints: fields.strings('hints', minLength: 0),
      walkthrough: List.unmodifiable(
        fields
            .objects('walkthrough', minLength: 0)
            .map(Walkthrough._fromFields),
      ),
      mistakes: List.unmodifiable(
        fields.objects('mistakes', minLength: 0).map(Mistake._fromFields),
      ),
      questions: List.unmodifiable(
        fields
            .objects('questions', minLength: 0)
            .map(LearnerQuestion._fromFields),
      ),
    );
  }

  final String sectionId;

  /// From a nudge to nearly the answer; empty for sections without code.
  final List<String> hints;

  /// In line order; empty for sections without code.
  final List<Walkthrough> walkthrough;
  final List<Mistake> mistakes;
  final List<LearnerQuestion> questions;
}

/// Lines [start] to [end] of a code example, 1-based and inclusive.
class LineRange {
  const LineRange(this.start, this.end);

  static LineRange _fromFields(JsonFields fields, String key) =>
      _fromPair(fields.integers(key, length: _lineRangeLength, min: 1), key);

  static LineRange? _optionalFromFields(JsonFields fields, String key) {
    final pair = fields.optionalIntegers(key, length: _lineRangeLength, min: 1);
    return pair == null ? null : _fromPair(pair, key);
  }

  static LineRange _fromPair(List<int> pair, String key) {
    final [start, end] = pair;
    if (end < start) {
      throw FormatException('"$key" must not end before it starts', pair);
    }
    return LineRange(start, end);
  }

  final int start;
  final int end;

  bool contains(int line) => line >= start && line <= end;

  @override
  bool operator ==(Object other) =>
      other is LineRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => '$start-$end';
}

class Walkthrough {
  const Walkthrough({required this.lines, required this.text});

  factory Walkthrough._fromFields(JsonFields fields) {
    fields.onlyKeys(_walkthroughKeys);
    return Walkthrough(
      lines: LineRange._fromFields(fields, 'lines'),
      text: fields.string('text'),
    );
  }

  final LineRange lines;
  final String text;
}

class Mistake {
  const Mistake({required this.mistake, required this.why});

  factory Mistake._fromFields(JsonFields fields) {
    fields.onlyKeys(_mistakeKeys);
    return Mistake(
        mistake: fields.string('mistake'), why: fields.string('why'));
  }

  final String mistake;
  final String why;
}

class LearnerQuestion {
  const LearnerQuestion({required this.question, required this.answer});

  factory LearnerQuestion._fromFields(JsonFields fields) {
    fields.onlyKeys(_learnerQuestionKeys);
    return LearnerQuestion(
      question: fields.string('question'),
      answer: fields.string('answer'),
    );
  }

  final String question;
  final String answer;
}

/// Coaching for one quiz question: one entry per wrong choice.
class QuestionCoaching {
  const QuestionCoaching({required this.questionId, required this.choices});

  factory QuestionCoaching._fromFields(JsonFields fields) {
    fields.onlyKeys(_questionCoachingKeys);
    return QuestionCoaching(
      questionId: fields.string('questionId'),
      choices: List.unmodifiable(
        fields.objects('choices').map(ChoiceCoaching._fromFields),
      ),
    );
  }

  final String questionId;
  final List<ChoiceCoaching> choices;

  ChoiceCoaching? forChoice(String choiceId) {
    for (final coaching in choices) {
      if (coaching.choiceId == choiceId) return coaching;
    }
    return null;
  }
}

class ChoiceCoaching {
  const ChoiceCoaching({
    required this.choiceId,
    required this.tempting,
    required this.reread,
  });

  factory ChoiceCoaching._fromFields(JsonFields fields) {
    fields.onlyKeys(_choiceCoachingKeys);
    return ChoiceCoaching(
      choiceId: fields.string('choiceId'),
      tempting: fields.string('tempting'),
      reread: fields.string('reread'),
    );
  }

  final String choiceId;

  /// Why this wrong choice looks right.
  final String tempting;

  /// The section of the lesson that explains it.
  final String reread;
}

/// A guided session through the lesson: steps linked by `next`.
class TutorSession {
  const TutorSession({required this.start, required this.steps});

  factory TutorSession._fromFields(JsonFields fields) {
    fields.onlyKeys(_sessionKeys);
    final steps = fields
        .objects('steps')
        .map(TutorStep._fromFields)
        .toList(growable: false);
    if (steps.map((s) => s.id).toSet().length != steps.length) {
      throw const FormatException('Step ids must be unique within a session');
    }
    return TutorSession(
      start: fields.string('start'),
      steps: List.unmodifiable(steps),
    );
  }

  final String start;
  final List<TutorStep> steps;

  TutorStep? stepById(String id) {
    for (final step in steps) {
      if (step.id == id) return step;
    }
    return null;
  }
}

enum _StepKind { say, ask, end }

/// One message from the teacher in a tutor session.
sealed class TutorStep {
  const TutorStep({required this.id, required this.text});

  factory TutorStep._fromFields(JsonFields fields) {
    final id = fields.string('id');
    final text = fields.string('text');
    return switch (fields.oneOf('kind', _StepKind.values)) {
      _StepKind.say => _sayStep(fields, id, text),
      _StepKind.ask => _askStep(fields, id, text),
      _StepKind.end => _endStep(fields, id, text),
    };
  }

  final String id;
  final String text;

  /// The ids of the steps this one can lead to, in order.
  List<String> get nextIds;
}

/// The teacher says something; the learner taps Continue.
final class SayStep extends TutorStep {
  const SayStep({
    required super.id,
    required super.text,
    required this.next,
    this.sectionId,
    this.lines,
    this.showOutput,
  });

  final String next;

  /// A section whose code this step shows: [lines] of it, or all of it.
  final String? sectionId;
  final LineRange? lines;

  /// A code section whose verified `expectedOutput` this step shows.
  final String? showOutput;

  @override
  List<String> get nextIds => List.unmodifiable([next]);
}

/// The teacher asks a check-in question with 2 to 4 choices.
final class AskStep extends TutorStep {
  const AskStep(
      {required super.id, required super.text, required this.choices});

  final List<TutorChoice> choices;

  /// Exactly one choice is correct; parsing rejects anything else.
  TutorChoice get correctChoice => choices.firstWhere((c) => c.correct);

  @override
  List<String> get nextIds => List.unmodifiable(choices.map((c) => c.next));
}

/// The last step: a recap.
final class EndStep extends TutorStep {
  const EndStep({
    required super.id,
    required super.text,
    this.openFocusedGood = false,
  });

  /// Offer "See it in `<language>`": the good version in the learner's
  /// language, when the lesson has one.
  final bool openFocusedGood;

  @override
  List<String> get nextIds => const [];
}

class TutorChoice {
  const TutorChoice({
    required this.text,
    required this.correct,
    required this.reaction,
    required this.next,
  });

  factory TutorChoice._fromFields(JsonFields fields) {
    fields.onlyKeys(_tutorChoiceKeys);
    return TutorChoice(
      text: fields.string('text'),
      correct: fields.boolean('correct'),
      reaction: fields.string('reaction'),
      next: fields.string('next'),
    );
  }

  final String text;
  final bool correct;

  /// What the teacher says when the learner picks this.
  final String reaction;
  final String next;
}

SayStep _sayStep(JsonFields fields, String id, String text) {
  fields.onlyKeys(_sayStepKeys);
  return SayStep(
    id: id,
    text: text,
    next: fields.string('next'),
    sectionId: fields.optionalString('sectionId'),
    lines: LineRange._optionalFromFields(fields, 'lines'),
    showOutput: fields.optionalString('showOutput'),
  );
}

AskStep _askStep(JsonFields fields, String id, String text) {
  fields.onlyKeys(_askStepKeys);
  return AskStep(id: id, text: text, choices: _askChoices(fields, id));
}

List<TutorChoice> _askChoices(JsonFields fields, String stepId) {
  final choices = fields
      .objects('choices', minLength: _minAskChoices)
      .map(TutorChoice._fromFields)
      .toList(growable: false);
  if (choices.length > _maxAskChoices) {
    throw FormatException(
      'Step "$stepId" has more than $_maxAskChoices choices',
      choices.length,
    );
  }
  if (choices.where((c) => c.correct).length != 1) {
    throw FormatException('Step "$stepId" needs exactly one correct choice');
  }
  return List.unmodifiable(choices);
}

EndStep _endStep(JsonFields fields, String id, String text) {
  if (fields.has('next')) {
    throw FormatException('End step "$id" must not have "next"');
  }
  fields.onlyKeys(_endStepKeys);
  return EndStep(
    id: id,
    text: text,
    openFocusedGood: fields.optionalBoolean('openFocusedGood') ?? false,
  );
}
