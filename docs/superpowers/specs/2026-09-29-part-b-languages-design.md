# Part B: C#, SQL, HTML and JSON content

Status: approved design, 2026-09-29
Scope: Part B of four. Adds content for the four languages that show
"Lessons coming soon", a find-the-mistake lesson style for HTML and JSON,
CI checks for them, and library guides. Part C's AI teacher comes later.

## Decisions

| Question | Decision |
|---|---|
| How C# and SQL get lessons | They join the existing four lessons as good versions (C# in all four; SQL where the idea fits: The value might be missing, Names that explain themselves) |
| HTML and JSON | A separate find-the-mistake track: two new lessons, "Find the mistake: HTML" and "Find the mistake: JSON" |
| Which mistakes | Both kinds, labelled per round: `validator` (CI proves it with the W3C Nu HTML checker or a JSON parser) and `review` (readability mistakes, checked by the reviewer agent) |
| How the track is built | Ordinary lessons with a new section kind, `findMistake` (lesson schema version 5), so the Learn list, progress, resume, quizzes and the offline teacher all work unchanged |
| Library | One reading-key guide each for C#, SQL, HTML and JSON |

## Content additions

1. **C# good versions** in missing-values, naming, small-functions and
   handling-errors; **SQL good versions** in missing-values (NULL) and
   naming (column names). SQL snippets create their own table and data,
   then query; their `expectedOutput` is exactly what `sqlite3 :memory:`
   prints (`|` between columns, one row per line). Each lesson's teacher
   file gains SectionHelp for its new sections in the same change (the
   contract requires one entry per section). Quizzes are unchanged.
2. **Two find-the-mistake lessons** (orders 5 and 6), 6–8 rounds each, plus
   a short quiz each (same quiz format).
3. **Library guides**: content/library/{csharp,sql,html,json}/*-reading-key.json
   in the existing guide format, bundled like the others.
4. **Teacher notes** for the two new lessons, written after the lessons
   exist (author, reviewer agent, fixes), following docs/teacher-notes-guide.md.
   For rounds: hints ladder toward the wrong line; walkthroughs explain the
   snippet; a short tutor session.

## The findMistake section (lesson schema version 5)

Fields beyond the usual `id`, `kind: "findMistake"`, `title`, `body`:

| Field | Rules |
|---|---|
| `code` | `language` html or json, `variant` "bad", `source`; no `expectedOutput`, no `explanation` |
| `mistake.line` | int, 1-based, within the snippet (lines counted as the code card shows them, trailing blank lines dropped) |
| `mistake.explanation` | non-empty |
| `mistake.checkedBy` | `validator` or `review` |
| `mistake.fixed` | the full corrected snippet |
| `mistake.changedLines` | 1+ ints, each a line of `fixed` that differs from the same-numbered line of the snippet (or is added) |
| `mistake.validatorMessage` | required when `checkedBy` is `validator`, absent otherwise: a fragment of the validator's own error text |
| `realWorld` | optional, as elsewhere |

html and json may appear only in findMistake sections; findMistake sections
never carry `expectedOutput`. docs/contract.md gets the section and a
version-table row (5, approved 2026-09-29). Lessons still read versions 1–4
unchanged; teacher files stay at 4.

## The round in the app

- The prompt, then the snippet as tappable rows (line number + code), each
  announced as "Line N: …, button".
- One tap locks the round. Right: the row turns green with a check mark and
  "You found it." Wrong: the tapped row gets a neutral outline, the real
  line turns amber, and "Not quite: it's line N." Never colour alone.
- Then the explanation with a tag ("Checked by the HTML validator" / "the
  JSON parser" / "Reviewed: a readability mistake"), the fixed snippet with
  `changedLines` marked, and the real-world card.
- The tap isn't saved (like predictions). Progress, viewing and resume work
  as for other sections.
- The Ask-the-teacher button appears on rounds with notes, like any section.

## CI checks (tool/verify_snippets.dart, macOS job)

- **C#**: .NET 9 SDK (`actions/setup-dotnet`); one reusable console project,
  each snippet written to Program.cs and run with `dotnet run`; stdout must
  equal `expectedOutput`.
- **SQL**: `sqlite3 :memory:` with the snippet on stdin; stdout must equal
  `expectedOutput`.
- **findMistake, validator rounds**: JSON — Python's json module must fail on
  the snippet with the error on `mistake.line` and `validatorMessage` in the
  message, and must parse `fixed`. HTML — the W3C Nu checker (vnu.jar, run on
  CI's Java) must report an error on `mistake.line` containing
  `validatorMessage`, and report no errors for `fixed`.
- **findMistake, review rounds**: `fixed` must pass the validator/parser.
- Missing local tools are reported as skipped, not failed (as Java/Rust
  are locally today).

## Testing

Model parsing and every rejection (incl. unknown keys); contract rules
(html/json only in findMistake; mistake/fixed/changedLines/validatorMessage
rules; teacher files cover every section incl. new C#/SQL ones); round view
model (one tap, right/wrong, reveal); round widget (rows, semantics, marks,
tags); flow: pick HTML → Learn → lesson 5 → play a round → quiz. The
verifier's new runners get unit tests with fake processes. Functional check
before push.

## Build order

1. App side: schema v5 + model + contract, round widget, verifier runners
   for C#/SQL/JSON/HTML, CI job changes, docs.
2. Content in parallel, each piece authored then reviewed: C#/SQL versions +
   teacher help; the two find-the-mistake lessons + quizzes; four library
   guides; teacher notes for the new lessons.

## Out of scope

Language-specific lessons for C# or SQL; interactive HTML rendering;
saving round answers; Part C's AI teacher.
