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
    test('treats a findMistake round like a code section', () {
      // A minimal, otherwise-valid session and quiz coaching, built only
      // from sampleRoundLesson's own sections and sampleQuiz's own
      // questions, so this test's problems are only about the sections
      // under test, not incidental noise from reused sample fixtures.
      final session = TutorSession(start: 's1', steps: [
        SayStep(id: 's1', text: 'One.', next: 's2'),
        SayStep(id: 's2', text: 'Two.', next: 'a1'),
        AskStep(id: 'a1', text: 'Q1?', choices: [
          TutorChoice(
              text: 'Right', correct: true, reaction: 'Yes.', next: 's3'),
          TutorChoice(
              text: 'Wrong', correct: false, reaction: 'No.', next: 's3'),
        ]),
        SayStep(id: 's3', text: 'Three.', next: 's4'),
        SayStep(id: 's4', text: 'Four.', next: 'a2'),
        AskStep(id: 'a2', text: 'Q2?', choices: [
          TutorChoice(
              text: 'Right', correct: true, reaction: 'Yes.', next: 's5'),
          TutorChoice(
              text: 'Wrong', correct: false, reaction: 'No.', next: 's5'),
        ]),
        SayStep(id: 's5', text: 'Five.', next: 'end'),
        EndStep(id: 'end', text: 'Done.'),
      ]);

      final notes = TeacherNotes(
        lessonId: 'spot',
        sections: [
          for (final section in sampleRoundLesson.sections)
            SectionHelp(
              sectionId: section.id,
              hints: const [],
              walkthrough: const [],
              mistakes: const [],
              questions: sampleTeacherNotes.sections.first.questions,
            ),
        ],
        quiz: [
          QuestionCoaching(questionId: 'q1', choices: const [
            ChoiceCoaching(choiceId: 'b', tempting: 'x', reread: 'spot.intro'),
          ]),
          QuestionCoaching(questionId: 'q2', choices: const [
            ChoiceCoaching(choiceId: 'a', tempting: 'x', reread: 'spot.intro'),
          ]),
        ],
        session: session,
      );

      final problems = checkTeacherNotes(notes, sampleRoundLesson, sampleQuiz);

      expect(problems, [
        'spot.quotes: a code section needs 2 to 3 hints',
        'spot.quotes: a code section needs at least one walkthrough step',
        'spot.button: a code section needs 2 to 3 hints',
        'spot.button: a code section needs at least one walkthrough step',
      ]);
    });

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

      expect(
          _check(notes), contains('q1: missing coaching for wrong choice "b"'));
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

      expect(_check(notes),
          contains('step "orphan" cannot be reached from start'));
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

      expect(
          _check(notes),
          contains(
              'step "recap": next "nowhere" is not a step in this session'));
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

      expect(
          _check(notes),
          contains(
              'session: the main path has 1 ask steps; it needs at least 2'));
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
