# Offline teacher: teacher notes, Ask the teacher, tutor sessions

Status: approved design, 2026-09-28
Scope: the first half of Part C (AI teacher). Everything here works with no
AI and no network. The AI teacher (API keys, free-text questions) comes
later and answers from the same teacher notes.

## Goal

Give every lesson a teacher that helps without AI:

- **Help when stuck.** From any lesson section: stepped hints, a
  line-by-line walkthrough of the code, common mistakes, and answers to the
  questions learners usually ask. In the quiz: why a wrong answer was
  tempting and which section to reread.
- **Guided tutor sessions.** A chat-style session that talks the learner
  through a lesson, asks check-in questions, reacts to each answer, and takes
  a wrong answer through a short remedial branch before rejoining.

The notes are written by agents, gated by automated checks and a reviewer
agent, with the owner reviewing one lesson as a sample before the rest.

## Decisions

| Question | Decision |
|---|---|
| What the Teacher tab is for | Help when stuck, and guided tutor sessions (both) |
| How sessions react | Branching: a wrong answer takes a remedial branch, then rejoins |
| How notes are written and trusted | Agents write; build-time checks; a reviewer agent per lesson; the owner reviews one sample lesson before the others are written |
| Where notes live | One file per lesson, `content/teacher/<lessonId>.json` (not inside lesson files) |
| Entry points | "Ask the teacher" on lesson sections and in the quiz; the Teacher tab |
| Which code a session teaches from | The lesson's own bad and good pair (the language of its bad version); the last step opens the good version in the learner's language |
| Program output in teacher text | Never typed. A step shows a section's output by reference, rendered from the lesson's CI-verified `expectedOutput` |
| Not in this version | Saving a session part-way, free-text questions, sessions counting toward Progress |

## Content: teacher files

File: `content/teacher/<lessonId>.json`, `schemaVersion` 4. Schema version
4 (approved by the owner 2026-09-28) adds teacher files; lessons, quizzes,
language profiles and library guides are unchanged. `docs/contract.md`
gets a "Teacher notes" section and a version-table row.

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
count, start ≤ end; lines are counted as the code card shows them, with
trailing blank lines dropped) and `text` (non-empty). Mistake: `mistake`, `why`
(non-empty). LearnerQuestion: `question`, `answer` (non-empty).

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
| `end` | optional `openFocusedGood` (bool) | no `next`; `openFocusedGood` offers "See it in your language" |

**Graph rules** (checked at build time):

- Every `next` and `start` names a step in this session.
- Every step is reachable from `start`.
- No cycles. A "try again" is a new step (for example `q2-retry`), not a
  jump back.
- Every path ends at an `end` step.
- The **main path** is the path from `start` that takes each `ask` step's
  correct choice. Every step not on it reaches a main-path step within 4
  `next` hops (remedial branches rejoin quickly).
- 8–16 main-path steps; at least 2 `ask` steps.

## App

### Data

- `lib/domain/models/teacher_notes.dart`: immutable `TeacherNotes`,
  `SectionHelp`, `Walkthrough`, `Mistake`, `LearnerQuestion`,
  `QuestionCoaching`, `ChoiceCoaching`, `TutorSession`, `TutorStep` (sealed:
  `SayStep`, `AskStep`, `EndStep`) and `TutorChoice`, with `fromJson` using
  the existing `JsonFields` checks.
- `lib/domain/teacher_notes_check.dart`: a pure
  `List<String> checkTeacherNotes(TeacherNotes, Lesson, Quiz)` returning
  every rule above that fails, in words a content author can act on. Used by
  the contract test; the app does not run it.
- `ContentService` loads `content/teacher/<lessonId>.json`;
  `TeacherRepository.getNotes(lessonId)` returns the notes, or a
  `TeacherNotesNotFound` error when a lesson has none yet (the UI then hides
  its teacher entry points). Asset directory added to `pubspec.yaml`.

### Ask the teacher (lessons)

Each lesson section with notes shows an "Ask the teacher" button (key
`ask-teacher-<sectionId>`). It opens a bottom sheet for that section:

