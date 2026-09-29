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
2. Write the file. Use the example at the end of this guide for the
   shape only.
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
  (None is Python's way of saying "no value here").
- Say what the code does, then why it matters. Never "simply" or
  "obviously".
- Stay inside the lesson. Don't introduce ideas the lesson doesn't teach.

## Plain text and ids

- All teacher text shows as plain text. There is no Markdown: backticks,
  asterisks and underscores appear literally (a word in backticks shows
  its backticks), so use plain words, and plain quotes for emphasis.
- Section ids are the lesson's full ids, as in the lesson file
  (`missing-values.intro`). Quiz question and choice ids are the short ids
  from the quiz file (`q1`, `a`).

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

## Lessons made of find-the-mistake rounds

Round lessons (HTML and JSON) change a few of the rules below: hints and
walkthroughs must not give the mistake away, there is no `showOutput`, and
`openFocusedGood` is `false` or left out. See "Round lessons: teacher
notes" in [find-the-mistake-guide.md](find-the-mistake-guide.md).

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

For a made-up lesson, `example-lesson`, so none of its claims are about
a real one.

This is a shortened sketch of the shape, not a valid file: a real file has one entry per section and per question, and a main path of 8–16 steps with at least 2 questions.

```json
{
  "schemaVersion": 4,
  "lessonId": "example-lesson",
  "sections": [
    {
      "sectionId": "example-lesson.intro",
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
        {"choiceId": "a", "tempting": "It does mention the value, so it looks careful.", "reread": "example-lesson.good"}
      ]
    }
  ],
  "session": {
    "start": "hello",
    "steps": [
      {"id": "hello", "kind": "say", "text": "Let's read a function and ask what it does when a value is missing.", "next": "look", "sectionId": "example-lesson.bad", "lines": [1, 3]},
      {"id": "look", "kind": "ask", "text": "Does anything in these lines check for the missing case?", "choices": [
        {"text": "No, nothing checks for it", "correct": true, "reaction": "Right: every line assumes the value is there.", "next": "fix"},
        {"text": "Yes, the first line does", "correct": false, "reaction": "The first line only receives the value; it doesn't look at it yet.", "next": "look-help"}
      ]},
      {"id": "look-help", "kind": "say", "text": "Follow the value line by line: which line would notice if it were missing?", "next": "fix"},
      {"id": "fix", "kind": "end", "text": "You spotted the missing check. The good version adds it.", "openFocusedGood": true}
    ]
  }
}
```
