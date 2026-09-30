# Data contract

The app's data models. Content files in `content/` must match these
shapes exactly; `test/content/contract_test.dart` enforces it.

**Do not add, remove, or rename a field without the project owner's approval.**
Bump `schemaVersion` when a change is approved.

## Versions

The app reads `schemaVersion` 1 to 6.

| Version | Change |
|---|---|
| 1 | Original lesson and quiz shapes |
| 2 | Adds optional `realWorld` to CodeExample and Question (approved 2026-09-27) |
| 3 | Adds language profiles, library guides and the csharp, html and json code languages (approved 2026-09-27) |
| 4 | Adds teacher notes, one file per lesson (approved 2026-09-28) |
| 5 | Adds `findMistake` lesson sections (approved 2026-09-29) |
| 6 | Adds projects for Extra credit tours; only project files use it (approved 2026-09-29) |

## Lesson

File: `content/lessons/<id>.json`

| Field | Type | Rules |
|---|---|---|
| `schemaVersion` | int | `1` to `5`; at least `2` if any `realWorld` is used, `3` if any csharp code; `5` if and only if the lesson has a `findMistake` section |
| `id` | string | kebab-case, unique, equals the file name |
| `order` | int | ≥ 1, unique across lessons; sets list order |
| `title` | string | non-empty |
| `summary` | string | non-empty, one sentence |
| `sections` | Section[] | at least one |
| `quizId` | string | must match an existing quiz's `id` |

### Section

