# Offline Teacher Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give every lesson that has teacher notes an offline teacher: an "Ask the teacher" sheet on each section (hints, walkthrough, mistakes, questions), coaching after wrong quiz answers, and a Teacher tab with chat-style tutor sessions.

**Architecture:** Teacher notes are a new content type (`content/teacher/<lessonId>.json`, schema version 4) parsed into immutable domain models and validated by a pure `checkTeacherNotes` that only the contract test runs. A `TeacherRepository` serves them (missing or unreadable files come back as `TeacherNotesNotFound`, which hides the teacher). Lesson and quiz view models load notes non-fatally; new view models drive the help sheet, the Teacher tab and tutor sessions, and the session route lives inside the Teacher tab branch.

**Tech Stack:** Flutter (web), go_router 14, provider, flutter_test.

**Spec:** `docs/superpowers/specs/2026-09-28-offline-teacher-design.md`

## Global Constraints

- User-visible app name: `CodeMas`. Dart package id stays `reading_good_code`; imports are `package:reading_good_code/...`.
- Teacher files: `content/teacher/<lessonId>.json`, `schemaVersion` `4`. Schema version 4 adds teacher files only; lessons, quizzes, language profiles and library guides are unchanged.
- Widget keys fixed by the spec: `ask-teacher-<sectionId>` on lesson sections, `ask-teacher-quiz` in the quiz app bar.
- Routes: `/teacher` (Teacher tab) and `/teacher/session/:lessonId` (inside the Teacher tab branch, so the tab bar and Home stay visible).
- A lesson without teacher notes hides every teacher entry point. A file that fails to parse is logged and treated as missing. The app never runs `checkTeacherNotes`; the contract test does.
- Real teacher notes are **not** written in this plan. Tests use the fixtures `sampleTeacherNotes` (in `test/testing/fakes.dart`) and `validTeacherNotesJson()` (in `test/testing/teacher_json.dart`). The contract test must pass while `content/teacher/` holds no JSON files.
- Layering (`test/architecture/layering_test.dart`): widgets never import repositories; nothing under `lib/ui` imports `lib/data/services`; `lib/domain` imports nothing from `data` or `ui`. Services and repositories return `Result` (`Ok(value)` / `Error(error)`), never throw.
- Immutable models and lists (`List.unmodifiable`, `const` constructors); view models are the only mutable state.
- `flutter analyze` treats infos as fatal (this includes `prefer_const_constructors`, `prefer_const_literals_to_create_immutables`, `sort_child_properties_last`). In doc comments, put `<placeholders>` in backticks.
- Flutter commands (`flutter test`, `flutter analyze`, `dart format`, `flutter build`) must run with the Claude Bash sandbox disabled (it blocks writes to Flutter's cache).
- `dart format` only the files you change.
- Commit messages: `<type>: <description>` (feat, fix, refactor, docs, test, chore).
- Source files under 800 lines; functions small (under ~50 lines).
- Widget tests: lazy lists build a little past the viewport, so a widget that `scrollUntilVisible` finds can still sit under the tab bar. Before tapping it, call `await tester.ensureVisible(finder); await tester.pumpAndSettle();`.

## File map

| File | Responsibility |
|---|---|
| `lib/domain/models/schema_version.dart` | `newestSchemaVersion = 4`, `teacherNotesSinceVersion = 4` |
| `lib/domain/models/json_fields.dart` | adds `has`, `boolean`, `optionalBoolean`, `object`, `integers`, `optionalIntegers` |
| `lib/domain/models/teacher_notes.dart` (new) | `TeacherNotes`, `SectionHelp`, `LineRange`, `Walkthrough`, `Mistake`, `LearnerQuestion`, `QuestionCoaching`, `ChoiceCoaching`, `TutorSession`, `TutorStep` (sealed: `SayStep`, `AskStep`, `EndStep`), `TutorChoice`, `codeLines` |
| `lib/domain/teacher_notes_check.dart` (new) | `checkTeacherNotes(notes, lesson, quiz)` |
| `lib/data/services/content_service.dart` | `teacherDirectory`, `loadTeacherNotes`, shared `_loadOne` |
| `lib/data/repositories/teacher/teacher_repository.dart` (new) | `TeacherRepository`, `TeacherNotesNotFound` |
| `lib/data/repositories/teacher/teacher_repository_local.dart` (new) | cached local implementation |
| `lib/config/dependencies.dart` | provides `TeacherRepository` |
| `pubspec.yaml`, `content/teacher/.gitkeep` (new) | bundles the teacher folder (Flutter fails on a listed folder that does not exist) |
| `docs/contract.md` | version 4 row and the "Teacher notes" section |
| `lib/ui/teacher/view_models/help_sheet_viewmodel.dart` (new) | hint and walkthrough stepping |
| `lib/ui/teacher/widgets/code_lines_view.dart` (new) | numbered code lines with a highlighted range; verified output block |
| `lib/ui/teacher/widgets/help_sheet.dart` (new) | `showHelpSheet`, `AskTeacherButton`, `HelpSheet` |
| `lib/ui/lesson/**` | loads notes, shows `AskTeacherButton`, scrolls when an open lesson gets a new `?section=` |
| `lib/ui/quiz/view_models/quiz_viewmodel.dart` | loads notes; `selectedCoaching`, `currentCoaching`, `sectionTitle` |
| `lib/ui/quiz/widgets/quiz_coaching_sheet.dart` (new) | `TemptingNote`, `rereadSection`, `showQuizCoaching` |
| `lib/ui/quiz/widgets/quiz_screen.dart` | inline coaching and the `ask-teacher-quiz` button |
| `lib/ui/teacher/view_models/tutor_session_viewmodel.dart` (new) | session state: current step, transcript |
| `lib/ui/teacher/widgets/tutor_session_screen.dart` (new) | chat-style session screen |
| `lib/ui/teacher/view_models/teacher_viewmodel.dart` (new) | Teacher tab list |
| `lib/ui/teacher/widgets/teacher_screen.dart` (new) | Teacher tab screen |
| `lib/ui/coming_next/widgets/coming_next_screen.dart` | drops `teacherComingNext` (Extra credit keeps coming-next) |
| `lib/routing/routes.dart`, `lib/routing/router.dart` | session route; Teacher tab screen; view model wiring |
| `test/testing/fakes.dart` | `sampleTeacherNotes`, `FakeTeacherRepository` |
| `test/testing/app.dart` | `testApp(teacher:)` |
| `test/testing/teacher_json.dart` (new) | `validTeacherNotesJson()` |
| `test/testing/map_bundle.dart` (new) | `MapBundle`, an in-memory asset bundle |
| `test/content/contract_test.dart` | every teacher file passes `checkTeacherNotes` |
| `docs/teacher-notes-guide.md` (new) | authoring guide |
| `README.md` | Teacher tab description |

---

### Task 1: Schema version 4 and the teacher-notes models

**Files:**
- Modify: `lib/domain/models/schema_version.dart`
- Modify: `lib/domain/models/json_fields.dart`
- Create: `lib/domain/models/teacher_notes.dart`
- Create: `test/testing/teacher_json.dart`
- Create: `test/domain/models/teacher_notes_test.dart`
- Modify: `test/domain/models/lesson_test.dart:73`, `test/domain/models/quiz_test.dart:110` (their "unsupported version" is 4 today)
- Modify: `docs/contract.md`

**Interfaces:**
- Consumes: `JsonFields` (`string`, `optionalString`, `objects`, `strings`, `oneOf`, `schemaVersion`, `optionalObject`).
- Produces:
  - `const int newestSchemaVersion = 4;` `const int teacherNotesSinceVersion = 4;`
  - `JsonFields`: `bool has(String key)`, `bool boolean(String key)`, `bool? optionalBoolean(String key)`, `JsonFields object(String key)`, `List<int> integers(String key, {required int length, int min = 0})`, `List<int>? optionalIntegers(String key, {required int length, int min = 0})`
  - `List<String> codeLines(String source)` — lines as the code card shows them (`source.trimRight()` split on `\n`)
  - `TeacherNotes({lessonId, sections, quiz, session})`, `factory TeacherNotes.fromJson(Map<String, Object?>)`, `SectionHelp? helpFor(String sectionId)`, `QuestionCoaching? coachingFor(String questionId)`
  - `SectionHelp({sectionId, List<String> hints, List<Walkthrough> walkthrough, List<Mistake> mistakes, List<LearnerQuestion> questions})`
  - `LineRange(int start, int end)` with `contains(int line)`, value `==`, `toString()` → `'start-end'`
  - `Walkthrough({LineRange lines, String text})`, `Mistake({mistake, why})`, `LearnerQuestion({question, answer})`
  - `QuestionCoaching({questionId, List<ChoiceCoaching> choices})` with `ChoiceCoaching? forChoice(String choiceId)`; `ChoiceCoaching({choiceId, tempting, reread})`
  - `TutorSession({String start, List<TutorStep> steps})` with `TutorStep? stepById(String id)`
  - `sealed class TutorStep { String id; String text; List<String> get nextIds; }`
  - `SayStep({id, text, String next, String? sectionId, LineRange? lines, String? showOutput})`, `AskStep({id, text, List<TutorChoice> choices})` with `TutorChoice get correctChoice`, `EndStep({id, text, bool openFocusedGood = false})`
  - `TutorChoice({String text, bool correct, String reaction, String next})`
  - test helper `Map<String, Object?> validTeacherNotesJson()`

- [ ] **Step 1: Add the test JSON fixture** — `test/testing/teacher_json.dart`:

```dart
/// A teacher-notes file for `sampleLesson` in `fakes.dart`, as decoded JSON.
/// It parses, but it is not a complete set of notes (see
/// `sampleTeacherNotes` for one that passes `checkTeacherNotes`). Every call
/// returns a fresh copy, so a test can break one field.
Map<String, Object?> validTeacherNotesJson() => {
      'schemaVersion': 4,
      'lessonId': 'sample',
      'sections': [
        {
          'sectionId': 'sample.intro',
          'hints': <Object?>[],
          'walkthrough': <Object?>[],
          'mistakes': <Object?>[],
          'questions': [
            {
              'question': 'Why read before running?',
              'answer': 'Reading first tells you what to look for.',
            },
            {'question': 'How long does this take?', 'answer': 'A few minutes.'},
          ],
        },
        {
          'sectionId': 'sample.code',
          'hints': [
            'Look at what print is given.',
            'print is given the text hi.',
          ],
          'walkthrough': [
            {
              'lines': [1, 1],
              'text': 'main calls print with the text hi.',
            },
          ],
          'mistakes': [
            {
              'mistake': 'Expecting the quotes to print.',
              'why': 'Quotes only mark where the text starts and ends.',
            },
          ],
          'questions': [
            {'question': 'What is main?', 'answer': 'Where the program starts.'},
            {
              'question': 'What does => mean?',
              'answer': 'The function returns this one expression.',
            },
          ],
        },
      ],
      'quiz': [
        {
          'questionId': 'q1',
          'choices': [
            {
              'choiceId': 'b',
              'tempting': 'It sounds sure of itself.',
              'reread': 'sample.code',
            },
          ],
        },
      ],
      'session': {
        'start': 'hello',
        'steps': [
          {
            'id': 'hello',
            'kind': 'say',
            'text': 'Hi! Read this line.',
            'next': 'ask',
            'sectionId': 'sample.code',
            'lines': [1, 1],
            'showOutput': 'sample.code',
          },
          {
            'id': 'ask',
            'kind': 'ask',
            'text': 'What does it print?',
            'choices': [
              {'text': 'hi', 'correct': true, 'reaction': 'Yes.', 'next': 'bye'},
              {
                'text': 'main',
                'correct': false,
                'reaction': 'Not quite.',
                'next': 'bye',
              },
            ],
          },
          {
            'id': 'bye',
            'kind': 'end',
            'text': 'Done.',
            'openFocusedGood': true,
          },
        ],
      },
    };
```

- [ ] **Step 2: Write the failing model test** — `test/domain/models/teacher_notes_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';

import '../../testing/teacher_json.dart';

typedef _Json = Map<String, Object?>;

_Json _section(_Json json, int index) =>
    (json['sections']! as List<Object?>)[index]! as _Json;

_Json _walkthrough(_Json json) =>
    (_section(json, 1)['walkthrough']! as List<Object?>).first! as _Json;

_Json _step(_Json json, int index) =>
    ((json['session']! as _Json)['steps']! as List<Object?>)[index]! as _Json;

List<Object?> _askChoices(_Json json) =>
    _step(json, 1)['choices']! as List<Object?>;

void main() {
  test('parses every shape', () {
    final notes = TeacherNotes.fromJson(validTeacherNotesJson());

    expect(notes.lessonId, 'sample');
    final code = notes.helpFor('sample.code')!;
    expect(code.hints, hasLength(2));
    expect(code.walkthrough.single.lines, const LineRange(1, 1));
    expect(code.mistakes.single.why, isNotEmpty);
    expect(notes.helpFor('sample.intro')!.questions, hasLength(2));
    expect(notes.coachingFor('q1')!.forChoice('b')!.reread, 'sample.code');

    final session = notes.session;
    expect(session.start, 'hello');
    final hello = session.stepById('hello')! as SayStep;
    expect(hello.next, 'ask');
    expect(hello.sectionId, 'sample.code');
    expect(hello.lines, const LineRange(1, 1));
    expect(hello.showOutput, 'sample.code');
    final ask = session.stepById('ask')! as AskStep;
    expect(ask.correctChoice.text, 'hi');
    expect(ask.nextIds, ['bye', 'bye']);
    final bye = session.stepById('bye')! as EndStep;
    expect(bye.openFocusedGood, isTrue);
    expect(bye.nextIds, isEmpty);
  });

  test('lookups return null for ids they do not know', () {
    final notes = TeacherNotes.fromJson(validTeacherNotesJson());

    expect(notes.helpFor('sample.nope'), isNull);
    expect(notes.coachingFor('q9'), isNull);
    expect(notes.coachingFor('q1')!.forChoice('a'), isNull);
    expect(notes.session.stepById('nope'), isNull);
  });

  test('returns lists that cannot be changed', () {
    final notes = TeacherNotes.fromJson(validTeacherNotesJson());

    expect(() => notes.sections.clear(), throwsUnsupportedError);
    expect(() => notes.session.steps.clear(), throwsUnsupportedError);
    expect(() => notes.helpFor('sample.code')!.hints.clear(),
        throwsUnsupportedError);
  });

  test('a range knows its lines and prints as start-end', () {
    const range = LineRange(2, 4);

    expect(range.contains(1), isFalse);
    expect(range.contains(2), isTrue);
    expect(range.contains(4), isTrue);
    expect(range.contains(5), isFalse);
    expect('$range', '2-4');
  });

  test('codeLines drops trailing blank lines, as the code card does', () {
    expect(codeLines('a\nb\n\n'), ['a', 'b']);
  });

  group('rejects', () {
    final cases = <(String, void Function(_Json json))>[
      ('an older schemaVersion', (json) => json['schemaVersion'] = 3),
      ('a missing session', (json) => json.remove('session')),
      ('an empty hint', (json) => _section(json, 1)['hints'] = ['Look.', '']),
      ('lines that end before they start',
          (json) => _walkthrough(json)['lines'] = [2, 1]),
      ('a line number below 1', (json) => _walkthrough(json)['lines'] = [0, 1]),
      ('lines that are not a pair', (json) => _walkthrough(json)['lines'] = [1]),
      ('a mistake without a why',
          (json) => ((_section(json, 1)['mistakes']! as List<Object?>).first!
                  as _Json)
              .remove('why')),
      ('an unknown step kind', (json) => _step(json, 0)['kind'] = 'sing'),
      ('a step without text', (json) => _step(json, 0).remove('text')),
      ('duplicate step ids', (json) => _step(json, 2)['id'] = 'hello'),
      ('an ask step with one choice', (json) => _askChoices(json).removeLast()),
      ('an ask step with five choices',
          (json) => _step(json, 1)['choices'] = [
                for (var i = 0; i < 5; i++)
                  {
                    'text': 'choice $i',
                    'correct': i == 0,
                    'reaction': 'Noted.',
                    'next': 'bye',
                  },
              ]),
      ('an ask step with two correct choices',
          (json) => (_askChoices(json)[1]! as _Json)['correct'] = true),
      ('a choice whose correct is not a bool',
          (json) => (_askChoices(json)[1]! as _Json)['correct'] = 'no'),
      ('an end step with a next', (json) => _step(json, 2)['next'] = 'hello'),
    ];
    for (final (name, breakIt) in cases) {
      test(name, () {
        final json = validTeacherNotesJson();
        breakIt(json);

        expect(() => TeacherNotes.fromJson(json), throwsFormatException);
      });
    }
  });
}
```

- [ ] **Step 3: Run it and see it fail**

Run: `flutter test test/domain/models/teacher_notes_test.dart`
Expected: FAIL — `teacher_notes.dart` not found.

- [ ] **Step 4: Bump the schema version** — replace the whole of `lib/domain/models/schema_version.dart`:

```dart
/// Content schema versions this build reads; see `docs/contract.md`.
///
/// 1: the original lesson and quiz shapes.
/// 2: adds optional `realWorld` examples to code examples and questions.
/// 3: adds language profiles, library guides, and the csharp, html and
///    json code languages.
/// 4: adds teacher notes, one file per lesson.
const int oldestSchemaVersion = 1;
const int newestSchemaVersion = 4;

/// The first version whose files may carry `realWorld`.
const int realWorldSinceVersion = 2;

/// The version language profiles and library guides are written in.
const int languageFilesSinceVersion = 3;

/// The version teacher notes are written in.
const int teacherNotesSinceVersion = 4;
```

- [ ] **Step 4b: Keep the "unsupported version" tests about a future version** — version 4 is now supported, so in `test/domain/models/lesson_test.dart` add the import `import 'package:reading_good_code/domain/models/schema_version.dart';` and change line 73 to

```dart
      final json = _validLessonJson()
        ..['schemaVersion'] = newestSchemaVersion + 1;
```

and in `test/domain/models/quiz_test.dart` add the same import and change line 110 to

```dart
      final json = _validQuizJson()
        ..['schemaVersion'] = newestSchemaVersion + 1;
```

- [ ] **Step 5: Add the JSON readers teacher notes need** — in `lib/domain/models/json_fields.dart`, insert after `optionalInteger` (line 33):

```dart

  /// Whether [key] is present at all, even with a null value.
  bool has(String key) => _json.containsKey(key);

  bool boolean(String key) {
    final value = _json[key];
    if (value is! bool) {
      throw FormatException('"$key" must be true or false', value);
    }
    return value;
  }

  bool? optionalBoolean(String key) =>
      _json[key] == null ? null : boolean(key);

  /// A required list of exactly [length] integers, each at least [min].
  List<int> integers(String key, {required int length, int min = 0}) {
    final value = _json[key];
    final isValid = value is List &&
        value.length == length &&
        value.every((item) => item is int && item >= min);
    if (!isValid) {
      throw FormatException('"$key" must hold $length integers >= $min', value);
    }
    return List.unmodifiable(value.cast<int>());
  }

  List<int>? optionalIntegers(String key, {required int length, int min = 0}) =>
      _json[key] == null ? null : integers(key, length: length, min: min);
```

and insert after `optionalObject` (after its closing brace):

```dart

  JsonFields object(String key) {
    final value = optionalObject(key);
    if (value == null) {
      throw FormatException('"$key" must be an object', value);
    }
    return value;
  }
```

- [ ] **Step 6: Write the models** — `lib/domain/models/teacher_notes.dart`:

```dart
import 'json_fields.dart';
import 'schema_version.dart';

const int _minAskChoices = 2;
const int _maxAskChoices = 4;
const int _lineRangeLength = 2;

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
    final fields = JsonFields(json);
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

  factory SectionHelp._fromFields(JsonFields fields) => SectionHelp(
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

  static LineRange _fromFields(JsonFields fields, String key) => _fromPair(
      fields.integers(key, length: _lineRangeLength, min: 1), key);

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

  factory Walkthrough._fromFields(JsonFields fields) => Walkthrough(
        lines: LineRange._fromFields(fields, 'lines'),
        text: fields.string('text'),
      );

  final LineRange lines;
  final String text;
}

class Mistake {
  const Mistake({required this.mistake, required this.why});

  factory Mistake._fromFields(JsonFields fields) =>
      Mistake(mistake: fields.string('mistake'), why: fields.string('why'));

  final String mistake;
  final String why;
}

class LearnerQuestion {
  const LearnerQuestion({required this.question, required this.answer});

  factory LearnerQuestion._fromFields(JsonFields fields) => LearnerQuestion(
        question: fields.string('question'),
        answer: fields.string('answer'),
      );

  final String question;
  final String answer;
}

/// Coaching for one quiz question: one entry per wrong choice.
class QuestionCoaching {
  const QuestionCoaching({required this.questionId, required this.choices});

  factory QuestionCoaching._fromFields(JsonFields fields) => QuestionCoaching(
        questionId: fields.string('questionId'),
        choices: List.unmodifiable(
          fields.objects('choices').map(ChoiceCoaching._fromFields),
        ),
      );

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

  factory ChoiceCoaching._fromFields(JsonFields fields) => ChoiceCoaching(
        choiceId: fields.string('choiceId'),
        tempting: fields.string('tempting'),
        reread: fields.string('reread'),
      );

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
      _StepKind.say => SayStep(
          id: id,
          text: text,
          next: fields.string('next'),
          sectionId: fields.optionalString('sectionId'),
          lines: LineRange._optionalFromFields(fields, 'lines'),
          showOutput: fields.optionalString('showOutput'),
        ),
      _StepKind.ask =>
        AskStep(id: id, text: text, choices: _askChoices(fields, id)),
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
  const AskStep({required super.id, required super.text, required this.choices});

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

  factory TutorChoice._fromFields(JsonFields fields) => TutorChoice(
        text: fields.string('text'),
        correct: fields.boolean('correct'),
        reaction: fields.string('reaction'),
        next: fields.string('next'),
      );

  final String text;
  final bool correct;

  /// What the teacher says when the learner picks this.
  final String reaction;
  final String next;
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
  return EndStep(
    id: id,
    text: text,
    openFocusedGood: fields.optionalBoolean('openFocusedGood') ?? false,
  );
}
```

- [ ] **Step 7: Run it and see it pass**

Run: `flutter test test/domain/models/teacher_notes_test.dart`
Expected: all PASS.

- [ ] **Step 8: Document version 4** — in `docs/contract.md`:

Line 11 becomes: `The app reads \`schemaVersion\` 1 to 4.`

Add a row to the version table after the `| 3 | ...` row:

```markdown
| 4 | Adds teacher notes, one file per lesson (approved 2026-09-28) |
```

Insert this section after the "Library guide" section (before `## Progress`):

````markdown
## Teacher notes

File: `content/teacher/<lessonId>.json`. Optional: a lesson without one
hides its teacher entry points. How to write them:
`docs/teacher-notes-guide.md`. `checkTeacherNotes`
(`lib/domain/teacher_notes_check.dart`) enforces every rule below, and the
contract test runs it on every file. `content/teacher/` must be listed
under `assets` in `pubspec.yaml`.

| Field | Type | Rules |
|---|---|---|
| `schemaVersion` | int | `4` |
| `lessonId` | string | an existing lesson's `id`; equals the file name |
| `sections` | SectionHelp[] | exactly one per section of the lesson, in lesson order |
| `quiz` | QuestionCoaching[] | exactly one per question of the lesson's quiz, in quiz order |
| `session` | Session | |

### SectionHelp

| Field | Type | Rules |
|---|---|---|
| `sectionId` | string | a section of this lesson |
| `hints` | string[] | code sections: 2–3, from a nudge to nearly the answer; other sections: empty |
| `walkthrough` | Walkthrough[] | code sections: at least 1, in line order, not overlapping; other sections: empty |
| `mistakes` | Mistake[] | 0–3 |
| `questions` | LearnerQuestion[] | 2–4 |

Walkthrough: `lines` (int[2], 1-based, inclusive, within the code's line
count, start ≤ end) and `text` (non-empty). Lines are counted as the code
card shows them, with trailing blank lines dropped. Mistake: `mistake`,
`why` (non-empty). LearnerQuestion: `question`, `answer` (non-empty).

### QuestionCoaching

| Field | Type | Rules |
|---|---|---|
| `questionId` | string | a question of the lesson's quiz |
| `choices` | ChoiceCoaching[] | exactly one per wrong choice; none for the correct choice |

ChoiceCoaching: `choiceId` (a wrong choice of that question), `tempting`
(non-empty: why it looks right), `reread` (a section id of this lesson).

### Session

`start` (a step id) and `steps` (Step[]). A step has a unique `id`, a
`kind` and `text` (non-empty), plus:

| Kind | Fields | Rules |
|---|---|---|
| `say` | `next`; optional `sectionId`, `lines`, `showOutput` | `lines` needs `sectionId` (a code section) and fits its code; `showOutput` is a code section id with an expected output |
| `ask` | `choices`: 2–4 of `{text, correct, reaction, next}` | exactly one `correct: true`; every `reaction` non-empty |
| `end` | optional `openFocusedGood` (bool) | no `next`; `openFocusedGood` offers "See it in `<language>`" |

Graph rules:

- Every `next` and `start` names a step in this session (a `next` that
  names nothing is a dead end).
- Every step is reachable from `start`.
- No cycles. A "try again" is a new step (for example `q2-retry`), not a
  jump back.
- Every path ends at an `end` step.
- The **main path** is the path from `start` that takes each `ask` step's
  correct choice. Every path from a step off the main path reaches a
  main-path step within 4 `next` hops.
- 8–16 main-path steps, at least 2 of them `ask` steps.
````

- [ ] **Step 9: Run the domain tests and analyze**

Run: `flutter test test/domain && flutter analyze`
Expected: all PASS; `No issues found!`

- [ ] **Step 10: Commit**

```bash
git add lib/domain/models/schema_version.dart lib/domain/models/json_fields.dart lib/domain/models/teacher_notes.dart test/testing/teacher_json.dart test/domain/models/teacher_notes_test.dart test/domain/models/lesson_test.dart test/domain/models/quiz_test.dart docs/contract.md
git commit -m "feat: teacher notes content type (schema version 4)"
```

---

### Task 2: `checkTeacherNotes` and the sample notes fixture

**Files:**
- Create: `lib/domain/teacher_notes_check.dart`
- Modify: `test/testing/fakes.dart` (add `sampleTeacherNotes`)
- Create: `test/domain/teacher_notes_check_test.dart`

**Interfaces:**
- Consumes: Task 1's models and `codeLines`; `Lesson`, `Section`, `Quiz`, `Question` (`isCorrect`).
- Produces:
  - `List<String> checkTeacherNotes(TeacherNotes notes, Lesson lesson, Quiz quiz)` — unmodifiable, empty when valid.
  - `const TeacherNotes sampleTeacherNotes` in `test/testing/fakes.dart`, valid for `sampleLesson`/`sampleQuiz`. Session step ids (main path in order): `hello` (say), `look-code` (say, `sample.code` lines 1-1), `predict` (ask: choice 0 "It prints hi" correct → `output`; choice 1 "It prints main" wrong → `predict-help`), `output` (say, `showOutput: sample.code`), `python` (say, `sample.python`), `compare` (ask: choice 0 "Yes, both print hi" correct → `recap`; choice 1 "No, only Dart prints" wrong → `compare-retry`), `recap` (say), `done` (end, `openFocusedGood: true`). Off the main path: `predict-help` → `output`; `compare-retry` (ask: correct → `recap`, wrong → `compare-help`); `compare-help` → `recap`.
  - Exact problem messages (tests match them):
    - `lessonId "<id>" does not match lesson "<id>"`
    - `sections: "<id>" is not a section of this lesson`
    - `sections: need one entry per lesson section, in lesson order: <ids>`
    - `<sectionId>: only code sections have hints` / `<sectionId>: a code section needs 2 to 3 hints`
    - `<sectionId>: only code sections have a walkthrough` / `<sectionId>: a code section needs at least one walkthrough step`
    - `<sectionId>: walkthrough lines <a-b> go past line <n>, the last line of the code`
    - `<sectionId>: walkthrough lines <a-b> overlap or come before the step before them`
    - `<sectionId>: at most 3 common mistakes` / `<sectionId>: needs 2 to 4 learner questions`
    - `quiz: "<id>" is not a question in quiz "<id>"` / `quiz: need one entry per question, in quiz order: <ids>`
    - `<qid>: "<cid>" is not a choice of this question` / `<qid>: "<cid>" is the correct answer; coach only wrong choices`
    - `<qid>: reread "<id>" is not a section of this lesson` / `<qid>: missing coaching for wrong choice "<cid>"` / `<qid>: coach each wrong choice only once`
    - `session: start "<id>" is not a step` / `step "<id>": next "<id>" is not a step in this session`
    - `step "<id>": sectionId "<id>" is not a section of this lesson` / `step "<id>": lines need a code section in sectionId`
    - `step "<id>": lines <a-b> go past line <n>, the last line of the code`
    - `step "<id>": showOutput "<id>" is not a code section with an expected output`
    - `step "<id>" cannot be reached from start`
    - `session: steps form a cycle through "<id>"; a retry must be a new step`
    - `session: the main path has <n> steps; it needs 8 to 16` / `session: the main path has <n> ask steps; it needs at least 2`
    - `step "<id>" does not rejoin the main path within 4 steps`

- [ ] **Step 1: Add the sample notes fixture** — in `test/testing/fakes.dart`, add the import `import 'package:reading_good_code/domain/models/teacher_notes.dart';` (keep imports sorted) and add after `sampleQuiz`:

```dart
/// Teacher notes for [sampleLesson] that pass `checkTeacherNotes`.
const sampleTeacherNotes = TeacherNotes(
  lessonId: 'sample',
  sections: [
    SectionHelp(
      sectionId: 'sample.intro',
      hints: [],
      walkthrough: [],
      mistakes: [],
      questions: [
        LearnerQuestion(
          question: 'Why read before running?',
          answer: 'Reading first tells you what to look for.',
        ),
        LearnerQuestion(
          question: 'How long does this take?',
          answer: 'A few minutes.',
        ),
      ],
    ),
    SectionHelp(
      sectionId: 'sample.code',
      hints: ['Look at what print is given.', 'print is given the text hi.'],
      walkthrough: [
        Walkthrough(
          lines: LineRange(1, 1),
          text: 'main calls print with the text hi.',
        ),
      ],
      mistakes: [
        Mistake(
          mistake: 'Expecting the quotes to print.',
          why: 'Quotes only mark where the text starts and ends.',
        ),
      ],
      questions: [
        LearnerQuestion(
          question: 'What is main?',
          answer: 'Where the program starts.',
        ),
        LearnerQuestion(
          question: 'What does => mean?',
          answer: 'The function returns this one expression.',
        ),
      ],
    ),
    SectionHelp(
      sectionId: 'sample.python',
      hints: ['Python needs no main here.', 'The one line prints hi.'],
      walkthrough: [
        Walkthrough(lines: LineRange(1, 1), text: 'print writes hi.'),
      ],
      mistakes: [],
      questions: [
        LearnerQuestion(
          question: 'Where is main?',
          answer: 'A Python script runs from the top.',
        ),
        LearnerQuestion(
          question: 'Why single quotes?',
          answer: 'Python accepts either kind.',
        ),
      ],
    ),
  ],
  quiz: [
    QuestionCoaching(questionId: 'q1', choices: [
      ChoiceCoaching(
        choiceId: 'b',
        tempting: 'Wrong sounds like it could be a trick.',
        reread: 'sample.code',
      ),
    ]),
    QuestionCoaching(questionId: 'q2', choices: [
      ChoiceCoaching(
        choiceId: 'a',
        tempting: 'The first choice is often right.',
        reread: 'sample.intro',
      ),
    ]),
  ],
  session: TutorSession(start: 'hello', steps: [
    SayStep(
      id: 'hello',
      text: 'Hi! Let us read this lesson together.',
      next: 'look-code',
    ),
    SayStep(
      id: 'look-code',
      text: 'Here is the Dart version. Read the line below.',
      next: 'predict',
      sectionId: 'sample.code',
      lines: LineRange(1, 1),
    ),
    AskStep(id: 'predict', text: 'What do you think it prints?', choices: [
      TutorChoice(
        text: 'It prints hi',
        correct: true,
        reaction: 'Yes, it prints the text it is given.',
        next: 'output',
      ),
      TutorChoice(
        text: 'It prints main',
        correct: false,
        reaction: 'Not quite: main is the name of the function.',
        next: 'predict-help',
      ),
    ]),
    SayStep(
      id: 'predict-help',
      text: 'main is where the program starts. '
          'The text inside print is what shows up.',
      next: 'output',
    ),
    SayStep(
      id: 'output',
      text: 'Here is what it really prints.',
      next: 'python',
      showOutput: 'sample.code',
    ),
    SayStep(
      id: 'python',
      text: 'Python says the same thing in one line.',
      next: 'compare',
      sectionId: 'sample.python',
    ),
    AskStep(
      id: 'compare',
      text: 'Do both versions print the same thing?',
      choices: [
        TutorChoice(
          text: 'Yes, both print hi',
          correct: true,
          reaction: 'Right: same idea, two languages.',
          next: 'recap',
        ),
        TutorChoice(
          text: 'No, only Dart prints',
          correct: false,
          reaction: 'Look again: Python prints too.',
          next: 'compare-retry',
        ),
      ],
    ),
    AskStep(
      id: 'compare-retry',
      text: 'Try once more: does the Python line print?',
      choices: [
        TutorChoice(
          text: 'Yes, it prints hi',
          correct: true,
          reaction: 'Exactly.',
          next: 'recap',
        ),
        TutorChoice(
          text: 'No',
          correct: false,
          reaction: 'print always writes its text out.',
          next: 'compare-help',
        ),
      ],
    ),
    SayStep(
      id: 'compare-help',
      text: 'print shows its text in every language here.',
      next: 'recap',
    ),
    SayStep(
      id: 'recap',
      text: 'You read a program and predicted its output. Nice work.',
      next: 'done',
    ),
    EndStep(
      id: 'done',
      text: 'That is the lesson. Try the quiz next.',
      openFocusedGood: true,
    ),
  ]),
);
```

- [ ] **Step 2: Write the failing check test** — `test/domain/teacher_notes_check_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/domain/teacher_notes_check.dart';

import '../testing/fakes.dart';

List<String> _check(TeacherNotes notes) =>
    checkTeacherNotes(notes, sampleLesson, sampleQuiz);

TeacherNotes _notes({
  String lessonId = 'sample',
  List<SectionHelp>? sections,
  List<QuestionCoaching>? quiz,
  TutorSession? session,
}) =>
    TeacherNotes(
      lessonId: lessonId,
      sections: sections ?? sampleTeacherNotes.sections,
      quiz: quiz ?? sampleTeacherNotes.quiz,
      session: session ?? sampleTeacherNotes.session,
    );

/// The sample notes with one section's help changed.
TeacherNotes _withHelp(
  String sectionId, {
  String? newId,
  List<String>? hints,
  List<Walkthrough>? walkthrough,
}) =>
    _notes(sections: [
      for (final help in sampleTeacherNotes.sections)
        if (help.sectionId == sectionId)
          SectionHelp(
            sectionId: newId ?? help.sectionId,
            hints: hints ?? help.hints,
            walkthrough: walkthrough ?? help.walkthrough,
            mistakes: help.mistakes,
            questions: help.questions,
          )
        else
          help,
    ]);

/// The sample session with steps replaced by id, [extra] steps added and
/// maybe another [start].
TeacherNotes _withSteps({
  Map<String, TutorStep> replace = const {},
  List<TutorStep> extra = const [],
  String start = 'hello',
}) =>
    _notes(
      session: TutorSession(start: start, steps: [
        for (final step in sampleTeacherNotes.session.steps)
          replace[step.id] ?? step,
        ...extra,
      ]),
    );

/// Makes `predict-help` rejoin the main path (at `output`) after [hops]
/// hops, through the extra steps `r2` to `r<hops>`.
TeacherNotes _branchOf(int hops) => _withSteps(
      replace: {
        'predict-help':
            const SayStep(id: 'predict-help', text: 'Step 1.', next: 'r2'),
      },
      extra: [
        for (var i = 2; i <= hops; i++)
          SayStep(
            id: 'r$i',
            text: 'Step $i.',
            next: i == hops ? 'output' : 'r${i + 1}',
          ),
      ],
    );

void main() {
  test('the sample notes pass', () {
    expect(_check(sampleTeacherNotes), isEmpty);
  });

  test('flags notes written for another lesson', () {
    expect(_check(_notes(lessonId: 'other')),
        contains('lessonId "other" does not match lesson "sample"'));
  });

  group('sections', () {
    test('flags a section the lesson does not have', () {
      expect(
        _check(_withHelp('sample.python', newId: 'sample.nope')),
        containsAll([
          'sections: "sample.nope" is not a section of this lesson',
          'sections: need one entry per lesson section, in lesson order: '
              'sample.intro, sample.code, sample.python',
        ]),
      );
    });

    test('flags hints on a section without code', () {
      expect(_check(_withHelp('sample.intro', hints: ['Read it.'])),
          contains('sample.intro: only code sections have hints'));
    });

    test('flags a code section with a single hint', () {
      expect(_check(_withHelp('sample.code', hints: ['Look.'])),
          contains('sample.code: a code section needs 2 to 3 hints'));
    });

    test('flags overlapping walkthrough steps', () {
      final notes = _withHelp('sample.python', walkthrough: const [
        Walkthrough(lines: LineRange(1, 1), text: 'One.'),
        Walkthrough(lines: LineRange(1, 1), text: 'Again.'),
      ]);

      expect(
        _check(notes),
        contains('sample.python: walkthrough lines 1-1 overlap or come '
            'before the step before them'),
      );
    });

    test('flags walkthrough lines outside the code', () {
      final notes = _withHelp('sample.code', walkthrough: const [
        Walkthrough(lines: LineRange(1, 2), text: 'Too far.'),
      ]);

      expect(
        _check(notes),
        contains('sample.code: walkthrough lines 1-2 go past line 1, '
            'the last line of the code'),
      );
    });
  });

  group('quiz', () {
    test('flags a wrong choice with no coaching', () {
      final notes = _notes(quiz: [
        const QuestionCoaching(questionId: 'q1', choices: []),
        sampleTeacherNotes.quiz[1],
      ]);

      expect(_check(notes),
          contains('q1: missing coaching for wrong choice "b"'));
    });

    test('flags coaching for the correct choice', () {
      final notes = _notes(quiz: [
        QuestionCoaching(questionId: 'q1', choices: [
          ...sampleTeacherNotes.quiz[0].choices,
          const ChoiceCoaching(
            choiceId: 'a',
            tempting: 'It is right.',
            reread: 'sample.code',
          ),
        ]),
        sampleTeacherNotes.quiz[1],
      ]);

      expect(_check(notes),
          contains('q1: "a" is the correct answer; coach only wrong choices'));
    });

    test('flags a reread that is not a section of the lesson', () {
      final notes = _notes(quiz: [
        sampleTeacherNotes.quiz[0],
        const QuestionCoaching(questionId: 'q2', choices: [
          ChoiceCoaching(choiceId: 'a', tempting: 'x', reread: 'sample.nope'),
        ]),
      ]);

      expect(_check(notes),
          contains('q2: reread "sample.nope" is not a section of this lesson'));
    });
  });

  group('session', () {
    test('flags a step that cannot be reached', () {
      final notes = _withSteps(extra: const [
        SayStep(id: 'orphan', text: 'Lost.', next: 'done'),
      ]);

      expect(_check(notes), contains('step "orphan" cannot be reached from start'));
    });

    test('flags a cycle', () {
      final notes = _withSteps(replace: {
        'recap': const SayStep(id: 'recap', text: 'Again!', next: 'hello'),
      });

      expect(
        _check(notes),
        contains('session: steps form a cycle through "hello"; '
            'a retry must be a new step'),
      );
    });

    test('flags a dead end: a next that names no step', () {
      final notes = _withSteps(replace: {
        'recap': const SayStep(id: 'recap', text: 'Bye.', next: 'nowhere'),
      });

      expect(_check(notes),
          contains('step "recap": next "nowhere" is not a step in this session'));
    });

    test('flags a branch that rejoins the main path after 5 hops', () {
      expect(_check(_branchOf(5)), [
        'step "predict-help" does not rejoin the main path within 4 steps',
      ]);
    });

    test('accepts a branch that rejoins after 4 hops', () {
      expect(_check(_branchOf(4)), isEmpty);
    });

    test('flags a main path with too few ask steps', () {
      final notes = _withSteps(replace: {
        'compare': const SayStep(
          id: 'compare',
          text: 'Both print hi.',
          next: 'recap',
        ),
      });

      expect(_check(notes),
          contains('session: the main path has 1 ask steps; it needs at least 2'));
    });

    test('flags a main path that is too short', () {
      expect(_check(_withSteps(start: 'python')),
          contains('session: the main path has 4 steps; it needs 8 to 16'));
    });

    test('flags say-step lines outside the code', () {
      final notes = _withSteps(replace: {
        'look-code': const SayStep(
          id: 'look-code',
          text: 'Read these.',
          next: 'predict',
          sectionId: 'sample.code',
          lines: LineRange(1, 3),
        ),
      });

      expect(
        _check(notes),
        contains('step "look-code": lines 1-3 go past line 1, '
            'the last line of the code'),
      );
    });

    test('flags showOutput on a section without an expected output', () {
      final notes = _withSteps(replace: {
        'output': const SayStep(
          id: 'output',
          text: 'Look.',
          next: 'python',
          showOutput: 'sample.intro',
        ),
      });

      expect(
        _check(notes),
        contains('step "output": showOutput "sample.intro" is not a code '
            'section with an expected output'),
      );
    });
  });
}
```

- [ ] **Step 3: Run it and see it fail**

Run: `flutter test test/domain/teacher_notes_check_test.dart`
Expected: FAIL — `teacher_notes_check.dart` not found.

- [ ] **Step 4: Implement the check** — `lib/domain/teacher_notes_check.dart`:

```dart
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
    longest = hops == null || longest == null
        ? null
        : math.max(longest, hops + 1);
  }
  memo[id] = longest;
  return longest;
}
```

- [ ] **Step 5: Run it and see it pass**

Run: `flutter test test/domain/teacher_notes_check_test.dart`
Expected: all PASS.

- [ ] **Step 6: Full checks**

Run: `flutter analyze && flutter test`
Expected: `No issues found!`; all PASS.

- [ ] **Step 7: Commit**

```bash
git add lib/domain/teacher_notes_check.dart test/testing/fakes.dart test/domain/teacher_notes_check_test.dart
git commit -m "feat: checkTeacherNotes validates teacher notes against their lesson"
```

---
### Task 3: Load teacher notes

**Files:**
- Modify: `lib/data/services/content_service.dart`
- Create: `lib/data/repositories/teacher/teacher_repository.dart`
- Create: `lib/data/repositories/teacher/teacher_repository_local.dart`
- Modify: `pubspec.yaml`; Create: `content/teacher/.gitkeep`
- Modify: `lib/config/dependencies.dart`
- Modify: `test/testing/fakes.dart` (`FakeTeacherRepository`), `test/testing/app.dart` (`teacher:`)
- Create: `test/testing/map_bundle.dart`
- Test: `test/data/services/content_service_test.dart`, `test/data/repositories/teacher_repository_local_test.dart` (new)

**Interfaces:**
- Consumes: `TeacherNotes.fromJson` (Task 1); `sampleTeacherNotes` (Task 2); `validTeacherNotesJson()` (Task 1).
- Produces:
  - `const String teacherDirectory = 'content/teacher/';`
  - `ContentService.loadTeacherNotes(String lessonId)` → `Future<Result<TeacherNotes>>`; a missing file is `Error(ContentNotFoundException)`.
  - `abstract class TeacherRepository { Future<Result<TeacherNotes>> getNotes(String lessonId); }`
  - `class TeacherNotesNotFound implements Exception { const TeacherNotesNotFound(this.lessonId); final String lessonId; }`
  - `TeacherRepositoryLocal({required ContentService contentService})` — caches successes; missing or unreadable files return `Error(TeacherNotesNotFound)`, unreadable ones logged with `debugPrint`.
  - `FakeTeacherRepository({Map<String, TeacherNotes> notes = const {'sample': sampleTeacherNotes}})`
  - `testApp({..., FakeTeacherRepository? teacher, ...})`
  - `MapBundle(Map<String, String> files)` — test asset bundle; unknown paths throw `FlutterError` like a missing asset.

- [ ] **Step 1: Add the in-memory bundle** — `test/testing/map_bundle.dart`:

```dart
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// An asset bundle holding exactly [files] (path to contents). Any other
/// path fails the way a missing bundled asset does, with a [FlutterError].
class MapBundle extends CachingAssetBundle {
  MapBundle(this.files);

  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final contents = files[key];
    if (contents == null) {
      throw FlutterError('Unable to load asset: "$key".');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(contents)));
  }
}
```

- [ ] **Step 2: Write the failing service tests** — in `test/data/services/content_service_test.dart` add the imports

```dart
import 'package:reading_good_code/domain/models/teacher_notes.dart';

import '../../testing/map_bundle.dart';
import '../../testing/teacher_json.dart';
```

and append inside `main()`:

```dart
  test('loads the teacher notes for a lesson', () async {
    final service = ContentService(MapBundle({
      'content/teacher/sample.json': jsonEncode(validTeacherNotesJson()),
    }));

    final result = await service.loadTeacherNotes('sample');

    expect((result as Ok<TeacherNotes>).value.lessonId, 'sample');
  });

  test('reports a lesson without teacher notes as content not found',
      () async {
    final service = ContentService(MapBundle(const {}));

    final result = await service.loadTeacherNotes('sample');

    expect((result as Error<TeacherNotes>).error,
        isA<ContentNotFoundException>());
  });
```

- [ ] **Step 3: Write the failing repository test** — `test/data/repositories/teacher_repository_local_test.dart`:

```dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/repositories/teacher/teacher_repository.dart';
import 'package:reading_good_code/data/repositories/teacher/teacher_repository_local.dart';
import 'package:reading_good_code/data/services/content_service.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/utils/result.dart';

import '../../testing/map_bundle.dart';
import '../../testing/teacher_json.dart';

TeacherRepositoryLocal _repositoryWith(Map<String, String> files) =>
    TeacherRepositoryLocal(contentService: ContentService(MapBundle(files)));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('returns the notes for a lesson', () async {
    final repository = _repositoryWith({
      'content/teacher/sample.json': jsonEncode(validTeacherNotesJson()),
    });

    final result = await repository.getNotes('sample');

    expect((result as Ok<TeacherNotes>).value.lessonId, 'sample');
  });

  test('keeps the notes after the first load', () async {
    final repository = _repositoryWith({
      'content/teacher/sample.json': jsonEncode(validTeacherNotesJson()),
    });

    final first = await repository.getNotes('sample');
    final second = await repository.getNotes('sample');

    expect(
      identical((first as Ok<TeacherNotes>).value,
          (second as Ok<TeacherNotes>).value),
      isTrue,
    );
  });

  test('reports a lesson without notes as TeacherNotesNotFound', () async {
    final result = await _repositoryWith(const {}).getNotes('sample');

    expect((result as Error<TeacherNotes>).error, isA<TeacherNotesNotFound>());
  });

  test('treats a file that fails to parse as not found', () async {
    final repository = _repositoryWith({
      'content/teacher/sample.json': '{"schemaVersion": 4',
    });

    final result = await repository.getNotes('sample');

    expect((result as Error<TeacherNotes>).error, isA<TeacherNotesNotFound>());
  });
}
```

- [ ] **Step 4: Run them and see them fail**

Run: `flutter test test/data`
Expected: FAIL — `loadTeacherNotes` and `teacher_repository*.dart` not found.

- [ ] **Step 5: Load teacher files in the content service** — in `lib/data/services/content_service.dart`:

Add the import `import '../../domain/models/teacher_notes.dart';` after the `quiz.dart` import, and the constant after `libraryDirectory`:

```dart
const String teacherDirectory = 'content/teacher/';
```

Change the class doc's first line to `/// Reads the JSON bundled from the \`content/\` folder.`

Replace `loadQuiz` with:

```dart
  Future<Result<Quiz>> loadQuiz(String quizId) =>
      _loadOne('$quizzesDirectory$quizId.json', Quiz.fromJson);

  /// The teacher notes for [lessonId]. A lesson without a file comes back
  /// as a [ContentNotFoundException] error.
  Future<Result<TeacherNotes>> loadTeacherNotes(String lessonId) =>
      _loadOne('$teacherDirectory$lessonId.json', TeacherNotes.fromJson);

  /// Parses the one bundled JSON file at [path].
  Future<Result<T>> _loadOne<T>(
    String path,
    T Function(Map<String, Object?> json) parse,
  ) async {
    try {
      return Result.ok(parse(await _readJson(path)));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }
```

- [ ] **Step 6: Add the repository** — `lib/data/repositories/teacher/teacher_repository.dart`:

```dart
import '../../../domain/models/teacher_notes.dart';
import '../../../utils/result.dart';

/// The single source of truth for teacher notes.
abstract class TeacherRepository {
  /// The notes for [lessonId], or a [TeacherNotesNotFound] error when the
  /// lesson has none yet. The UI then hides that lesson's teacher.
  Future<Result<TeacherNotes>> getNotes(String lessonId);
}

/// A lesson has no usable teacher notes: none written yet, or a file that
/// could not be read.
class TeacherNotesNotFound implements Exception {
  const TeacherNotesNotFound(this.lessonId);

  final String lessonId;

  @override
  String toString() => 'No teacher notes for lesson "$lessonId"';
}
```

`lib/data/repositories/teacher/teacher_repository_local.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../../domain/models/teacher_notes.dart';
import '../../../utils/result.dart';
import '../../services/content_service.dart';
import 'teacher_repository.dart';

/// Serves bundled teacher notes, caching each lesson's after the first
/// successful load.
///
/// A file that fails to parse is logged and treated as missing, so a bad
/// file never breaks a lesson; the contract test stops one being committed.
class TeacherRepositoryLocal implements TeacherRepository {
  TeacherRepositoryLocal({required ContentService contentService})
      : _contentService = contentService;

  final ContentService _contentService;
  final Map<String, TeacherNotes> _notes = {};

  @override
  Future<Result<TeacherNotes>> getNotes(String lessonId) async {
    final cached = _notes[lessonId];
    if (cached != null) return Result.ok(cached);
    final result = await _contentService.loadTeacherNotes(lessonId);
    switch (result) {
      case Ok(:final value):
        _notes[lessonId] = value;
        return result;
      case Error(:final error):
        if (error is! ContentNotFoundException) {
          debugPrint('Unreadable teacher notes for $lessonId: $error');
        }
        return Result.error(TeacherNotesNotFound(lessonId));
    }
  }
}
```

- [ ] **Step 7: Bundle the teacher folder** — in `pubspec.yaml`, under `flutter: assets:`, add after `    - content/languages/`:

```yaml
    - content/teacher/
```

Flutter fails the build when a listed asset folder does not exist, and git does not keep empty folders, so add an empty placeholder:

Run: `touch content/teacher/.gitkeep`

- [ ] **Step 8: Provide the repository** — in `lib/config/dependencies.dart`, add the imports

```dart
import '../data/repositories/teacher/teacher_repository.dart';
import '../data/repositories/teacher/teacher_repository_local.dart';
```

(after the `session_repository_local.dart` import) and, after the `Provider<LibraryRepository>` entry:

```dart
      Provider<TeacherRepository>(
        create: (context) =>
            TeacherRepositoryLocal(contentService: context.read()),
      ),
```

- [ ] **Step 9: Fake it for tests** — in `test/testing/fakes.dart` add the import `import 'package:reading_good_code/data/repositories/teacher/teacher_repository.dart';` (sorted with the other repository imports) and append:

```dart
class FakeTeacherRepository implements TeacherRepository {
  FakeTeacherRepository({
    this.notes = const {'sample': sampleTeacherNotes},
  });

  /// Notes by lesson id; a lesson missing here has none yet.
  final Map<String, TeacherNotes> notes;

  @override
  Future<Result<TeacherNotes>> getNotes(String lessonId) async {
    final found = notes[lessonId];
    return found == null
        ? Result.error(TeacherNotesNotFound(lessonId))
        : Result.ok(found);
  }
}
```

In `test/testing/app.dart` add the import `import 'package:reading_good_code/data/repositories/teacher/teacher_repository.dart';` (after the session repository import), the parameter `FakeTeacherRepository? teacher,` after `FakeLibraryRepository? library,`, and the provider after the `LibraryRepository` one:

```dart
        Provider<TeacherRepository>.value(
            value: teacher ?? FakeTeacherRepository()),
```

- [ ] **Step 10: Run the tests and see them pass**

Run: `flutter test test/data && flutter test`
Expected: all PASS.

- [ ] **Step 11: Analyze**

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 12: Commit**

```bash
git add lib/data/services/content_service.dart lib/data/repositories/teacher pubspec.yaml content/teacher/.gitkeep lib/config/dependencies.dart test/testing/fakes.dart test/testing/app.dart test/testing/map_bundle.dart test/data/services/content_service_test.dart test/data/repositories/teacher_repository_local_test.dart
git commit -m "feat: load teacher notes through a TeacherRepository"
```

---

### Task 4: Contract test over `content/teacher/`

**Files:**
- Modify: `test/content/contract_test.dart`

**Interfaces:**
- Consumes: `TeacherNotes.fromJson` (Task 1), `checkTeacherNotes` (Task 2), the pubspec entry (Task 3).
- Produces: a `teacher notes` group that passes with no teacher files and fails, listing every problem, on any file that breaks the contract.

- [ ] **Step 1: Add the teacher-notes group** — in `test/content/contract_test.dart` add the imports (sorted):

```dart
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/domain/teacher_notes_check.dart';
```

and append inside `main()`, after the `library` group:

```dart
  group('teacher notes', () {
    // Optional per lesson: the folder may hold no JSON files yet.
    final teacherJson = Directory('content/teacher').existsSync()
        ? _readDirectory('content/teacher')
        : const <String, Map<String, Object?>>{};

    test('each file names an existing lesson and passes checkTeacherNotes',
        () {
      for (final MapEntry(key: fileName, value: json) in teacherJson.entries) {
        final path = 'content/teacher/$fileName.json';
        expect(lessonJson.keys, contains(fileName),
            reason: '$path names no lesson');
        final lesson = Lesson.fromJson(lessonJson[fileName]!);
        final quiz = Quiz.fromJson(quizJson[lesson.quizId]!);

        expect(checkTeacherNotes(TeacherNotes.fromJson(json), lesson, quiz),
            isEmpty,
            reason: path);
      }
    });

    test('the teacher folder is listed as an asset in pubspec.yaml', () {
      expect(File('pubspec.yaml').readAsStringSync(),
          contains('- content/teacher/'));
    });
  });
```

- [ ] **Step 2: Run it: it passes with no teacher files**

Run: `flutter test test/content/contract_test.dart`
Expected: all PASS.

- [ ] **Step 3: Prove it catches a bad file** — create a deliberately incomplete file:

```bash
cat > content/teacher/missing-values.json <<'JSON'
{
  "schemaVersion": 4,
  "lessonId": "missing-values",
  "sections": [
    {"sectionId": "missing-values.intro", "hints": [], "walkthrough": [], "mistakes": [], "questions": []}
  ],
  "quiz": [
    {"questionId": "q1", "choices": [{"choiceId": "a", "tempting": "x", "reread": "missing-values.intro"}]}
  ],
  "session": {"start": "bye", "steps": [{"id": "bye", "kind": "end", "text": "Bye."}]}
}
JSON
```

Run: `flutter test test/content/contract_test.dart`
Expected: FAIL in `each file names an existing lesson and passes checkTeacherNotes`, with a list that includes `missing-values.intro: needs 2 to 4 learner questions`, `sections: need one entry per lesson section, ...` and `session: the main path has 1 steps; it needs 8 to 16`.

- [ ] **Step 4: Remove the bad file and pass again**

Run: `rm content/teacher/missing-values.json && flutter test test/content/contract_test.dart`
Expected: all PASS.

- [ ] **Step 5: Commit**

```bash
git add test/content/contract_test.dart
git commit -m "test: contract test runs checkTeacherNotes on every teacher file"
```

---

### Task 5: The Ask-the-teacher sheet

**Files:**
- Create: `lib/ui/teacher/view_models/help_sheet_viewmodel.dart`
- Create: `lib/ui/teacher/widgets/code_lines_view.dart`
- Create: `lib/ui/teacher/widgets/help_sheet.dart`
- Create: `test/ui/teacher/demo_help.dart`
- Test: `test/ui/teacher/help_sheet_viewmodel_test.dart`, `test/ui/teacher/help_sheet_test.dart`

**Interfaces:**
- Consumes: `Section`, `CodeExample` (lesson.dart); `SectionHelp`, `Walkthrough`, `LineRange`, `codeLines` (Task 1); `AppPalette` (`codeBg`, `codeBorder`, `codeText`, `outputBg`, `text`, `accent`, `muted`); `codeFontFamily` (`lib/ui/core/themes/app_theme.dart`).
- Produces:
  - `HelpSheetViewModel({required Section section, required SectionHelp help})` with `visibleHints`, `hasMoreHints`, `showAnotherHint()`, `sourceLines`, `hasWalkthrough`, `walkthroughIndex`, `currentWalkthrough`, `canGoBack`, `canGoForward`, `nextWalkthrough()`, `previousWalkthrough()`
  - `CodeLinesView({required List<String> lines, int firstLineNumber = 1, LineRange? highlight})`, `OutputView({required String text})`
  - `Future<void> showHelpSheet(BuildContext context, {required Section section, required SectionHelp help})`
  - `AskTeacherButton({required Section section, required SectionHelp help})` — key `ask-teacher-<sectionId>`
  - Keys inside the sheet: `help-sheet` (its list), `close-help`, `hint-<index>`, `show-hint`, `walkthrough-position`, `walkthrough-back`, `walkthrough-next`.

- [ ] **Step 1: Shared demo section for the tests** — `test/ui/teacher/demo_help.dart`:

```dart
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';

/// A three-line code section, so the walkthrough has ranges to step through.
const demoSection = Section(
  id: 'demo.code',
  kind: SectionKind.code,
  title: 'Demo code',
  body: 'Read it.',
  code: CodeExample(
    language: CodeLanguage.dart,
    variant: CodeVariant.good,
    source: "void main() {\n  print('hi');\n}\n",
    expectedOutput: 'hi\n',
    explanation: 'Prints hi.',
  ),
);

const demoHelp = SectionHelp(
  sectionId: 'demo.code',
  hints: ['Nudge.', 'Closer.', 'Nearly the answer.'],
  walkthrough: [
    Walkthrough(lines: LineRange(1, 1), text: 'main starts here.'),
    Walkthrough(lines: LineRange(2, 3), text: 'print writes hi.'),
  ],
  mistakes: [
    Mistake(
      mistake: 'Forgetting the braces.',
      why: 'Without them the body is one expression.',
    ),
  ],
  questions: [
    LearnerQuestion(
      question: 'Why main?',
      answer: 'Dart starts every program at main.',
    ),
    LearnerQuestion(
      question: 'What is print?',
      answer: 'A function that writes a line of text.',
    ),
  ],
);
```

- [ ] **Step 2: Write the failing view model test** — `test/ui/teacher/help_sheet_viewmodel_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/ui/teacher/view_models/help_sheet_viewmodel.dart';

import 'demo_help.dart';

HelpSheetViewModel _viewModel() =>
    HelpSheetViewModel(section: demoSection, help: demoHelp);

void main() {
  test('shows the first hint, then one more each time', () {
    final viewModel = _viewModel();
    expect(viewModel.visibleHints, ['Nudge.']);
    expect(viewModel.hasMoreHints, isTrue);

    viewModel
      ..showAnotherHint()
      ..showAnotherHint()
      ..showAnotherHint();

    expect(viewModel.visibleHints, ['Nudge.', 'Closer.', 'Nearly the answer.']);
    expect(viewModel.hasMoreHints, isFalse);
  });

  test('a section without hints shows none', () {
    final viewModel = HelpSheetViewModel(
      section: demoSection,
      help: const SectionHelp(
        sectionId: 'demo.code',
        hints: [],
        walkthrough: [],
        mistakes: [],
        questions: [],
      ),
    );

    expect(viewModel.visibleHints, isEmpty);
    expect(viewModel.hasMoreHints, isFalse);
    expect(viewModel.hasWalkthrough, isFalse);
  });

  test('steps through the walkthrough and stops at both ends', () {
    final viewModel = _viewModel();
    expect(viewModel.sourceLines,
        ['void main() {', "  print('hi');", '}']);
    expect(viewModel.currentWalkthrough!.text, 'main starts here.');
    expect(viewModel.canGoBack, isFalse);

    viewModel
      ..nextWalkthrough()
      ..nextWalkthrough();

    expect(viewModel.walkthroughIndex, 1);
    expect(viewModel.currentWalkthrough!.lines, const LineRange(2, 3));
    expect(viewModel.canGoForward, isFalse);

    viewModel
      ..previousWalkthrough()
      ..previousWalkthrough();

    expect(viewModel.walkthroughIndex, 0);
  });

  test('a section without code has no walkthrough', () {
    final viewModel = HelpSheetViewModel(
      section: const Section(
        id: 'demo.intro',
        kind: SectionKind.text,
        title: 'Intro',
        body: 'Words.',
      ),
      help: demoHelp,
    );

    expect(viewModel.sourceLines, isEmpty);
    expect(viewModel.hasWalkthrough, isFalse);
    expect(viewModel.currentWalkthrough, isNull);
  });
}
```

- [ ] **Step 3: Run it and see it fail**

Run: `flutter test test/ui/teacher/help_sheet_viewmodel_test.dart`
Expected: FAIL — `help_sheet_viewmodel.dart` not found.

- [ ] **Step 4: Implement the view model** — `lib/ui/teacher/view_models/help_sheet_viewmodel.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../../domain/models/lesson.dart';
import '../../../domain/models/teacher_notes.dart';

/// One section's help in the Ask-the-teacher sheet: hints one at a time,
/// and the walkthrough one range of lines at a time.
class HelpSheetViewModel extends ChangeNotifier {
  HelpSheetViewModel({required this.section, required this.help})
      : _hintsShown = help.hints.isEmpty ? 0 : 1;

  final Section section;
  final SectionHelp help;

  int _hintsShown;
  int _walkthroughIndex = 0;

  /// The hints shown so far: the first one to begin with.
  List<String> get visibleHints =>
      List<String>.unmodifiable(help.hints.take(_hintsShown));

  bool get hasMoreHints => _hintsShown < help.hints.length;

  void showAnotherHint() {
    if (!hasMoreHints) return;
    _hintsShown++;
    notifyListeners();
  }

  /// The section's code, line by line; empty for sections without code.
  List<String> get sourceLines {
    final code = section.code;
    return code == null ? const [] : codeLines(code.source);
  }

  bool get hasWalkthrough =>
      help.walkthrough.isNotEmpty && sourceLines.isNotEmpty;

  int get walkthroughIndex => _walkthroughIndex;

  Walkthrough? get currentWalkthrough =>
      hasWalkthrough ? help.walkthrough[_walkthroughIndex] : null;

  bool get canGoBack => _walkthroughIndex > 0;

  bool get canGoForward => _walkthroughIndex < help.walkthrough.length - 1;

  void nextWalkthrough() {
    if (!canGoForward) return;
    _walkthroughIndex++;
    notifyListeners();
  }

  void previousWalkthrough() {
    if (!canGoBack) return;
    _walkthroughIndex--;
    notifyListeners();
  }
}
```

- [ ] **Step 5: Run it and see it pass**

Run: `flutter test test/ui/teacher/help_sheet_viewmodel_test.dart`
Expected: all PASS.

- [ ] **Step 6: Write the failing sheet test** — `test/ui/teacher/help_sheet_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/teacher/widgets/help_sheet.dart';

import '../../testing/app.dart';
import 'demo_help.dart';

Future<void> _openSheet(WidgetTester tester) async {
  // Tall enough that the whole sheet is built without scrolling.
  setScreenSize(tester, const Size(800, 1600));
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(ThemeChoice.fallback),
    home: const Scaffold(
      body: AskTeacherButton(section: demoSection, help: demoHelp),
    ),
  ));
  await tester.tap(find.byKey(const ValueKey('ask-teacher-demo.code')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the first hint, then one more per tap', (tester) async {
    await _openSheet(tester);

    expect(find.byKey(const ValueKey('help-sheet')), findsOneWidget);
    expect(find.text('Demo code'), findsOneWidget);
    expect(find.text('Nudge.'), findsOneWidget);
    expect(find.text('Closer.'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('show-hint')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('show-hint')));
    await tester.pumpAndSettle();

    expect(find.text('Nearly the answer.'), findsOneWidget);
    expect(find.byKey(const ValueKey('show-hint')), findsNothing);
  });

  testWidgets('walks through the code one range at a time', (tester) async {
    await _openSheet(tester);

    expect(find.text('main starts here.'), findsOneWidget);
    expect(find.textContaining('Step 1 of 2'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('walkthrough-next')));
    await tester.pumpAndSettle();

    expect(find.text('print writes hi.'), findsOneWidget);
    expect(find.textContaining('Step 2 of 2'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('walkthrough-next')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('mistakes and questions open to show more', (tester) async {
    await _openSheet(tester);

    expect(find.text('Common mistakes'), findsOneWidget);
    expect(find.text('Dart starts every program at main.'), findsNothing);

    await tester.tap(find.text('Why main?'));
    await tester.pumpAndSettle();

    expect(find.text('Dart starts every program at main.'), findsOneWidget);
  });

  testWidgets('the close button closes the sheet', (tester) async {
    await _openSheet(tester);

    await tester.tap(find.byKey(const ValueKey('close-help')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('help-sheet')), findsNothing);
  });
}
```

- [ ] **Step 7: Run it and see it fail**

Run: `flutter test test/ui/teacher/help_sheet_test.dart`
Expected: FAIL — `help_sheet.dart` not found.

- [ ] **Step 8: Code lines and output widgets** — `lib/ui/teacher/widgets/code_lines_view.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../domain/models/teacher_notes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/themes/app_theme.dart';

const double _blockRadius = 16;
const double _highlightAlpha = 0.22;
const double _lineNumberAlpha = 0.55;

TextStyle _monospace(Color color) => TextStyle(
      fontFamily: codeFontFamily,
      fontSize: 13,
      height: 1.55,
      color: color,
    );

/// Lines of code on the solid code background, numbered from
/// [firstLineNumber], with the lines in [highlight] tinted. Like the lesson's
/// code card, it is inert text: nothing runs it.
class CodeLinesView extends StatelessWidget {
  const CodeLinesView({
    required this.lines,
    this.firstLineNumber = 1,
    this.highlight,
    super.key,
  });

  final List<String> lines;
  final int firstLineNumber;
  final LineRange? highlight;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final width = '${firstLineNumber + lines.length - 1}'.length;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.codeBg,
        borderRadius: BorderRadius.circular(_blockRadius),
        border: Border.all(color: palette.codeBorder, width: 2),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: IntrinsicWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, line) in lines.indexed)
                _CodeLine(
                  number: '${firstLineNumber + index}'.padLeft(width),
                  text: line,
                  isHighlighted:
                      highlight?.contains(firstLineNumber + index) ?? false,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CodeLine extends StatelessWidget {
  const _CodeLine({
    required this.number,
    required this.text,
    required this.isHighlighted,
  });

  final String number;
  final String text;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      selected: isHighlighted,
      child: ColoredBox(
        color: isHighlighted
            ? palette.accent.withValues(alpha: _highlightAlpha)
            : Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text.rich(
            TextSpan(children: [
              TextSpan(
                text: '$number  ',
                style: _monospace(
                  palette.codeText.withValues(alpha: _lineNumberAlpha),
                ),
              ),
              TextSpan(text: text, style: _monospace(palette.codeText)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A program's verified output, shown the way the lesson shows it.
class OutputView extends StatelessWidget {
  const OutputView({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.outputBg,
        borderRadius: BorderRadius.circular(_blockRadius - 2),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Text(text, style: _monospace(palette.text)),
      ),
    );
  }
}
```

- [ ] **Step 9: The sheet and its button** — `lib/ui/teacher/widgets/help_sheet.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../domain/models/lesson.dart';
import '../../../domain/models/teacher_notes.dart';
import '../../core/themes/app_palette.dart';
import '../view_models/help_sheet_viewmodel.dart';
import 'code_lines_view.dart';

const double _sheetHeightFactor = 0.85;

/// Opens the Ask-the-teacher sheet for [section]. Closing it leaves the
/// screen underneath exactly where it was.
Future<void> showHelpSheet(
  BuildContext context, {
  required Section section,
  required SectionHelp help,
}) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: _sheetHeightFactor,
        child: HelpSheet(section: section, help: help),
      ),
    );

/// "Ask the teacher" under a section that has teacher notes.
class AskTeacherButton extends StatelessWidget {
  const AskTeacherButton({
    required this.section,
    required this.help,
    super.key,
  });

  final Section section;
  final SectionHelp help;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          key: ValueKey('ask-teacher-${section.id}'),
          onPressed: () => showHelpSheet(context, section: section, help: help),
          icon: const Icon(Icons.forum_outlined),
          label: const Text('Ask the teacher'),
        ),
      );
}

/// Hints, a walkthrough, common mistakes and learner questions for one
/// section. Owns its view model for as long as the sheet is open.
class HelpSheet extends StatefulWidget {
  const HelpSheet({required this.section, required this.help, super.key});

  final Section section;
  final SectionHelp help;

  @override
  State<HelpSheet> createState() => _HelpSheetState();
}

class _HelpSheetState extends State<HelpSheet> {
  late final HelpSheetViewModel _viewModel =
      HelpSheetViewModel(section: widget.section, help: widget.help);

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final help = _viewModel.help;
          return ListView(
            key: const ValueKey('help-sheet'),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              _SheetHeader(sectionTitle: _viewModel.section.title),
              if (help.hints.isNotEmpty) _HintsPart(viewModel: _viewModel),
              if (_viewModel.hasWalkthrough)
                _WalkthroughPart(viewModel: _viewModel),
              if (help.mistakes.isNotEmpty)
                _ExpandableList(
                  title: 'Common mistakes',
                  entries: [
                    for (final mistake in help.mistakes)
                      (mistake.mistake, mistake.why),
                  ],
                ),
              if (help.questions.isNotEmpty)
                _ExpandableList(
                  title: 'Questions learners ask',
                  entries: [
                    for (final question in help.questions)
                      (question.question, question.answer),
                  ],
                ),
            ],
          );
        },
      );
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.sectionTitle});

  final String sectionTitle;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Ask the teacher',
                  style: textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                sectionTitle,
                style: textTheme.bodyMedium?.copyWith(color: palette.muted),
              ),
            ],
          ),
        ),
        IconButton(
          key: const ValueKey('close-help'),
          tooltip: 'Close',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _PartTitle extends StatelessWidget {
  const _PartTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      );
}

class _HintsPart extends StatelessWidget {
  const _HintsPart({required this.viewModel});

  final HelpSheetViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textStyle =
        Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _PartTitle('Hints'),
        for (final (index, hint) in viewModel.visibleHints.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline, size: 20, color: palette.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(hint, key: ValueKey('hint-$index'), style: textStyle),
                ),
              ],
            ),
          ),
        if (viewModel.hasMoreHints)
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              key: const ValueKey('show-hint'),
              onPressed: viewModel.showAnotherHint,
              child: const Text('Show another hint'),
            ),
          ),
      ],
    );
  }
}

class _WalkthroughPart extends StatelessWidget {
  const _WalkthroughPart({required this.viewModel});

  final HelpSheetViewModel viewModel;

  String _linesLabel(LineRange lines) => lines.start == lines.end
      ? 'line ${lines.start}'
      : 'lines ${lines.start} to ${lines.end}';

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final step = viewModel.currentWalkthrough!;
    final total = viewModel.help.walkthrough.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _PartTitle('Walk me through it'),
        CodeLinesView(lines: viewModel.sourceLines, highlight: step.lines),
        const SizedBox(height: 10),
        Text(
          'Step ${viewModel.walkthroughIndex + 1} of $total, '
          '${_linesLabel(step.lines)}',
          key: const ValueKey('walkthrough-position'),
          style: textTheme.labelMedium?.copyWith(color: palette.muted),
        ),
        const SizedBox(height: 4),
        Text(step.text, style: textTheme.bodyMedium?.copyWith(height: 1.5)),
        const SizedBox(height: 8),
        Row(
          children: [
            OutlinedButton(
              key: const ValueKey('walkthrough-back'),
              onPressed:
                  viewModel.canGoBack ? viewModel.previousWalkthrough : null,
              child: const Text('Back'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              key: const ValueKey('walkthrough-next'),
              onPressed:
                  viewModel.canGoForward ? viewModel.nextWalkthrough : null,
              child: const Text('Next'),
            ),
          ],
        ),
      ],
    );
  }
}

/// A titled list of rows that open to show more, e.g. question and answer.
class _ExpandableList extends StatelessWidget {
  const _ExpandableList({required this.title, required this.entries});

  final String title;
  final List<(String, String)> entries;

  @override
  Widget build(BuildContext context) {
    final bodyStyle =
        Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PartTitle(title),
        for (final (heading, body) in entries)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            collapsedShape: const Border(),
            expandedAlignment: Alignment.centerLeft,
            childrenPadding: const EdgeInsets.only(bottom: 12),
            title: Text(heading),
            children: [Text(body, style: bodyStyle)],
          ),
      ],
    );
  }
}
```

- [ ] **Step 10: Run the tests and see them pass**

Run: `flutter test test/ui/teacher`
Expected: all PASS.

- [ ] **Step 11: Analyze**

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 12: Commit**

```bash
git add lib/ui/teacher test/ui/teacher
git commit -m "feat: Ask-the-teacher sheet with hints, walkthrough, mistakes and questions"
```

---
### Task 6: Ask the teacher on lesson sections

**Files:**
- Modify: `lib/ui/lesson/view_models/lesson_viewmodel.dart`
- Modify: `lib/ui/lesson/widgets/lesson_screen.dart`
- Modify: `lib/routing/router.dart:173-179`
- Test: `test/ui/lesson/lesson_viewmodel_test.dart`, `test/ui/lesson/lesson_screen_test.dart`, `test/ui/app_flow_test.dart:54`

**Interfaces:**
- Consumes: `TeacherRepository`, `TeacherNotesNotFound`, `FakeTeacherRepository` (Task 3); `TeacherNotes.helpFor` (Task 1); `AskTeacherButton` (Task 5).
- Produces:
  - `LessonViewModel({..., required TeacherRepository teacherRepository, ...})`
  - `SectionHelp? LessonViewModel.helpFor(String sectionId)` — null when the lesson has no (readable) notes.
  - Every section with help (focused, trailing and folded other-language ones) shows `AskTeacherButton` (key `ask-teacher-<sectionId>`).

- [ ] **Step 1: Pass a teacher repository in the existing view model tests** — in `test/ui/lesson/lesson_viewmodel_test.dart`:

Give `_loaded` a teacher parameter and pass it on:

```dart
Future<LessonViewModel> _loaded(
  FakeProgressRepository progress, {
  FakeSessionRepository? session,
  FakeTeacherRepository? teacher,
  CodeLanguage? focus = CodeLanguage.dart,
}) async {
  final viewModel = LessonViewModel(
    lessonId: 'sample',
    lessonRepository: FakeLessonRepository(),
    progressRepository: progress,
    sessionRepository: session ?? FakeSessionRepository(),
    teacherRepository: teacher ?? FakeTeacherRepository(),
    focus: focus,
    clock: () => _now,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}
```

In the test `load reports an error for an unknown lesson`, add `teacherRepository: FakeTeacherRepository(),` after `sessionRepository: FakeSessionRepository(),`.

- [ ] **Step 2: Write the failing view model tests** — append inside `main()` in `test/ui/lesson/lesson_viewmodel_test.dart`:

```dart
  test('offers the teacher help for each section', () async {
    final viewModel = await _loaded(FakeProgressRepository());

    expect(viewModel.helpFor('sample.code')!.hints.first,
        'Look at what print is given.');
    expect(viewModel.helpFor('sample.python'), isNotNull);
  });

  test('still loads, without help, when the lesson has no teacher notes',
      () async {
    final viewModel = await _loaded(
      FakeProgressRepository(),
      teacher: FakeTeacherRepository(notes: const {}),
    );

    expect(viewModel.load.completed, isTrue);
    expect(viewModel.helpFor('sample.code'), isNull);
  });
```

- [ ] **Step 3: Write the failing screen tests** — in `test/ui/lesson/lesson_screen_test.dart`:

Add the import `import 'package:reading_good_code/domain/models/teacher_notes.dart';` and, after `_tallLesson`:

```dart
SectionHelp _textHelp(String sectionId, String label) => SectionHelp(
      sectionId: sectionId,
      hints: const [],
      walkthrough: const [],
      mistakes: const [],
      questions: [
        LearnerQuestion(
          question: 'What is section $label about?',
          answer: 'Filler text.',
        ),
        LearnerQuestion(
          question: 'Why is section $label so long?',
          answer: 'So the lesson scrolls.',
        ),
      ],
    );

final _tallNotes = TeacherNotes(
  lessonId: 'tall',
  sections: [
    _textHelp('tall.s1', 'one'),
    _textHelp('tall.s2', 'two'),
    _textHelp('tall.s3', 'three'),
    _textHelp('tall.s4', 'four'),
  ],
  quiz: const [],
  session: const TutorSession(
    start: 'end',
    steps: [EndStep(id: 'end', text: 'Done.')],
  ),
);
```

Replace `_viewModel` with:

```dart
LessonViewModel _viewModel(
  FakeSessionRepository session, {
  FakeTeacherRepository? teacher,
}) =>
    LessonViewModel(
      lessonId: 'tall',
      lessonRepository: FakeLessonRepository(lesson: _tallLesson),
      progressRepository: FakeProgressRepository(),
      sessionRepository: session,
      teacherRepository: teacher ?? FakeTeacherRepository(),
    );
```

and append inside `main()`:

```dart
  testWidgets(
      'Ask the teacher opens help for that section, and closing it keeps '
      'the scroll position', (tester) async {
    final viewModel = _viewModel(
      FakeSessionRepository(),
      teacher: FakeTeacherRepository(notes: {'tall': _tallNotes}),
    );
    await _pump(tester, viewModel);
    final lessonList = find.byType(Scrollable).first;
    final button = find.byKey(const ValueKey('ask-teacher-tall.s3'));
    await tester.scrollUntilVisible(button, 200, scrollable: lessonList);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    final position = tester.state<ScrollableState>(lessonList).position;
    final offset = position.pixels;

    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('help-sheet')), findsOneWidget);
    expect(find.text('What is section three about?'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('close-help')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('help-sheet')), findsNothing);
    expect(position.pixels, offset);
  });

  testWidgets('a lesson without teacher notes has no Ask the teacher button',
      (tester) async {
    await _pump(tester, _viewModel(FakeSessionRepository()));

    expect(find.byKey(const ValueKey('ask-teacher-tall.s1')), findsNothing);
    expect(find.text('Ask the teacher'), findsNothing);
  });
```

- [ ] **Step 4: Run them and see them fail**

Run: `flutter test test/ui/lesson`
Expected: FAIL — compile errors: `LessonViewModel` has no `teacherRepository` parameter and no `helpFor`.

- [ ] **Step 5: Load the notes in the lesson view model** — in `lib/ui/lesson/view_models/lesson_viewmodel.dart`:

Add the imports (sorted with the others):

```dart
import '../../../data/repositories/teacher/teacher_repository.dart';
import '../../../domain/models/teacher_notes.dart';
```

Constructor: add `required TeacherRepository teacherRepository,` after `required SessionRepository sessionRepository,`, and `_teacherRepository = teacherRepository,` after `_sessionRepository = sessionRepository,` in the initializer list. Add the field `final TeacherRepository _teacherRepository;` after `final SessionRepository _sessionRepository;`.

After `Progress get progress => _progress;` add:

```dart

  TeacherNotes? _notes;

  /// The teacher's help for [sectionId]; null when the lesson has no
  /// teacher notes yet, which hides its "Ask the teacher" buttons.
  SectionHelp? helpFor(String sectionId) => _notes?.helpFor(sectionId);
```

Replace `_load` with:

```dart
  Future<Result<void>> _load() async {
    final lessonResult = await _lessonRepository.getLesson(lessonId);
    if (lessonResult case Error(:final error)) return Result.error(error);
    final progressResult = await _progressRepository.getProgress(lessonId);
    if (progressResult case Error(:final error)) return Result.error(error);
    // No teacher notes (or unreadable ones) only hides the teacher.
    final notesResult = await _teacherRepository.getNotes(lessonId);

    _lesson = (lessonResult as Ok<Lesson>).value;
    _progress = (progressResult as Ok<Progress>).value;
    _notes = switch (notesResult) {
      Ok(:final value) => value,
      Error() => null,
    };
    notifyListeners();
    return const Result.ok(null);
  }
```

- [ ] **Step 6: Show the button under each section** — in `lib/ui/lesson/widgets/lesson_screen.dart`:

Add the import `import '../../teacher/widgets/help_sheet.dart';` after the `settings_button.dart` import.

In `_SectionPanel.build`, replace the `child: GlassPanel(child: SectionView(...))` with:

```dart
      child: GlassPanel(
        child: _sectionWithHelp(section, viewModel),
      ),
```

In `_OtherLanguages.build`, the `Padding` around each folded section: replace its `child: SectionView(...)` (the three lines `child: SectionView(`, `section: section,`, `code: _codeCard(section, viewModel),` and the closing `),`) with:

```dart
                  child: _sectionWithHelp(section, viewModel),
```

Add above `_codeCard` at the end of the file:

```dart
/// A section, then "Ask the teacher" when the lesson has help for it.
Widget _sectionWithHelp(Section section, LessonViewModel viewModel) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionView(section: section, code: _codeCard(section, viewModel)),
        if (viewModel.helpFor(section.id) case final help?)
          AskTeacherButton(section: section, help: help),
      ],
    );
```

- [ ] **Step 7a: Keep the first-slice flow test tapping what it can see** — the sample lesson now has an "Ask the teacher" button under each section (the default `FakeTeacherRepository` has notes for it), which pushes the reveal button under the tab bar. In `test/ui/app_flow_test.dart`, test `a learner can finish the lesson and pass the quiz`, replace

```dart
    await tester.tap(find.byKey(const ValueKey('reveal-sample.code')));
    await tester.pumpAndSettle();
    expect(find.text('Actual output'), findsOneWidget);
```

with

```dart
    // "Ask the teacher" under each section pushes the button down the page.
    final reveal = find.byKey(const ValueKey('reveal-sample.code'));
    await tester.ensureVisible(reveal);
    await tester.pumpAndSettle();
    await tester.tap(reveal);
    await tester.pumpAndSettle();
    expect(find.text('Actual output'), findsOneWidget);
```

- [ ] **Step 7: Wire the repository in the router** — in `lib/routing/router.dart`, in the `LessonViewModel(...)` call add `teacherRepository: context.read(),` after `sessionRepository: context.read(),`.

- [ ] **Step 8: Run the tests and see them pass**

Run: `flutter test test/ui/lesson && flutter test`
Expected: all PASS.

- [ ] **Step 9: Analyze**

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 10: Commit**

```bash
git add lib/ui/lesson lib/routing/router.dart test/ui/lesson test/ui/app_flow_test.dart
git commit -m "feat: Ask the teacher on lesson sections that have notes"
```

---

### Task 7: Quiz coaching

**Files:**
- Modify: `lib/ui/quiz/view_models/quiz_viewmodel.dart`
- Create: `lib/ui/quiz/widgets/quiz_coaching_sheet.dart`
- Modify: `lib/ui/quiz/widgets/quiz_screen.dart`
- Modify: `lib/routing/router.dart:191-196`
- Test: `test/ui/quiz/quiz_viewmodel_test.dart`, `test/ui/quiz/quiz_coaching_flow_test.dart` (new)

**Interfaces:**
- Consumes: `TeacherRepository`, `FakeTeacherRepository` (Task 3); `TeacherNotes.coachingFor`, `QuestionCoaching.forChoice`, `ChoiceCoaching` (Task 1); `Routes.lesson(lessonId, sectionId:)`.
- Produces:
  - `QuizViewModel({..., required TeacherRepository teacherRepository, ...})`
  - `typedef CoachedChoice = ({Choice choice, ChoiceCoaching coaching});`
  - `bool QuizViewModel.hasTeacherNotes`, `ChoiceCoaching? QuizViewModel.selectedCoaching`, `List<CoachedChoice> QuizViewModel.currentCoaching`, `String? QuizViewModel.sectionTitle(String sectionId)`
  - `void rereadSection(BuildContext context, String lessonId, String sectionId)` — pushes the lesson over the quiz (Back returns with answers kept).
  - `TemptingNote({required ChoiceCoaching coaching, required String? sectionTitle, required VoidCallback onReread})` — reread button key `reread-<choiceId>`.
  - `Future<void> showQuizCoaching(BuildContext context, QuizViewModel viewModel)` — sheet list key `quiz-coaching-sheet`.
  - App bar button key `ask-teacher-quiz`: shown when the lesson has notes, enabled once the current question is answered.

- [ ] **Step 1: Pass a teacher repository in the existing view model tests** — in `test/ui/quiz/quiz_viewmodel_test.dart`, replace `_loadedViewModel` with:

```dart
Future<QuizViewModel> _loadedViewModel(
  FakeProgressRepository progress, {
  FakeTeacherRepository? teacher,
}) async {
  final viewModel = QuizViewModel(
    lessonId: 'sample',
    lessonRepository: FakeLessonRepository(),
    progressRepository: progress,
    teacherRepository: teacher ?? FakeTeacherRepository(),
    focus: CodeLanguage.dart,
    clock: () => _now,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}
```

and in the two other `QuizViewModel(` calls (tests `without a focus, completion needs every section` and `load reports an error when content is missing`) add `teacherRepository: FakeTeacherRepository(),` after the `progressRepository:` line.

- [ ] **Step 2: Write the failing view model tests** — append inside `main()`:

```dart
  test('coaches a wrong answer and names the section to reread', () async {
    final viewModel = await _loadedViewModel(FakeProgressRepository());
    expect(viewModel.hasTeacherNotes, isTrue);
    expect(viewModel.selectedCoaching, isNull);

    viewModel.selectChoice('b');

    final coaching = viewModel.selectedCoaching!;
    expect(coaching.tempting, 'Wrong sounds like it could be a trick.');
    expect(viewModel.sectionTitle(coaching.reread), 'Some code');
  });

  test('a right answer gets no tempting note, but the teacher can still '
      'explain the wrong choices', () async {
    final viewModel = await _loadedViewModel(FakeProgressRepository());

    viewModel.selectChoice('a');

    expect(viewModel.selectedCoaching, isNull);
    expect(viewModel.currentCoaching.map((c) => c.choice.id), ['b']);
    expect(viewModel.currentCoaching.single.coaching.reread, 'sample.code');
  });

  test('without teacher notes the quiz has no teacher', () async {
    final viewModel = await _loadedViewModel(
      FakeProgressRepository(),
      teacher: FakeTeacherRepository(notes: const {}),
    );

    viewModel.selectChoice('b');

    expect(viewModel.load.completed, isTrue);
    expect(viewModel.hasTeacherNotes, isFalse);
    expect(viewModel.selectedCoaching, isNull);
    expect(viewModel.currentCoaching, isEmpty);
  });
```

- [ ] **Step 3: Write the failing flow test** — `test/ui/quiz/quiz_coaching_flow_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

import '../../testing/app.dart';

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openQuiz(WidgetTester tester) async {
  await tester.pumpWidget(testApp());
  await tester.pumpAndSettle();
  await startLearning(tester, CodeLanguage.dart);
  await tester.tap(find.byKey(const ValueKey('lesson-card-sample')));
  await tester.pumpAndSettle();
  final start = find.byKey(const ValueKey('start-quiz'));
  await tester.scrollUntilVisible(start, 100,
      scrollable: find.byType(Scrollable).first);
  await _tapVisible(tester, start);
}

void main() {
  testWidgets(
      'a wrong answer says why it was tempting, and Reread opens that part '
      'of the lesson over the quiz', (tester) async {
    await _openQuiz(tester);

    await tester.tap(find.byKey(const ValueKey('choice-b')));
    await tester.pumpAndSettle();

    expect(find.text('Why that was tempting'), findsOneWidget);
    expect(find.text('Wrong sounds like it could be a trick.'), findsOneWidget);

    await _tapVisible(tester, find.byKey(const ValueKey('reread-b')));

    expect(find.text('Some code'), findsOneWidget);
    expect(find.byKey(const ValueKey('reveal-sample.code')), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    // Back on the quiz, with the answer kept.
    expect(find.text('Not quite'), findsOneWidget);
  });

  testWidgets(
      'Ask the teacher in the quiz waits for an answer, then coaches the '
      'wrong choices', (tester) async {
    await _openQuiz(tester);
    final ask = find.byKey(const ValueKey('ask-teacher-quiz'));
    expect(tester.widget<IconButton>(ask).onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('choice-a')));
    await tester.pumpAndSettle();
    expect(find.text('Why that was tempting'), findsNothing);

    await tester.tap(ask);
    await tester.pumpAndSettle();

    final sheet = find.byKey(const ValueKey('quiz-coaching-sheet'));
    expect(find.descendant(of: sheet, matching: find.text('Wrong')),
        findsOneWidget);
    expect(
      find.descendant(
        of: sheet,
        matching: find.text('Wrong sounds like it could be a trick.'),
      ),
      findsOneWidget,
    );
  });
}
```

- [ ] **Step 4: Run them and see them fail**

Run: `flutter test test/ui/quiz`
Expected: FAIL — compile errors: `QuizViewModel` has no `teacherRepository` parameter and no coaching getters.

- [ ] **Step 5: Coaching in the quiz view model** — in `lib/ui/quiz/view_models/quiz_viewmodel.dart`:

Add the imports (sorted with the others):

```dart
import '../../../data/repositories/teacher/teacher_repository.dart';
import '../../../domain/models/teacher_notes.dart';
```

Above the class:

```dart
/// A wrong choice of the current question, with the teacher's note on it.
typedef CoachedChoice = ({Choice choice, ChoiceCoaching coaching});
```

Constructor: add `required TeacherRepository teacherRepository,` after `required ProgressRepository progressRepository,`, and `_teacherRepository = teacherRepository,` after `_progressRepository = progressRepository,`. Add the field `final TeacherRepository _teacherRepository;` after `final ProgressRepository _progressRepository;`.

After `Quiz? get quiz => _quiz;` add:

```dart

  TeacherNotes? _notes;

  /// Whether the lesson has teacher notes; without them the quiz shows no
  /// teacher at all.
  bool get hasTeacherNotes => _notes != null;

  /// Why the picked choice was tempting, when it was wrong and the lesson
  /// has notes.
  ChoiceCoaching? get selectedCoaching {
    final question = currentQuestion;
    final selected = selectedChoiceId;
    if (question == null || selected == null || question.isCorrect(selected)) {
      return null;
    }
    return _notes?.coachingFor(question.id)?.forChoice(selected);
  }

  /// Every wrong choice of the current question that has coaching, in
  /// choice order.
  List<CoachedChoice> get currentCoaching {
    final question = currentQuestion;
    final coaching =
        question == null ? null : _notes?.coachingFor(question.id);
    if (question == null || coaching == null) return const [];
    return List<CoachedChoice>.unmodifiable([
      for (final choice in question.choices)
        if (coaching.forChoice(choice.id) case final note?
            when !question.isCorrect(choice.id))
          (choice: choice, coaching: note),
    ]);
  }

  /// The title of [sectionId] in this lesson, for "Reread this part".
  String? sectionTitle(String sectionId) {
    for (final section in _lesson?.sections ?? const <Section>[]) {
      if (section.id == sectionId) return section.title;
    }
    return null;
  }
```

Replace `_load` with:

```dart
  Future<Result<void>> _load() async {
    final lessonResult = await _lessonRepository.getLesson(lessonId);
    if (lessonResult case Error(:final error)) return Result.error(error);
    final lesson = (lessonResult as Ok<Lesson>).value;

    final quizResult = await _lessonRepository.getQuiz(lesson.quizId);
    if (quizResult case Error(:final error)) return Result.error(error);
    // No teacher notes (or unreadable ones) only hides the teacher.
    final notesResult = await _teacherRepository.getNotes(lessonId);

    _lesson = lesson;
    _quiz = (quizResult as Ok<Quiz>).value;
    _notes = switch (notesResult) {
      Ok(:final value) => value,
      Error() => null,
    };
    notifyListeners();
    return const Result.ok(null);
  }
```

- [ ] **Step 6: The tempting note and the coaching sheet** — `lib/ui/quiz/widgets/quiz_coaching_sheet.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/teacher_notes.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../view_models/quiz_viewmodel.dart';

/// Opens the lesson at [sectionId] on top of the quiz, so Back returns to
/// the quiz with its answers kept.
void rereadSection(BuildContext context, String lessonId, String sectionId) {
  context.push(Routes.lesson(lessonId, sectionId: sectionId));
}

/// Why a wrong choice was tempting, and a way back to the part of the
/// lesson that explains it.
class TemptingNote extends StatelessWidget {
  const TemptingNote({
    required this.coaching,
    required this.sectionTitle,
    required this.onReread,
    super.key,
  });

  final ChoiceCoaching coaching;

  /// The reread section's title, when the lesson has it.
  final String? sectionTitle;
  final VoidCallback onReread;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final title = sectionTitle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Why that was tempting',
          style: textTheme.labelMedium?.copyWith(
            color: palette.muted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          coaching.tempting,
          style: textTheme.bodyMedium?.copyWith(height: 1.5),
        ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: ValueKey('reread-${coaching.choiceId}'),
            onPressed: onReread,
            icon: const Icon(Icons.menu_book_outlined),
            label: Text(
              title == null ? 'Reread this part' : 'Reread this part: $title',
            ),
          ),
        ),
      ],
    );
  }
}

/// Opens the teacher's coaching for every wrong choice of the current
/// question.
Future<void> showQuizCoaching(BuildContext context, QuizViewModel viewModel) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => _CoachingSheet(
        viewModel: viewModel,
        onReread: (sectionId) {
          Navigator.of(sheetContext).pop();
          rereadSection(context, viewModel.lessonId, sectionId);
        },
      ),
    );

class _CoachingSheet extends StatelessWidget {
  const _CoachingSheet({required this.viewModel, required this.onReread});

  final QuizViewModel viewModel;
  final ValueChanged<String> onReread;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      key: const ValueKey('quiz-coaching-sheet'),
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Semantics(
          header: true,
          child: Text(
            'Ask the teacher',
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Why each wrong answer can look right',
          style: textTheme.bodyMedium?.copyWith(color: palette.muted),
        ),
        for (final entry in viewModel.currentCoaching)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  entry.choice.text,
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                TemptingNote(
                  coaching: entry.coaching,
                  sectionTitle: viewModel.sectionTitle(entry.coaching.reread),
                  onReread: () => onReread(entry.coaching.reread),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
```

- [ ] **Step 7: Show the coaching in the quiz screen** — in `lib/ui/quiz/widgets/quiz_screen.dart`:

Add the import `import 'quiz_coaching_sheet.dart';` after the `quiz_viewmodel.dart` import.

Replace the app bar's `actions: const [SettingsButton()],` with:

```dart
          actions: [
            _AskTeacherAction(viewModel: viewModel),
            const SettingsButton(),
          ],
```

In `_QuestionView.build`, after the `if (question.realWorld case final example?) ...[ ... ],` block (still inside `if (selected != null) ...[`), add:

```dart
                if (viewModel.selectedCoaching case final coaching?) ...[
                  const SizedBox(height: 12),
                  TemptingNote(
                    coaching: coaching,
                    sectionTitle: viewModel.sectionTitle(coaching.reread),
                    onReread: () => rereadSection(
                        context, viewModel.lessonId, coaching.reread),
                  ),
                ],
```

Add after the `QuizScreen` class:

```dart
/// The quiz's "Ask the teacher". It only coaches a question once it has
/// been answered, so it never gives the answer away.
class _AskTeacherAction extends StatelessWidget {
  const _AskTeacherAction({required this.viewModel});

  final QuizViewModel viewModel;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          if (!viewModel.hasTeacherNotes || viewModel.isFinished) {
            return const SizedBox.shrink();
          }
          final canAsk =
              viewModel.isAnswered && viewModel.currentCoaching.isNotEmpty;
          return IconButton(
            key: const ValueKey('ask-teacher-quiz'),
            tooltip: canAsk
                ? 'Ask the teacher'
                : 'Answer first, then ask the teacher',
            icon: const Icon(Icons.forum_outlined),
            onPressed:
                canAsk ? () => showQuizCoaching(context, viewModel) : null,
          );
        },
      );
}
```

- [ ] **Step 8: Wire the repository in the router** — in `lib/routing/router.dart`, in the `QuizViewModel(...)` call add `teacherRepository: context.read(),` after `progressRepository: context.read(),`.

- [ ] **Step 9: Run the tests and see them pass**

Run: `flutter test test/ui/quiz && flutter test`
Expected: all PASS.

- [ ] **Step 10: Analyze**

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 11: Commit**

```bash
git add lib/ui/quiz lib/routing/router.dart test/ui/quiz
git commit -m "feat: quiz coaching: why a wrong answer was tempting and what to reread"
```

---
### Task 8: Tutor session view model

**Files:**
- Create: `lib/ui/teacher/view_models/tutor_session_viewmodel.dart`
- Test: `test/ui/teacher/tutor_session_viewmodel_test.dart`

**Interfaces:**
- Consumes: `LessonRepository.getLesson`; `TeacherRepository.getNotes` (Task 3); `TutorSession.stepById`, `SayStep`, `AskStep`, `EndStep`, `TutorChoice`, `codeLines` (Task 1); `Command0`, `Result`.
- Produces:
  - `sealed class TranscriptEntry`; `TeacherLine(TutorStep step)`, `LearnerLine(String text)`, `ReactionLine(String text, {required bool wasCorrect})`
  - `typedef CodeExcerpt = ({List<String> lines, int firstLine});`
  - `TutorSessionViewModel({required String lessonId, required LessonRepository lessonRepository, required TeacherRepository teacherRepository, CodeLanguage? focus})`
  - members: `lessonId`, `focus`, `load` (`Command0<void>`; errors when the lesson has no notes), `lesson`, `currentStep`, `transcript` (unmodifiable), `continueOn()`, `choose(TutorChoice)`, `startOver()`, `CodeExcerpt? codeFor(SayStep)`, `String? outputFor(SayStep)`, `Section? focusedGoodSection`, `bool offersFocusedGood`

- [ ] **Step 1: Write the failing test** — `test/ui/teacher/tutor_session_viewmodel_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/ui/teacher/view_models/tutor_session_viewmodel.dart';

import '../../testing/fakes.dart';

Future<TutorSessionViewModel> _loaded({
  CodeLanguage? focus = CodeLanguage.dart,
  FakeTeacherRepository? teacher,
}) async {
  final viewModel = TutorSessionViewModel(
    lessonId: 'sample',
    lessonRepository: FakeLessonRepository(),
    teacherRepository: teacher ?? FakeTeacherRepository(),
    focus: focus,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

TutorChoice _choice(TutorSessionViewModel viewModel, String text) =>
    (viewModel.currentStep! as AskStep)
        .choices
        .firstWhere((c) => c.text == text);

List<String> _teacherSteps(TutorSessionViewModel viewModel) => [
      for (final entry in viewModel.transcript)
        if (entry is TeacherLine) entry.step.id,
    ];

/// Answers every question correctly until the end step.
void _walkMainPath(TutorSessionViewModel viewModel) {
  while (viewModel.currentStep is! EndStep) {
    switch (viewModel.currentStep!) {
      case SayStep():
        viewModel.continueOn();
      case AskStep(:final correctChoice):
        viewModel.choose(correctChoice);
      case EndStep():
        return;
    }
  }
}

SayStep _say(String id) =>
    sampleTeacherNotes.session.stepById(id)! as SayStep;

void main() {
  test('opens on the first step alone', () async {
    final viewModel = await _loaded();

    expect(viewModel.load.completed, isTrue);
    expect(viewModel.lesson!.id, 'sample');
    expect(_teacherSteps(viewModel), ['hello']);
    expect(viewModel.transcript, hasLength(1));
  });

  test('Continue moves a say step on to the next step', () async {
    final viewModel = await _loaded();

    viewModel.continueOn();

    expect(_teacherSteps(viewModel), ['hello', 'look-code']);
    expect(viewModel.currentStep!.id, 'look-code');
  });

  test(
      'a wrong answer shows the answer and the reaction, takes the remedial '
      'branch, then rejoins the main path', () async {
    final viewModel = await _loaded();
    viewModel
      ..continueOn()
      ..continueOn();

    viewModel.choose(_choice(viewModel, 'It prints main'));

    final [..., learner, reaction, remedial] = viewModel.transcript;
    expect((learner as LearnerLine).text, 'It prints main');
    expect((reaction as ReactionLine).wasCorrect, isFalse);
    expect(reaction.text, 'Not quite: main is the name of the function.');
    expect((remedial as TeacherLine).step.id, 'predict-help');

    viewModel.continueOn();

    expect(viewModel.currentStep!.id, 'output');
  });

  test('Continue does nothing on a question, nor a choice on a say step',
      () async {
    final viewModel = await _loaded();
    final wrongStepChoice =
        (sampleTeacherNotes.session.stepById('predict')! as AskStep)
            .choices
            .first;

    viewModel.choose(wrongStepChoice);
    expect(viewModel.currentStep!.id, 'hello');

    viewModel
      ..continueOn()
      ..continueOn()
      ..continueOn();
    expect(viewModel.currentStep!.id, 'predict');
  });

  test('the end offers the good version in the learner language', () async {
    final viewModel = await _loaded();

    _walkMainPath(viewModel);

    expect(viewModel.currentStep!.id, 'done');
    expect(viewModel.offersFocusedGood, isTrue);
    expect(viewModel.focusedGoodSection!.id, 'sample.code');
  });

  test('no language offer when the lesson has no good version in it',
      () async {
    final viewModel = await _loaded(focus: CodeLanguage.rust);

    _walkMainPath(viewModel);

    expect(viewModel.focusedGoodSection, isNull);
    expect(viewModel.offersFocusedGood, isFalse);
  });

  test('shows the lines a step points at, and a section\'s verified output',
      () async {
    final viewModel = await _loaded();

    final excerpt = viewModel.codeFor(_say('look-code'))!;
    expect(excerpt.lines, ["void main() => print('hi');"]);
    expect(excerpt.firstLine, 1);
    expect(viewModel.codeFor(_say('python'))!.lines, ["print('hi')"]);
    expect(viewModel.codeFor(_say('hello')), isNull);
    expect(viewModel.outputFor(_say('output')), 'hi');
    expect(viewModel.outputFor(_say('hello')), isNull);
  });

  test('start over goes back to the first step', () async {
    final viewModel = await _loaded();
    _walkMainPath(viewModel);

    viewModel.startOver();

    expect(_teacherSteps(viewModel), ['hello']);
    expect(viewModel.currentStep!.id, 'hello');
  });

  test('fails to load when the lesson has no teacher notes', () async {
    final viewModel =
        await _loaded(teacher: FakeTeacherRepository(notes: const {}));

    expect(viewModel.load.error, isTrue);
    expect(viewModel.transcript, isEmpty);
  });
}
```

- [ ] **Step 2: Run it and see it fail**

Run: `flutter test test/ui/teacher/tutor_session_viewmodel_test.dart`
Expected: FAIL — `tutor_session_viewmodel.dart` not found.

- [ ] **Step 3: Implement** — `lib/ui/teacher/view_models/tutor_session_viewmodel.dart`:

```dart
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/teacher/teacher_repository.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/teacher_notes.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// One line of the conversation so far.
sealed class TranscriptEntry {
  const TranscriptEntry();
}

/// A step the teacher has said or asked.
final class TeacherLine extends TranscriptEntry {
  const TeacherLine(this.step);

  final TutorStep step;
}

/// The choice the learner picked, in its own words.
final class LearnerLine extends TranscriptEntry {
  const LearnerLine(this.text);

  final String text;
}

/// What the teacher says back to that choice.
final class ReactionLine extends TranscriptEntry {
  const ReactionLine(this.text, {required this.wasCorrect});

  final String text;
  final bool wasCorrect;
}

/// Some lines of a section's code, numbered from `firstLine`.
typedef CodeExcerpt = ({List<String> lines, int firstLine});

/// Runs one tutor session: the teacher's steps one at a time, the learner's
/// answers and the branches they lead to. Nothing is saved; leaving the
/// screen discards the session.
class TutorSessionViewModel extends ChangeNotifier {
  TutorSessionViewModel({
    required this.lessonId,
    required LessonRepository lessonRepository,
    required TeacherRepository teacherRepository,
    this.focus,
  })  : _lessonRepository = lessonRepository,
        _teacherRepository = teacherRepository {
    load = Command0(_load)..execute();
  }

  final String lessonId;

  /// The chosen language, for "See it in `<language>`" at the end.
  final CodeLanguage? focus;

  final LessonRepository _lessonRepository;
  final TeacherRepository _teacherRepository;

  late final Command0<void> load;

  Lesson? _lesson;
  Lesson? get lesson => _lesson;

  TutorSession? _session;

  TutorStep? _current;

  /// The step waiting on the learner: Continue, a choice, or the end.
  TutorStep? get currentStep => _current;

  List<TranscriptEntry> _transcript = const [];
  List<TranscriptEntry> get transcript => _transcript;

  /// Moves a say step on to its next step.
  void continueOn() {
    final step = _current;
    if (step is SayStep) _advance(step.next, const []);
  }

  /// Answers the current ask step with [choice]: the choice and the
  /// teacher's reaction join the transcript, then the step it leads to.
  void choose(TutorChoice choice) {
    final step = _current;
    if (step is! AskStep || !step.choices.contains(choice)) return;
    _advance(choice.next, [
      LearnerLine(choice.text),
      ReactionLine(choice.reaction, wasCorrect: choice.correct),
    ]);
  }

  void startOver() {
    _begin();
    notifyListeners();
  }

  /// The code a say step shows: its `lines` of `sectionId`, or all of it.
  CodeExcerpt? codeFor(SayStep step) {
    final code = _sectionById(step.sectionId)?.code;
    if (code == null) return null;
    final all = codeLines(code.source);
    final range = step.lines;
    // The contract test keeps ranges inside the code; clamp anyway so a bad
    // file can't break the session.
    final end = range == null ? 0 : math.min(range.end, all.length);
    if (range == null || range.start > end) return (lines: all, firstLine: 1);
    return (
      lines: List<String>.unmodifiable(all.sublist(range.start - 1, end)),
      firstLine: range.start,
    );
  }

  /// The verified output a say step shows, from the lesson's content.
  String? outputFor(SayStep step) =>
      _sectionById(step.showOutput)?.code?.expectedOutput?.trimRight();

  /// The lesson's good version in the learner's language, if it has one.
  Section? get focusedGoodSection {
    final language = focus;
    if (language == null) return null;
    for (final section in _lesson?.sections ?? const <Section>[]) {
      final code = section.code;
      if (code != null &&
          code.language == language &&
          code.variant == CodeVariant.good) {
        return section;
      }
    }
    return null;
  }

  /// Whether the end step offers "See it in `<language>`".
  bool get offersFocusedGood {
    final step = _current;
    return step is EndStep &&
        step.openFocusedGood &&
        focusedGoodSection != null;
  }

  Section? _sectionById(String? id) {
    if (id == null) return null;
    for (final section in _lesson?.sections ?? const <Section>[]) {
      if (section.id == id) return section;
    }
    return null;
  }

  void _begin() {
    final session = _session;
    final first = session?.stepById(session.start);
    _current = first;
    _transcript = first == null
        ? const []
        : List<TranscriptEntry>.unmodifiable([TeacherLine(first)]);
  }

  void _advance(String nextId, List<TranscriptEntry> before) {
    final next = _session?.stepById(nextId);
    if (next == null) return;
    _current = next;
    _transcript = List<TranscriptEntry>.unmodifiable(
        [..._transcript, ...before, TeacherLine(next)]);
    notifyListeners();
  }

  Future<Result<void>> _load() async {
    final lessonResult = await _lessonRepository.getLesson(lessonId);
    if (lessonResult case Error(:final error)) return Result.error(error);
    final notesResult = await _teacherRepository.getNotes(lessonId);
    if (notesResult case Error(:final error)) return Result.error(error);

    _lesson = (lessonResult as Ok<Lesson>).value;
    _session = (notesResult as Ok<TeacherNotes>).value.session;
    _begin();
    notifyListeners();
    return const Result.ok(null);
  }
}
```

- [ ] **Step 4: Run it and see it pass**

Run: `flutter test test/ui/teacher/tutor_session_viewmodel_test.dart`
Expected: all PASS.

- [ ] **Step 5: Analyze**

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 6: Commit**

```bash
git add lib/ui/teacher/view_models/tutor_session_viewmodel.dart test/ui/teacher/tutor_session_viewmodel_test.dart
git commit -m "feat: tutor session view model with branching answers"
```

---

### Task 9: Tutor session screen and route

**Files:**
- Create: `lib/ui/teacher/widgets/tutor_session_screen.dart`
- Modify: `lib/routing/routes.dart`, `lib/routing/router.dart` (Teacher branch)
- Modify: `lib/ui/lesson/widgets/lesson_screen.dart` (`_LessonBodyState.didUpdateWidget`)
- Test: `test/ui/teacher/tutor_session_screen_test.dart` (new), `test/ui/lesson/lesson_screen_test.dart`

**Interfaces:**
- Consumes: `TutorSessionViewModel` and its transcript types (Task 8); `CodeLinesView`, `OutputView` (Task 5); `GlassPanel`, `LoadStateView`, `SettingsButton`, `AppPalette`; `Routes.lesson`, `Routes.quiz`.
- Produces:
  - `Routes.tutorSessionSegment = 'session/:lessonId'`, `Routes.tutorSession(String lessonId)` → `'/teacher/session/<lessonId>'`
  - `TutorSessionScreen({required TutorSessionViewModel viewModel})`
  - Keys: `session-start-over` (app bar), `session-continue`, `session-choice-<index>`, `open-in-lesson-<stepId>`, `session-take-quiz`, `session-see-good`
  - `LessonScreen` scrolls to a new `initialSectionId` when the same lesson page is reused (go_router keeps the page when only `?section=` changes).

- [ ] **Step 1: Write the failing screen test** — `test/ui/teacher/tutor_session_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/teacher/view_models/tutor_session_viewmodel.dart';
import 'package:reading_good_code/ui/teacher/widgets/tutor_session_screen.dart';

import '../../testing/app.dart';
import '../../testing/fakes.dart';

Future<TutorSessionViewModel> _pumpSession(
  WidgetTester tester, {
  FakeTeacherRepository? teacher,
}) async {
  setScreenSize(tester, const Size(800, 1400));
  final viewModel = TutorSessionViewModel(
    lessonId: 'sample',
    lessonRepository: FakeLessonRepository(),
    teacherRepository: teacher ?? FakeTeacherRepository(),
    focus: CodeLanguage.dart,
  );
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(ThemeChoice.fallback),
    home: TutorSessionScreen(viewModel: viewModel),
  ));
  await tester.pumpAndSettle();
  return viewModel;
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('teacher messages appear one at a time', (tester) async {
    await _pumpSession(tester);

    expect(find.text('Sample lesson'), findsOneWidget);
    expect(find.text('Hi! Let us read this lesson together.'), findsOneWidget);
    expect(find.text('Here is the Dart version. Read the line below.'),
        findsNothing);

    await _tap(tester, 'session-continue');

    expect(find.text('Here is the Dart version. Read the line below.'),
        findsOneWidget);
    expect(find.textContaining("print('hi')"), findsOneWidget);
    expect(find.byKey(const ValueKey('open-in-lesson-look-code')),
        findsOneWidget);
  });

  testWidgets('a choice shows as the learner answer, then the reaction',
      (tester) async {
    await _pumpSession(tester);
    await _tap(tester, 'session-continue');
    await _tap(tester, 'session-continue');

    expect(find.text('It prints main'), findsOneWidget); // the button
    await _tap(tester, 'session-choice-1');

    expect(find.text('It prints main'), findsOneWidget); // now the answer
    expect(find.byKey(const ValueKey('session-choice-1')), findsNothing);
    expect(find.text('Not quite: main is the name of the function.'),
        findsOneWidget);
    expect(
      find.text('main is where the program starts. '
          'The text inside print is what shows up.'),
      findsOneWidget,
    );
  });

  testWidgets('a step with verified output shows it', (tester) async {
    final viewModel = await _pumpSession(tester);
    viewModel
      ..continueOn()
      ..continueOn()
      ..choose((viewModel.currentStep! as AskStep).correctChoice);
    await tester.pumpAndSettle();

    expect(find.text('Here is what it really prints.'), findsOneWidget);
    expect(find.text('hi'), findsOneWidget);
  });

  testWidgets('the end offers the quiz and the good version in your language',
      (tester) async {
    final viewModel = await _pumpSession(tester);
    while (viewModel.currentStep is! EndStep) {
      final step = viewModel.currentStep!;
      if (step is AskStep) {
        viewModel.choose(step.correctChoice);
      } else {
        viewModel.continueOn();
      }
    }
    await tester.pumpAndSettle();

    expect(find.text('That is the lesson. Try the quiz next.'), findsOneWidget);
    expect(find.byKey(const ValueKey('session-take-quiz')), findsOneWidget);
    expect(find.text('See it in Dart'), findsOneWidget);
  });

  testWidgets('Start over clears the conversation', (tester) async {
    await _pumpSession(tester);
    await _tap(tester, 'session-continue');

    await _tap(tester, 'session-start-over');

    expect(find.text('Hi! Let us read this lesson together.'), findsOneWidget);
    expect(find.text('Here is the Dart version. Read the line below.'),
        findsNothing);
  });

  testWidgets('says so when the lesson has no tutor session', (tester) async {
    await _pumpSession(tester,
        teacher: FakeTeacherRepository(notes: const {}));

    expect(find.text("This lesson doesn't have a tutor session yet."),
        findsOneWidget);
  });
}
```

- [ ] **Step 2: Write the failing lesson-screen test** — append inside `main()` in `test/ui/lesson/lesson_screen_test.dart`:

```dart
  testWidgets('a new section on a lesson that is already open scrolls to it',
      (tester) async {
    final session = FakeSessionRepository();
    final viewModel = _viewModel(session);
    await _pump(tester, viewModel);
    expect(session.resume?.sectionId, 'tall.s1');

    // Same view model and page, new ?section=: what "Open in the lesson"
    // does when the lesson is already open in the Learn tab.
    await _pump(tester, viewModel, initialSectionId: 'tall.s3');

    final screenHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final rect = tester.getRect(find.text('Section three'));
    expect(rect.bottom, greaterThan(0));
    expect(rect.top, lessThan(screenHeight));
    expect(session.resume?.sectionId, 'tall.s3');
  });
```

- [ ] **Step 3: Run them and see them fail**

Run: `flutter test test/ui/teacher/tutor_session_screen_test.dart test/ui/lesson/lesson_screen_test.dart`
Expected: FAIL — `tutor_session_screen.dart` not found; the lesson test fails because `Section three` is never built.

- [ ] **Step 4: Scroll when an open lesson gets a new section** — in `lib/ui/lesson/widgets/lesson_screen.dart`, add to `_LessonBodyState` after `initState`:

```dart
  /// go_router reuses this page when only `?section=` changes (for example
  /// the Teacher's "Open in the lesson" while the lesson is already open),
  /// so a new target arrives here rather than in [initState].
  @override
  void didUpdateWidget(_LessonBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = widget.initialSectionId;
    if (target == null || target == oldWidget.initialSectionId) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _scrollTo(target);
      _recordCurrentPosition();
    });
  }
```

- [ ] **Step 5: The route** — in `lib/routing/routes.dart`, after `static const String teacher = '/teacher';` add:

```dart
  static const String tutorSessionSegment = 'session/:lessonId';
```

and after `quiz(...)`:

```dart
  /// A tutor session, inside the Teacher tab.
  static String tutorSession(String lessonId) => '$teacher/session/$lessonId';
```

In `lib/routing/router.dart`, add the imports

```dart
import '../ui/teacher/view_models/tutor_session_viewmodel.dart';
import '../ui/teacher/widgets/tutor_session_screen.dart';
```

and give the Teacher branch's `GoRoute(path: Routes.teacher, ...)` a child route (keep its current builder; Task 10 replaces it):

```dart
                GoRoute(
                  path: Routes.teacher,
                  builder: (context, state) => teacherComingNext,
                  routes: [
                    GoRoute(
                      path: Routes.tutorSessionSegment,
                      builder: (context, state) => scopedScreen(
                        state,
                        create: (context) => TutorSessionViewModel(
                          lessonId: state.pathParameters['lessonId']!,
                          lessonRepository: context.read(),
                          teacherRepository: context.read(),
                          focus: session.language,
                        ),
                        builder: (context, viewModel) => TutorSessionScreen(
                          viewModel: viewModel,
                        ),
                      ),
                    ),
                  ],
                ),
```

- [ ] **Step 6: The screen** — `lib/ui/teacher/widgets/tutor_session_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/teacher_notes.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/settings_button.dart';
import '../view_models/tutor_session_viewmodel.dart';
import 'code_lines_view.dart';

const double _bubbleRadius = 20;

/// Room left on the far side of a message, so the two voices line up on
/// opposite sides like a chat.
const double _otherSideInset = 48;

/// A chat-style tutor session: the teacher's messages one at a time, the
/// learner's answers, and what the teacher says back.
class TutorSessionScreen extends StatelessWidget {
  const TutorSessionScreen({required this.viewModel, super.key});

  final TutorSessionViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) =>
                Text(viewModel.lesson?.title ?? 'Tutor session'),
          ),
          actions: [
            IconButton(
              key: const ValueKey('session-start-over'),
              tooltip: 'Start over',
              icon: const Icon(Icons.restart_alt),
              onPressed: viewModel.startOver,
            ),
            const SettingsButton(),
          ],
        ),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          errorMessage: "This lesson doesn't have a tutor session yet.",
          builder: (context) => ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => _Conversation(viewModel: viewModel),
          ),
        ),
      );
}

/// Newest at the bottom. The list is reversed, so it stays at the latest
/// message without a scroll controller.
class _Conversation extends StatelessWidget {
  const _Conversation({required this.viewModel});

  final TutorSessionViewModel viewModel;

  @override
  Widget build(BuildContext context) => ListView(
        reverse: true,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          _Actions(viewModel: viewModel),
          for (final entry in viewModel.transcript.reversed)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _EntryView(entry: entry, viewModel: viewModel),
            ),
        ],
      );
}

class _EntryView extends StatelessWidget {
  const _EntryView({required this.entry, required this.viewModel});

  final TranscriptEntry entry;
  final TutorSessionViewModel viewModel;

  @override
  Widget build(BuildContext context) => switch (entry) {
        TeacherLine(:final step) =>
          _TeacherMessage(step: step, viewModel: viewModel),
        LearnerLine(:final text) => _LearnerMessage(text: text),
        ReactionLine(:final text, :final wasCorrect) =>
          _Reaction(text: text, wasCorrect: wasCorrect),
      };
}

class _TeacherMessage extends StatelessWidget {
  const _TeacherMessage({required this.step, required this.viewModel});

  final TutorStep step;
  final TutorSessionViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final step = this.step;
    final code = step is SayStep ? viewModel.codeFor(step) : null;
    final output = step is SayStep ? viewModel.outputFor(step) : null;
    final target = step is SayStep ? step.sectionId ?? step.showOutput : null;
    return Padding(
      padding: const EdgeInsets.only(right: _otherSideInset),
      child: GlassPanel(
        radius: _bubbleRadius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(step.text, style: textTheme.bodyLarge?.copyWith(height: 1.5)),
            if (code != null) ...[
              const SizedBox(height: 10),
              CodeLinesView(lines: code.lines, firstLineNumber: code.firstLine),
            ],
            if (output != null) ...[
              const SizedBox(height: 10),
              Text(
                'Output',
                style: textTheme.labelMedium?.copyWith(
                  color: palette.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              OutputView(text: output),
            ],
            if (target != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: ValueKey('open-in-lesson-${step.id}'),
                  onPressed: () => context.go(
                    Routes.lesson(viewModel.lessonId, sectionId: target),
                  ),
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('Open in the lesson'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LearnerMessage extends StatelessWidget {
  const _LearnerMessage({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: _otherSideInset),
      child: Align(
        alignment: Alignment.centerRight,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.chipBg,
            borderRadius: BorderRadius.circular(_bubbleRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              text,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: palette.chipFg),
            ),
          ),
        ),
      ),
    );
  }
}

class _Reaction extends StatelessWidget {
  const _Reaction({required this.text, required this.wasCorrect});

  final String text;
  final bool wasCorrect;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: _otherSideInset),
      child: GlassPanel(
        radius: _bubbleRadius,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              wasCorrect ? Icons.check_circle : Icons.lightbulb_outline,
              color: wasCorrect ? palette.correct : palette.accent,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the learner can do now: Continue, pick a choice, or the end actions.
class _Actions extends StatelessWidget {
  const _Actions({required this.viewModel});

  final TutorSessionViewModel viewModel;

  @override
  Widget build(BuildContext context) => switch (viewModel.currentStep) {
        null => const SizedBox.shrink(),
        SayStep() => Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              key: const ValueKey('session-continue'),
              onPressed: viewModel.continueOn,
              child: const Text('Continue'),
            ),
          ),
        AskStep(:final choices) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, choice) in choices.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton(
                    key: ValueKey('session-choice-$index'),
                    onPressed: () => viewModel.choose(choice),
                    child: Text(choice.text),
                  ),
                ),
            ],
          ),
        EndStep() => _EndActions(viewModel: viewModel),
      };
}

class _EndActions extends StatelessWidget {
  const _EndActions({required this.viewModel});

  final TutorSessionViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final good = viewModel.offersFocusedGood
        ? viewModel.focusedGoodSection
        : null;
    final language = viewModel.focus;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          key: const ValueKey('session-take-quiz'),
          onPressed: () => context.go(Routes.quiz(viewModel.lessonId)),
          icon: const Icon(Icons.quiz_outlined),
          label: const Text('Take the quiz'),
        ),
        if (good != null && language != null)
          OutlinedButton.icon(
            key: const ValueKey('session-see-good'),
            onPressed: () => context.go(
              Routes.lesson(viewModel.lessonId, sectionId: good.id),
            ),
            icon: const Icon(Icons.code),
            label: Text('See it in ${language.label}'),
          ),
      ],
    );
  }
}
```

- [ ] **Step 7: Run the tests and see them pass**

Run: `flutter test test/ui/teacher test/ui/lesson && flutter test`
Expected: all PASS.

- [ ] **Step 8: Analyze**

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 9: Commit**

```bash
git add lib/ui/teacher/widgets/tutor_session_screen.dart lib/routing lib/ui/lesson/widgets/lesson_screen.dart test/ui/teacher/tutor_session_screen_test.dart test/ui/lesson/lesson_screen_test.dart
git commit -m "feat: chat-style tutor session screen at /teacher/session/:lessonId"
```

---

### Task 10: The Teacher tab

**Files:**
- Create: `lib/ui/teacher/view_models/teacher_viewmodel.dart`
- Create: `lib/ui/teacher/widgets/teacher_screen.dart`
- Modify: `lib/routing/router.dart` (Teacher branch builder)
- Modify: `lib/ui/coming_next/widgets/coming_next_screen.dart` (drop `teacherComingNext`)
- Test: `test/ui/teacher/teacher_viewmodel_test.dart` (new), `test/ui/shell_test.dart`, `test/ui/teacher/tutor_session_flow_test.dart` (new)

**Interfaces:**
- Consumes: `LessonRepository.getLessons`; `TeacherRepository` (Task 3); `showHelpSheet` (Task 5); `Routes.tutorSession` (Task 9); `TabAppBar`, `GlassPanel`, `PillChip`, `LoadStateView`.
- Produces:
  - `typedef TeacherLesson = ({Lesson lesson, TeacherNotes? notes});`
  - `typedef SectionWithHelp = ({Section section, SectionHelp help});`
  - `TeacherViewModel({required LessonRepository lessonRepository, required TeacherRepository teacherRepository, CodeLanguage? focus})` with `load`, `focus`, `lessons`, `List<SectionWithHelp> helpSections(TeacherLesson item)`
  - `TeacherScreen({required TeacherViewModel viewModel})`
  - Keys: `start-session-<lessonId>`, `browse-help-<lessonId>`, `help-<sectionId>`, `teacher-coming-soon-<lessonId>`

- [ ] **Step 1: Write the failing view model test** — `test/ui/teacher/teacher_viewmodel_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/ui/teacher/view_models/teacher_viewmodel.dart';

import '../../testing/fakes.dart';

Future<TeacherViewModel> _loaded({
  CodeLanguage? focus = CodeLanguage.dart,
  FakeLessonRepository? lessons,
  FakeTeacherRepository? teacher,
}) async {
  final viewModel = TeacherViewModel(
    lessonRepository: lessons ?? FakeLessonRepository(),
    teacherRepository: teacher ?? FakeTeacherRepository(),
    focus: focus,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  test('lists the lessons in the learner language, with their notes',
      () async {
    final viewModel = await _loaded();

    final item = viewModel.lessons.single;
    expect(item.lesson.id, 'sample');
    expect(item.notes, isNotNull);
    // The good version in another language (sample.python) is folded away
    // for a Dart learner, so it isn't listed under Browse help either.
    expect(viewModel.helpSections(item).map((s) => s.section.id),
        ['sample.intro', 'sample.code']);
  });

  test('leaves out lessons without the learner language', () async {
    final viewModel = await _loaded(focus: CodeLanguage.rust);

    expect(viewModel.lessons, isEmpty);
  });

  test('a lesson without notes is listed, with none', () async {
    final viewModel =
        await _loaded(teacher: FakeTeacherRepository(notes: const {}));

    final item = viewModel.lessons.single;
    expect(item.notes, isNull);
    expect(viewModel.helpSections(item), isEmpty);
  });

  test('reports a failure to load the lessons', () async {
    final viewModel = await _loaded(lessons: FakeLessonRepository(fail: true));

    expect(viewModel.load.error, isTrue);
  });
}
```

- [ ] **Step 2: Replace the shell's Teacher test** — in `test/ui/shell_test.dart` add the import `import '../testing/fakes.dart';` and replace the test `the Teacher tab says what is coming next` with:

```dart
  testWidgets('the Teacher tab lists lessons with a tutor session',
      (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    await tester.tap(find.byKey(const ValueKey('tab-teacher')));
    await tester.pumpAndSettle();

    expect(find.text('WORKS OFFLINE'), findsOneWidget);
    expect(find.text('COMING NEXT'), findsNothing);
    expect(find.text('Sample lesson'), findsOneWidget);
    expect(find.byKey(const ValueKey('start-session-sample')), findsOneWidget);
  });

  testWidgets('the Teacher tab says when a lesson has no notes yet',
      (tester) async {
    await tester.pumpWidget(
      testApp(teacher: FakeTeacherRepository(notes: const {})),
    );
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    await tester.tap(find.byKey(const ValueKey('tab-teacher')));
    await tester.pumpAndSettle();

    expect(find.text('Teacher notes coming soon'), findsOneWidget);
    expect(find.byKey(const ValueKey('start-session-sample')), findsNothing);
  });

  testWidgets('Extra credit still says what is coming next', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    await tester.tap(find.byKey(const ValueKey('tab-extra-credit')));
    await tester.pumpAndSettle();

    expect(find.text('COMING NEXT'), findsOneWidget);
  });
```

- [ ] **Step 3: Write the failing flow test** — `test/ui/teacher/tutor_session_flow_test.dart`:

```dart
// A learner reaches a tutor session from the Teacher tab, through the real
// router and screens, with fake repositories.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

import '../../testing/app.dart';

Future<void> _openTeacherTab(WidgetTester tester) async {
  setScreenSize(tester, const Size(800, 1400));
  await tester.pumpWidget(testApp());
  await tester.pumpAndSettle();
  await startLearning(tester, CodeLanguage.dart);
  await tester.tap(find.byKey(const ValueKey('tab-teacher')));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'a learner walks through a session, takes one wrong turn, and ends '
      'at the quiz', (tester) async {
    await _openTeacherTab(tester);
    await _tap(tester, 'start-session-sample');
    expect(find.text('Hi! Let us read this lesson together.'), findsOneWidget);

    await _tap(tester, 'session-continue'); // look-code
    await _tap(tester, 'session-continue'); // predict
    expect(find.text('What do you think it prints?'), findsOneWidget);

    await _tap(tester, 'session-choice-1'); // wrong
    expect(find.text('Not quite: main is the name of the function.'),
        findsOneWidget);

    await _tap(tester, 'session-continue'); // back on the main path
    expect(find.text('Here is what it really prints.'), findsOneWidget);

    await _tap(tester, 'session-continue'); // python
    await _tap(tester, 'session-continue'); // compare
    await _tap(tester, 'session-choice-0'); // right
    expect(find.text('Right: same idea, two languages.'), findsOneWidget);

    await _tap(tester, 'session-continue'); // done
    expect(find.text('See it in Dart'), findsOneWidget);

    await _tap(tester, 'session-take-quiz');
    expect(find.text('QUESTION 1 OF 2'), findsOneWidget);
  });

  testWidgets('Open in the lesson shows that section in the Learn tab',
      (tester) async {
    await _openTeacherTab(tester);
    await _tap(tester, 'start-session-sample');
    await _tap(tester, 'session-continue'); // look-code

    await _tap(tester, 'open-in-lesson-look-code');

    expect(find.text('Some code'), findsOneWidget);
    expect(find.byKey(const ValueKey('reveal-sample.code')), findsOneWidget);
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 1); // Learn, after Home
  });

  testWidgets('Browse help opens the same sheet for a section',
      (tester) async {
    await _openTeacherTab(tester);

    await _tap(tester, 'browse-help-sample');
    await _tap(tester, 'help-sample.code');

    expect(find.byKey(const ValueKey('help-sheet')), findsOneWidget);
    expect(find.text('Look at what print is given.'), findsOneWidget);
  });
}
```

- [ ] **Step 4: Run them and see them fail**

Run: `flutter test test/ui/teacher test/ui/shell_test.dart`
Expected: FAIL — `teacher_viewmodel.dart` not found; the shell and flow tests find no `WORKS OFFLINE` or `start-session-sample`.

- [ ] **Step 5: The view model** — `lib/ui/teacher/view_models/teacher_viewmodel.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/teacher/teacher_repository.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/teacher_notes.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// A lesson on the Teacher tab. Null [notes] means "coming soon".
typedef TeacherLesson = ({Lesson lesson, TeacherNotes? notes});

/// A section and the teacher's help for it, for "Browse help".
typedef SectionWithHelp = ({Section section, SectionHelp help});

class TeacherViewModel extends ChangeNotifier {
  TeacherViewModel({
    required LessonRepository lessonRepository,
    required TeacherRepository teacherRepository,
    this.focus,
  })  : _lessonRepository = lessonRepository,
        _teacherRepository = teacherRepository {
    load = Command0(_load)..execute();
  }

  final LessonRepository _lessonRepository;
  final TeacherRepository _teacherRepository;

  /// Lists only lessons that include this language; all of them when null.
  final CodeLanguage? focus;

  late final Command0<void> load;

  List<TeacherLesson> _lessons = const [];
  List<TeacherLesson> get lessons => _lessons;

  /// The sections of [item] the learner works through that have help.
  List<SectionWithHelp> helpSections(TeacherLesson item) {
    final notes = item.notes;
    if (notes == null) return const [];
    return List<SectionWithHelp>.unmodifiable([
      for (final section in item.lesson.sectionsFor(focus))
        if (notes.helpFor(section.id) case final help?)
          (section: section, help: help),
    ]);
  }

  Future<Result<void>> _load() async {
    final result = await _lessonRepository.getLessons();
    if (result case Error(:final error)) return Result.error(error);
    final lessons = (result as Ok<List<Lesson>>).value;

    final items = <TeacherLesson>[];
    for (final lesson in lessons.where(_isFocused)) {
      // Missing or unreadable notes show as "coming soon", not an error.
      final notes = switch (await _teacherRepository.getNotes(lesson.id)) {
        Ok(:final value) => value,
        Error() => null,
      };
      items.add((lesson: lesson, notes: notes));
    }
    _lessons = List.unmodifiable(items);
    notifyListeners();
    return const Result.ok(null);
  }

  bool _isFocused(Lesson lesson) =>
      focus == null || lesson.languages.contains(focus);
}
```

- [ ] **Step 6: The screen** — `lib/ui/teacher/widgets/teacher_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/pill_chip.dart';
import '../../core/ui/tab_app_bar.dart';
import '../view_models/teacher_viewmodel.dart';
import 'help_sheet.dart';

/// The Teacher tab: what the offline teacher does, then one card per lesson
/// in the learner's language.
class TeacherScreen extends StatelessWidget {
  const TeacherScreen({required this.viewModel, super.key});

  final TeacherViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const TabAppBar(title: 'Teacher'),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          builder: (context) => ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => _TeacherBody(viewModel: viewModel),
          ),
        ),
      );
}

class _TeacherBody extends StatelessWidget {
  const _TeacherBody({required this.viewModel});

  final TeacherViewModel viewModel;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const _OfflineNote(),
          const SizedBox(height: 14),
          if (viewModel.lessons.isEmpty)
            GlassPanel(
              padding: const EdgeInsets.all(20),
              child: Text(
                'No ${viewModel.focus?.label ?? ''} lessons yet. '
                "They're on the way.",
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          for (final item in viewModel.lessons)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _LessonCard(item: item, viewModel: viewModel),
            ),
        ],
      );
}

class _OfflineNote extends StatelessWidget {
  const _OfflineNote();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return GlassPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PillChip(
            label: 'WORKS OFFLINE',
            foreground: palette.chipFg,
            background: palette.chipBg,
          ),
          const SizedBox(height: 12),
          Text(
            'A teacher for every lesson',
            style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'Hints, a line-by-line walkthrough and answers to common '
            'questions on any section, or a tutor session that talks you '
            'through the lesson. It works offline, from notes prepared for '
            'each lesson. An AI teacher that answers your own questions is '
            'coming next.',
            style: textTheme.bodyMedium?.copyWith(color: palette.muted),
          ),
        ],
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({required this.item, required this.viewModel});

  final TeacherLesson item;
  final TeacherViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final lesson = item.lesson;
    return GlassPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            lesson.title,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            lesson.summary,
            style: textTheme.bodyMedium?.copyWith(color: palette.muted),
          ),
          const SizedBox(height: 12),
          if (item.notes == null)
            Text(
              'Teacher notes coming soon',
              key: ValueKey('teacher-coming-soon-${lesson.id}'),
              style: textTheme.bodyMedium?.copyWith(color: palette.muted),
            )
          else ...[
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                key: ValueKey('start-session-${lesson.id}'),
                onPressed: () => context.go(Routes.tutorSession(lesson.id)),
                icon: const Icon(Icons.forum_outlined),
                label: const Text('Start a tutor session'),
              ),
            ),
            _BrowseHelp(
              lessonId: lesson.id,
              sections: viewModel.helpSections(item),
            ),
          ],
        ],
      ),
    );
  }
}

/// The lesson's sections, each opening the Ask-the-teacher sheet.
class _BrowseHelp extends StatelessWidget {
  const _BrowseHelp({required this.lessonId, required this.sections});

  final String lessonId;
  final List<SectionWithHelp> sections;

  @override
  Widget build(BuildContext context) => ExpansionTile(
        key: ValueKey('browse-help-$lessonId'),
        tilePadding: EdgeInsets.zero,
        shape: const Border(),
        collapsedShape: const Border(),
        title: const Text('Browse help'),
        children: [
          for (final (:section, :help) in sections)
            ListTile(
              key: ValueKey('help-${section.id}'),
              contentPadding: EdgeInsets.zero,
              title: Text(section.title),
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  showHelpSheet(context, section: section, help: help),
            ),
        ],
      );
}
```

- [ ] **Step 7: Route the tab to it** — in `lib/routing/router.dart`, add the imports

```dart
import '../ui/teacher/view_models/teacher_viewmodel.dart';
import '../ui/teacher/widgets/teacher_screen.dart';
```

and replace the Teacher route's `builder: (context, state) => teacherComingNext,` with:

```dart
                  builder: (context, state) => scopedScreen(
                    state,
                    create: (context) => TeacherViewModel(
                      lessonRepository: context.read(),
                      teacherRepository: context.read(),
                      focus: session.language,
                    ),
                    builder: (context, viewModel) => TeacherScreen(
                      viewModel: viewModel,
                    ),
                  ),
```

(the `routes: [...]` with the session route from Task 9 stays). In `lib/ui/coming_next/widgets/coming_next_screen.dart`, delete the whole `const teacherComingNext = ComingNextScreen(...);` declaration; `extraCreditComingNext` stays and the router still imports this file for it.

- [ ] **Step 8: Run the tests and see them pass**

Run: `flutter test test/ui/teacher test/ui/shell_test.dart && flutter test`
Expected: all PASS.

- [ ] **Step 9: Analyze**

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 10: Commit**

```bash
git add lib/ui/teacher lib/routing/router.dart lib/ui/coming_next/widgets/coming_next_screen.dart test/ui/teacher test/ui/shell_test.dart
git commit -m "feat: Teacher tab with tutor sessions and help for each lesson"
```

---
### Task 11: The authoring guide

**Files:**
- Create: `docs/teacher-notes-guide.md`

**Interfaces:**
- Consumes: the "Teacher notes" section of `docs/contract.md` (Task 1); the contract test (Task 4).
- Produces: the guide the note-writing agents and their reviewer follow.

- [ ] **Step 1: Write the guide** — `docs/teacher-notes-guide.md`:

````markdown
# Writing teacher notes

Teacher notes are the offline teacher's script for one lesson: help for
every section, coaching for every quiz question, and one tutor session.
They live in `content/teacher/<lessonId>.json`. The exact shape and every
rule are in the "Teacher notes" section of `docs/contract.md`; this guide
is about writing notes that teach well.

## How notes get written

1. Read the lesson (`content/lessons/<id>.json`) and its quiz
   (`content/quizzes/<id>.json`) end to end, including every code example,
   its `expectedOutput` and its `explanation`.
2. Write the file. Start from the example at the end of this guide.
3. Run the checks: `flutter test test/content/contract_test.dart`. It runs
   `checkTeacherNotes` on every teacher file and lists every broken rule.
4. A reviewer agent checks the file against the lesson: every claim about
   the code is true, the tone follows this guide, and every remedial
   branch teaches something new.
5. The first lesson written (`missing-values`) is a sample: the owner
   reviews it in the app before any other lesson gets notes, and their
   feedback is folded into this guide.

## Voice

- Plain and encouraging. Talk to the learner as "you".
- No jargon without a one-line explanation the first time it appears
  ("`None` is Python's way of saying *no value here*").
- Say what the code does, then why it matters. Never "simply" or
  "obviously".
- Stay inside the lesson. Don't introduce ideas the lesson doesn't teach.

## Lengths

| Text | Length |
|---|---|
| A hint | one or two sentences |
| A walkthrough step | two or three sentences |
| A learner question's answer | under 80 words |
| A session step's `text` | under 60 words |
| `tempting`, `reaction` | one or two sentences |

## Never type program output

Output in the lesson is verified in CI; anything typed in teacher text is
not. So:

- To show what a program prints, use a `say` step with `showOutput` set to
  the code section. The app shows that section's verified
  `expectedOutput`.
- In any other text, refer to the output ("the output above", "the second
  line it prints") instead of quoting it.

## Section help

- **Hints** (code sections only, 2–3): a ladder. The first nudges ("Look
  at what happens when the list is empty"), the last nearly gives the
  answer. Each hint must add something the previous one didn't.
- **Walkthrough** (code sections only, at least 1 step): ranges of lines
  in order, not overlapping. Line 1 is the first line of the code as the
  lesson shows it. Explain what those lines do and why they're written
  that way; for a bad version, what goes wrong.
- **Common mistakes** (0–3): mistakes a learner reading this code
  actually makes, each with why it's a mistake.
- **Questions learners ask** (2–4): the questions a curious beginner would
  ask here, answered briefly.

Text and checklist sections get no hints and no walkthrough, but still
2–4 questions.

## Quiz coaching

For every wrong choice of every question:

- `tempting`: why this choice *looks* right. Take the learner's side
  ("It's true that the function returns early, so it's easy to think…").
  Don't just restate that it's wrong: the quiz's explanation already does.
- `reread`: the one section that best explains the idea the learner
  missed.

## The tutor session

- Teach from the lesson's own bad and good pair, in the language of its
  bad version. The last step sets `openFocusedGood: true` so the learner
  can open the good version in their own language.
- Main path: 8–16 steps, at least 2 of them `ask` steps. A good rhythm is
  one or two `say` steps, then a check-in question.
- Show code with `sectionId` and `lines` (a few lines at a time, not the
  whole program), and output with `showOutput`.
- Every wrong choice gets a `reaction` that is kind and specific, then a
  short remedial branch that **explains differently, not louder**: a new
  angle, a smaller example from the lesson, or a question that breaks the
  step into parts. Repeating the same explanation more firmly is not
  allowed.
- A branch rejoins the main path within 4 steps. A "try again" is a new
  step (`q2-retry`), never a jump back: sessions have no cycles.
- End with a recap of what the learner can now do, in one or two
  sentences.

## Before you hand it over

- [ ] `flutter test test/content/contract_test.dart` passes.
- [ ] Every statement about the code matches the lesson's code,
      explanation and verified output.
- [ ] No program output is typed anywhere.
- [ ] Lengths and voice follow this guide.
- [ ] Every remedial branch teaches something the main path didn't.

## Example

A shortened file, to show the shape (a real file has one entry per
section and per question, and a longer session):

```json
{
  "schemaVersion": 4,
  "lessonId": "missing-values",
  "sections": [
    {
      "sectionId": "missing-values.intro",
      "hints": [],
      "walkthrough": [],
      "mistakes": [],
      "questions": [
        {"question": "Is a missing value an error?", "answer": "Not always. Sometimes there is honestly nothing there, and the code has to say what to do then."},
        {"question": "Why does this matter when reading code?", "answer": "Because the missing case is where bugs hide: the happy path usually works."}
      ]
    }
  ],
  "quiz": [
    {
      "questionId": "q1",
      "choices": [
        {"choiceId": "a", "tempting": "It does handle the value, so it looks careful.", "reread": "missing-values.python-good"}
      ]
    }
  ],
  "session": {
    "start": "hello",
    "steps": [
      {"id": "hello", "kind": "say", "text": "Let's read a function that forgets a value can be missing.", "next": "look", "sectionId": "missing-values.python-bad", "lines": [1, 3]},
      {"id": "look", "kind": "ask", "text": "What happens when the value is missing?", "choices": [
        {"text": "It crashes", "correct": true, "reaction": "Yes: nothing checks for it.", "next": "fix"},
        {"text": "It returns zero", "correct": false, "reaction": "That would be nice, but nothing in the code says so.", "next": "look-help"}
      ]},
      {"id": "look-help", "kind": "say", "text": "Follow the missing value line by line: which line uses it first?", "next": "fix"},
      {"id": "fix", "kind": "end", "text": "You spotted the missing check. The good version adds it.", "openFocusedGood": true}
    ]
  }
}
```
````

- [ ] **Step 2: Commit**

```bash
git add docs/teacher-notes-guide.md
git commit -m "docs: teacher notes authoring guide"
```

---

### Task 12: Tidy, README and verify

**Files:**
- Modify: any Dart file this branch touched that `dart format` changes
- Modify: `README.md:39-42`, `README.md:166-167`

**Interfaces:**
- Consumes: everything above.
- Produces: a formatted, analyzed, fully tested branch.

- [ ] **Step 1: Format the files this branch touched**

Run: `dart format $(git diff --name-only main... -- '*.dart')`

- [ ] **Step 2: README** — replace the "Five tabs, plus Home" bullet (lines 39-42) with:

```markdown
- **Five tabs, plus Home.** Learn (lessons focused on your language, with
  the others folded away), Library (reading keys for each language),
  Teacher (help and tutor sessions), Extra credit (coming next) and
  Resources (official sites and organisations). Home, first in the tab
  bar, goes back to the landing page.
- **A teacher that works offline.** "Ask the teacher" on a lesson section
  gives hints, a line-by-line walkthrough, common mistakes and answers to
  the questions learners ask. After a wrong quiz answer it says why that
  choice was tempting and which part to reread. The Teacher tab talks you
  through a lesson with check-in questions. It all comes from notes
  written for each lesson (`content/teacher/`, see
  `docs/teacher-notes-guide.md`).
```

and the "Planned" line under "Status" with:

```markdown
- Planned: an optional AI teacher that answers your own questions from the
  same teacher notes and cites the section it used.
```

- [ ] **Step 3: Full checks**

Run: `flutter analyze && flutter test`
Expected: `No issues found!`; all tests pass.

- [ ] **Step 4: Build and look** (the functional check)

Run (sandbox disabled): `flutter build web --release && cd build/web && python3 -m http.server 8080`

With no teacher files committed yet, check at 390 px and 1280 px, in two themes: every lesson section and the quiz show no teacher buttons; the Teacher tab shows the "WORKS OFFLINE" note and "Teacher notes coming soon" on each lesson; Extra credit still shows "COMING NEXT"; a direct visit to `/teacher/session/missing-values` shows "This lesson doesn't have a tutor session yet." with the tab bar visible; no console errors. The full visual check of the sheet and sessions happens when the sample lesson's notes land.

- [ ] **Step 5: Commit**

```bash
git add -A lib test README.md
git commit -m "chore: format, and describe the offline teacher in the README"
```

---

## Self-review

**Spec coverage**

| Spec requirement | Task |
|---|---|
| Schema v4, contract doc section and version row | 1 |
| Models `TeacherNotes` … `TutorChoice`, `fromJson` with `JsonFields` | 1 |
| `checkTeacherNotes` with every rule (sections, walkthrough, quiz coaching, say-step references, graph rules, main path) | 2 |
| `ContentService` loads `content/teacher/<lessonId>.json`; `TeacherRepository.getNotes`; `TeacherNotesNotFound`; pubspec asset folder | 3 |
| A file that fails to parse is logged and treated as missing | 3 |
| Contract test over `content/teacher/` (passes when empty) | 4 |
| Ask-the-teacher sheet: hints stepping, walkthrough with highlighted range and Back/Next, mistakes and questions as expandable rows | 5 |
| `ask-teacher-<sectionId>` on sections with notes; hidden without notes; closing keeps the scroll position | 6 |
| Quiz: "Why that was tempting" and "Reread this part" after a wrong answer; `ask-teacher-quiz` shows coaching for every wrong choice | 7 |
| Tutor session state (current step, immutable transcript), branching, start over, end actions | 8 |
| `/teacher/session/:lessonId` inside the Teacher tab; one message at a time; code lines, verified output, Open in the lesson; Take the quiz; See it in `<language>` | 9 |
| `/teacher` replaces coming-next: offline note, lesson cards filtered by language, Start a tutor session, Browse help, "Teacher notes coming soon" | 10 |
| Authoring guide `docs/teacher-notes-guide.md` | 11 |
| Functional check before push | 12 |
| Testing list: domain (every shape + one test per check rule), contract, view models (help sheet, tutor session, quiz coaching, Teacher tab), widgets/flows (sheet + scroll, tempting + Reread, full walk-through with one wrong answer, Open in the lesson, Take the quiz) | 1, 2, 4, 5, 6, 7, 8, 9, 10 |

Not in this plan, by design: the real teacher notes (written afterwards,
sample lesson first), the AI teacher, saving sessions, sessions in Progress.

**Placeholder scan:** no TBD/TODO; every code step has complete code; every
run step has a command and expected result.

**Type consistency:** `TeacherRepository.getNotes` → `Result<TeacherNotes>`
everywhere; `TeacherNotesNotFound(lessonId)`; `helpFor` / `coachingFor` /
`forChoice` / `stepById` / `correctChoice` / `nextIds` used as defined in
Task 1; `CodeExcerpt` (`lines`, `firstLine`) and `TranscriptEntry` subtypes
as defined in Task 8; keys `ask-teacher-<sectionId>`, `ask-teacher-quiz`,
`help-sheet`, `close-help`, `show-hint`, `walkthrough-next`,
`session-continue`, `session-choice-<index>`, `session-take-quiz`,
`start-session-<lessonId>`, `browse-help-<lessonId>`, `help-<sectionId>`
match between screens and tests.

**Decisions where the spec left room** (recorded so reviewers don't
re-litigate them):

- Parsing enforces shape (types, non-empty text, `lines` a valid pair,
  unique step ids, ask choices 2–4 with exactly one correct, no `next` on
  an end step); `checkTeacherNotes` enforces everything that needs the
  lesson or quiz, the counts and the graph rules.
- "Every path ends at an end step": with links resolved and no cycles this
  always holds, so the dead-end case is a `next` naming no step.
- Rejoin within 4 hops is measured on the longest path from a step to the
  main path; a branch that ends at an end step off the main path never
  rejoins and is flagged.
- "At least 2 ask steps" counts ask steps on the main path.
- The quiz's Ask-the-teacher button is disabled until the current
  question is answered, so it never reveals the answer.
- Reread pushes the lesson over the quiz (Back returns with answers
  kept); the session's "Open in the lesson" and "See it in `<language>`"
  go to the Learn tab, and the lesson screen now scrolls when an open
  lesson receives a new `?section=`.
- A say step with `sectionId` and no `lines` shows the whole code; a
  `sectionId` on a non-code section only offers "Open in the lesson".
- Browse help lists the sections the learner works through
  (`sectionsFor(focus)`); the lesson screen offers help on every section
  with notes, folded ones included.
- The Teacher branch keeps its stack when switching tabs (StatefulShellRoute),
  so a session survives "Open in the lesson" and coming back; Back from
  the session, or tapping the Teacher tab again, discards it.
- A missing lesson's notes are an error for the tutor session ("This lesson
  doesn't have a tutor session yet."), but not for the lesson or quiz,
  which just hide the teacher.
- Length limits live in the guide and the reviewer's checklist, not in
  `checkTeacherNotes`.
- `newestSchemaVersion` becomes 4 for every reader (as with earlier
  bumps); teacher files require 4 via `teacherNotesSinceVersion`. The
  lesson and quiz "unsupported version" tests move to
  `newestSchemaVersion + 1`.
- The fake teacher repository has notes for the sample lesson by default,
  so existing flows run with the teacher visible; one existing flow test
  gains an `ensureVisible` before a tap (Task 6).
- `content/teacher/.gitkeep` keeps the asset folder in git, because Flutter
  fails the build on a listed asset folder that doesn't exist.
- A `LineRange` value type (not named in the spec) carries walkthrough and
  say-step lines.