- **Hints**: the first hint, then "Show another hint" until all are shown.
- **Walk me through it** (code sections): the section's code with the
  current walkthrough range highlighted and its text beneath; Back / Next.
- **Common mistakes** and **Questions learners ask**: expandable rows.

Closing the sheet leaves the lesson exactly where it was.

### Quiz coaching

After a wrong answer, below the existing explanation: "Why that was
tempting" (the choice's `tempting`) and "Reread this part", which opens the
lesson at `reread`. The quiz app bar gets an "Ask the teacher" button (key
`ask-teacher-quiz`) that shows the current question's coaching for every
wrong choice.

### Teacher tab and tutor sessions

`/teacher` replaces the "coming next" page: a note that this teacher works
offline from prepared notes and that an AI teacher is coming, then one card
per lesson that includes the learner's language, with **Start a tutor
session** and **Browse help** (a list of the lesson's sections, each opening
the same sheet). Lessons without notes say "Teacher notes coming soon".

`/teacher/session/:lessonId` (inside the Teacher tab, so the tab bar and
Home stay visible) is a chat-style screen:

- Teacher messages appear one at a time; the learner taps **Continue** after
  a `say` step.
- An `ask` step shows its choices as buttons; the chosen one appears as the
  learner's message, then the reaction, then the step it leads to.
- A step with `sectionId`/`lines` shows those lines of code; `showOutput`
  shows the section's verified output; each has **Open in the lesson**.
- The `end` step shows its recap, **Take the quiz**, and, when
  `openFocusedGood` is set and the learner's language has a good version
  in the lesson, **See it in <language>**.
- **Start over** restarts the session. Leaving the screen discards it.

Session state lives in a `TutorSessionViewModel` (current step, transcript
as an immutable list); it is kept across router rebuilds by the existing
`scopedScreen`.

## Writing the notes

1. **Authoring guide**, `docs/teacher-notes-guide.md`: voice (plain,
   encouraging, second person, no jargon without a one-line explanation),
   lengths (hints one or two sentences; answers under 80 words; session
   steps under 60 words), never type program output, remedial branches
   explain differently rather than louder, and the file rules above.
2. **Sample lesson**: an agent writes `missing-values`; it must pass
   `checkTeacherNotes`; a reviewer agent checks accuracy against the
   lesson's code and outputs, tone against the guide, and that every
   remedial branch teaches something new. **The owner reviews this lesson in
   the app before any other lesson is written.**
3. **Remaining lessons** (`naming`, `small-functions`, `handling-errors`),
   written with the owner's feedback folded into the guide, each through the
   same checks and reviewer before it is committed.
4. Part B lessons get teacher files after their lessons exist; until then
   the app hides their teacher entry points.

## Error handling

A missing teacher file hides the entry points (not an error). A teacher file
that fails to parse is logged and treated as missing, so a bad file never
breaks a lesson; the contract test stops such a file from being committed.

## Testing

- **Domain**: `fromJson` for every shape, including rejections;
  `checkTeacherNotes` with one test per rule (unknown section, overlapping
  walkthrough, lines outside the code, missing coaching for a wrong choice,
  coaching for the correct choice, unreachable step, cycle, dead end, branch
  rejoining after 5 hops, too few asks).
- **Contract**: every file in `content/teacher/` passes `checkTeacherNotes`
  against its lesson and quiz.
- **View models**: help sheet (hint stepping, walkthrough stepping), tutor
  session (say → continue, ask → reaction → branch → rejoin, end actions,
  start over), quiz coaching lookup, Teacher tab list (language filter,
  lessons without notes).
- **Widgets/flow**: Ask the teacher opens the sheet and closing keeps the
  scroll position; a wrong quiz answer shows the tempting note and Reread
  opens the section; a full session walk-through with one wrong answer;
  Open in the lesson and Take the quiz navigate.
- **Functional check** before push, as usual.

## Out of scope

The AI teacher, API keys and free-text questions (Part C, second half);
teacher notes for Part B languages; saving sessions; counting sessions in
Progress.