| Field | Type | Rules |
|---|---|---|
| `id` | string | `<lessonId>.<slug>`, unique across all content; the AI teacher cites this |
| `kind` | `"text"` \| `"checklist"` \| `"code"` \| `"findMistake"` | `findMistake` only in lessons, schemaVersion ≥ 5; see [FindMistake section](#findmistake-section) |
| `title` | string | non-empty |
| `body` | string | plain text; paragraphs separated by a blank line |
| `items` | string[] | required and non-empty when `kind` is `checklist`; absent otherwise |
| `code` | CodeExample | required when `kind` is `code` or `findMistake`; absent otherwise |

In lessons, html and json code appears only in `findMistake` sections.

### CodeExample

| Field | Type | Rules |
|---|---|---|
| `language` | `"dart"` \| `"python"` \| `"swift"` \| `"java"` \| `"rust"` \| `"typescript"` \| `"sql"` \| `"csharp"` \| `"html"` \| `"json"` | csharp, html and json need schemaVersion ≥ 3 |
| `variant` | `"bad"` \| `"good"` | |
| `source` | string | the exact program; in lessons, CI runs it when `expectedOutput` is set |
| `expectedOutput` | string? | exact stdout, verified by CI; `null` for fragments that can't run alone. Lessons only: guide code is never run, so in library guides it must be `null`. csharp: the snippet is the whole `Program.cs` of a default .NET 9 console project (top-level statements, `ImplicitUsings` and `Nullable` on), one file only, run with `dotnet run`. sql runs with `sqlite3 :memory:` (`\|` between columns, one row per line) |
| `explanation` | string | why this code is bad or good |
| `realWorld` | RealWorld? | optional, schemaVersion ≥ 2; shown after the reveal |

### FindMistake section

A find-the-mistake round: the learner taps the one line with a mistake,
then sees why and the corrected snippet. Only these keys are allowed; any
other key (for example `items`, or `expectedOutput` in `code`) is rejected.

| Field | Type | Rules |
|---|---|---|
| `id`, `title`, `body` | string | as for every section; `body` is the prompt |
| `kind` | `"findMistake"` | |
| `code` | object | `language` `"html"` or `"json"`, `variant` `"bad"`, `source`, optional `realWorld`; no `expectedOutput`, no `explanation` |
| `mistake` | Mistake | |

Mistake:

| Field | Type | Rules |
|---|---|---|
| `line` | int | 1-based, within the snippet (lines counted as the code card shows them, trailing blank lines dropped); must be one of `changedLines`. For `validator`, also the line the checker reports the error on |
| `explanation` | string | non-empty; why that line is wrong |
| `checkedBy` | `"validator"` \| `"review"` | `validator`: CI proves it with the W3C Nu HTML checker or Python's JSON parser; `review`: a readability mistake, checked by the reviewer |
| `fixed` | string | the full corrected snippet |
| `changedLines` | int[] | at least one, ascending, no repeats; each a line of `fixed` that differs from the same-numbered line of the snippet (or is added) |
| `validatorMessage` | string | required and non-empty when `checkedBy` is `validator`, absent otherwise: a fragment of the validator's own error text |

CI (`tool/verify_snippets.dart`) checks every round: for `validator`, the
validator must report an error on `line` whose message contains
`validatorMessage`, and for HTML no error on any other line (Python's JSON
parser reports only its first error); the snippet of a `review` round and
every `fixed` must have no errors.

### RealWorld

The idea in use in a real product or process. Written as a typical
scenario, never as a claim about a specific real incident.

| Field | Type | Rules |
|---|---|---|
| `setting` | string | non-empty; a short place or product, e.g. "Food delivery app" |
| `scenario` | string | non-empty; one or two sentences on what happens there |
| `takeaway` | string | non-empty; the one thing to remember |

## Quiz

File: `content/quizzes/<id>.json`

| Field | Type | Rules |
|---|---|---|
| `schemaVersion` | int | `1` or `2`; `2` if any `realWorld` is used |
| `id` | string | unique, equals the file name |
| `lessonId` | string | must match an existing lesson's `id` |
| `questions` | Question[] | at least one |

### Question

| Field | Type | Rules |
|---|---|---|
| `id` | string | unique within the quiz |
| `prompt` | string | non-empty |
| `choices` | Choice[] | 2 to 5 entries, unique `id`s |
| `correctChoiceId` | string | must match one choice's `id` |
| `explanation` | string | shown after answering, right or wrong |
| `realWorld` | RealWorld? | optional, schemaVersion ≥ 2; shown with the explanation |

### Choice

| Field | Type | Rules |
|---|---|---|
| `id` | string | non-empty |
| `text` | string | non-empty |

## Language profile

File: `content/languages/<id>.json`

| Field | Type | Rules |
|---|---|---|
| `schemaVersion` | int | `3` |
| `id` | string | one of the CodeExample language ids; equals the file name |
| `name` | string | display name, e.g. "C#" |
| `tagline` | string | non-empty, one line |
| `usedFor` | string[] | 3 to 5 entries |
| `pros` | string[] | 3 to 4 entries |
| `cons` | string[] | 3 to 4 entries |
| `links` | Link[] | at least one with `kind` `official-site` |

Link: `label` (non-empty), `url` (must start with `https://`), `kind`
(`official-site` \| `organization` \| `docs`).

## Library guide

File: `content/library/<languageId>/<id>.json`

| Field | Type | Rules |
|---|---|---|
| `schemaVersion` | int | `3` |
| `id` | string | kebab-case, equals the file name, unique across guides |
| `languageId` | string | matches a language profile and the folder name |
| `title` | string | non-empty |
| `summary` | string | non-empty, one sentence |
| `sections` | Section[] | at least one; the same Section shape as lessons, ids `<guideId>.<slug>`; code `expectedOutput` must be `null` (guide code is not run) |

Each `content/library/<languageId>/` folder must be listed under `assets`
in `pubspec.yaml`, because Flutter asset folders aren't recursive.

## Teacher notes

File: `content/teacher/<lessonId>.json`. Optional: a lesson without one
hides its teacher entry points. How to write them:
`docs/teacher-notes-guide.md`. `checkTeacherNotes`
(`lib/domain/teacher_notes_check.dart`) enforces every rule below, and the
contract test runs it on every file. `content/teacher/` must be listed
under `assets` in `pubspec.yaml`.

| Field | Type | Rules |
|---|---|---|
| `schemaVersion` | int | `4` (teacher files stay at 4 when lessons move to 5) |
| `lessonId` | string | an existing lesson's `id`; equals the file name |
| `sections` | SectionHelp[] | exactly one per section of the lesson, in lesson order |
| `quiz` | QuestionCoaching[] | exactly one per question of the lesson's quiz, in quiz order |
| `session` | Session | |

### SectionHelp

| Field | Type | Rules |
|---|---|---|
| `sectionId` | string | a section of this lesson |
| `hints` | string[] | code and findMistake sections: 2–3, from a nudge to nearly the answer; other sections: empty |
| `walkthrough` | Walkthrough[] | code and findMistake sections: at least 1, in line order, not overlapping; other sections: empty |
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

## Projects

File: `content/projects/<id>.json`, one per project, for the Extra credit
tab. The folder may hold no JSON files (it keeps a `.gitkeep`) and must be
listed under `assets` in `pubspec.yaml`. `Project.fromJson`
(`lib/domain/models/project.dart`) enforces the shapes and `checkProject`
(`lib/domain/project_check.dart`) the rules below; the contract test runs
both, offline. `tool/verify_projects.dart` (CI) fetches every file at the
pinned commit and checks the rest: the licence file, line ranges, the
400-line limit, TypeScript imports and every run stop's output.

| Field | Type | Rules |
|---|---|---|
| `schemaVersion` | int | `6` |
| `id` | string | kebab-case, unique, equals the file name |
| `title` | string | non-empty |
| `summary` | string | non-empty, one sentence |
| `language` | `"python"` \| `"typescript"` \| `"sql"` | |
| `repo` | string | `<owner>/<repo>` on GitHub |
| `commit` | string | the pinned commit, a 40-character lowercase SHA |
| `licence` | `"MIT"` \| `"ISC"` \| `"BSD-2-Clause"` \| `"BSD-3-Clause"` | no Apache-2.0, no copyleft |
| `licenceFile` | string | the licence file's path in the repo. CI: its first line is `MIT License`, `ISC License`, `BSD 2-Clause License` or `BSD 3-Clause License` to match `licence`, and it contains `copyright` exactly |
| `copyright` | string | the copyright line, as the licence file has it |
| `excerpt` | string? | set when the files are an excerpt of a larger project, and says so |
| `files` | string[] | paths in the repo, fetched from `https://cdn.jsdelivr.net/gh/<repo>@<commit>/<path>` when a learner opens the project; each listed once, and each ends in `.py`, `.ts` or `.sql` to match `language` |
| `driver` | Driver? | a file written for the tour |
| `tour` | Stop[] | 6–10 stops, at least one `predict` and one `run` |

Size: at most 7 paths counting the driver (under 8 files) and at most 400
lines in all, driver included (CI). Python uses the standard library only
(CI runs plain `python3`); TypeScript imports only relative paths (CI);
SQL is schema, seed data and queries.

Every path — in `files`, the driver's `path`, and every stop's `file` and
run `files` — must be a plain relative path: no `.` or `..` segment, no
empty segment (so no leading or doubled `/`), and none of `\`, `?`, `#`,
`%` or whitespace. These paths are dropped into a jsDelivr URL, so an
unsafe one would build a broken or unintended URL.

Driver: `path` (not one of `files`; same extension rule) and `source` (at
most 20 lines). It is bundled, never fetched; the app labels it "Written
for this tour", and it is covered by this repo's licence, not the
project's.

### Stop

| Field | Type | Rules |
|---|---|---|
| `id` | string | `<projectId>.<slug>`, slug kebab-case, unique in the tour; the AI teacher cites this |
| `kind` | `"read"` \| `"predict"` \| `"run"` | |
| `title` | string | non-empty |
| `file` | string | one of `files` or the driver's `path` |
| `lines` | int[2] | 1-based, inclusive, start ≤ end, within the file as the code card counts lines (trailing blank lines dropped) |
| `explanation` | string | what these lines do, plain text |
| `question` | Question | predict stops only |
| `run` | Run | run stops only |
| `help` | SectionHelp | the [SectionHelp](#sectionhelp) shape with `sectionId` equal to the stop `id` and `walkthrough` empty. Predict and run stops: 2–3 hints, from a nudge to nearly the answer; read stops: 0–3 hints. 0–3 mistakes, 2–4 questions |

Question: `prompt` (non-empty), `choices` (2–4 of `{id, text, why}`; ids
unique; every `why` non-empty: why it is right, or why it is tempting but
wrong) and `correctChoiceId` (one of the choice ids).

Run: `prompt` (non-empty: what to predict), `files` (each one of `files`
or the driver's `path`, listed once, in run order; the last is the entry
point) and `expectedOutput` (exact stdout, verified by CI). How CI runs
it, with the lesson snippet runners:

- python: every run file except the entry is written at its path
  relative to the entry's folder, and the entry runs as `main.py` with
  `python3`. Every run file is in the entry's folder or below it.
- typescript: the same, with the entry run as `main.ts` by
  `npx --yes tsx` (Node 22), so the files compile together with the
  driver. Same folder rule.
- sql: the run files are joined in order with one newline between them
  and fed to `sqlite3 -batch -bail :memory:` (`|` between columns, no
  header row).

## App config

File: `content/app.json`, a single object. It has its own `schemaVersion`,
separate from the content versions in the table above.

| Field | Type | Rules |
|---|---|---|
| `schemaVersion` | int | `1` |
| `premiumUrl` | string? | `null`, or an absolute `https` URL with a host. When set, the certificate shows "Get CodeMas AI", which opens it; `null` or anything else shows no button |

No other keys. `test/content/app_config_contract_test.dart` checks the file.

## Progress

Stored on the device only (never in `content/`), one record per lesson.

| Field | Type | Rules |
|---|---|---|
| `lessonId` | string | matches a lesson `id` |
| `sectionsViewed` | string[] | section `id`s, no duplicates |
| `quizBestScore` | int? | correct answers in the best attempt; `null` before any attempt |
| `quizAttempts` | int | ≥ 0 |
| `completedAt` | DateTime? | ISO-8601 UTC; set the first time every section is viewed and the quiz is passed |

A quiz is passed when `quizBestScore` ≥ 80% of the question count, rounded up.

## Session

Stored on the device only: the chosen language (a language id) and the
recent lessons, a list of up to five resume points, newest first, one per
lesson (`lessonId`, `sectionId`, `updatedAt` as ISO-8601 UTC). The first one
is where the Continue card resumes. A single resume point saved by an older
build is read as a one-entry list until the next save replaces it.

## Tour progress

Stored on the device only, one record per project under `tour.<projectId>`:
`attempt` (the tour in progress, or `null`: `stopIndex`, `answers` by stop
id as `{isRight, points, choiceId?}`, `revealed` run stop ids, `helpUsed`
by stop id), `bestScore` (int?), `finished` (bool: finished at least once)
and `budget` (`{uses, since}` with `since` ISO-8601 UTC, or `null` for a
full budget).

## Tutor sessions

Stored on the device only, under the single key `tutor.finished`: a JSON
list of the lesson ids whose tutor session reached its end step at least
once, no duplicates. Leaving a session midway saves nothing. Resetting
progress in Settings clears it; tour progress is left alone.

## Rewards

Stored on the device only:

- `settings.celebrations`: a bool, the Celebrations switch in Settings;
  missing means on. Off hides the celebration overlays and toasts (the
  teacher's CODEy stays).
- `rewards.celebrated`: a JSON list of the badge ids already celebrated,
  sorted, no duplicates, so each badge celebrates once. Ids:
  `first-lesson`, `halfway`, `all-lessons`, `tour-guide`, `finished`.
  Resetting progress in Settings clears it; the switch stays.

The finish line and the badges are never stored: they are counted from
lesson progress, quiz question counts and tour progress each time. A lesson
step is done when the lesson is completed and its best quiz score is at
least 80% of its questions (rounded up); a tour step is done when the tour
has been finished and its best score is at least half its maximum.
