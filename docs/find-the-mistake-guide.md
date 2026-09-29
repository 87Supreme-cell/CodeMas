# Writing find-the-mistake rounds

The HTML and JSON lessons are made of rounds: a short snippet with one
planted mistake. The learner taps the line they think is wrong, then sees
why, who checked it, and the fixed snippet with its changed lines marked.
The exact shape is the "FindMistake section" in
[contract.md](contract.md); the contract test rejects anything else.

## One mistake, on one line

- Keep snippets short (about 4 to 12 lines) and plant exactly one mistake.
- `line` is the line the learner should tap, counted as the code card
  shows it (1-based, trailing blank lines dropped).
- `fixed` is the whole corrected snippet. List in `changedLines` every line
  of `fixed` you changed or added; the contract test rejects a listed line
  that matches the snippet.
- `line` must be one of `changedLines`: the line the learner taps is a line
  the fix changes. The contract test rejects anything else.

## Validator or review

- `validator`: a mistake the tool proves. CI runs the checker on the
  snippet and needs an error on `line` whose message contains
  `validatorMessage`. Copy a short, stable fragment of the tool's own
  message, such as `Expecting property name enclosed in double quotes` or
  `Stray end tag`.
- `review`: a readability or accessibility mistake that is still valid
  code (a `div` used as a button, a vague key name). CI checks the snippet
  has no validator errors, so the round has exactly one mistake; the
  reviewer agent checks the mistake itself.
- Every `fixed` must pass the validator, in both kinds.

## The reported line is the line to fix

For a `validator` round, `line` must be the line the checker reports, and
that must also be the line the learner fixes. Some mistakes are reported
on a later line than the one to fix; don't plant those, since the round
can't pass both CI and the contract test.

## HTML

CI checks HTML with the W3C Nu HTML checker (`vnu.jar`). It reports the
missing parts of a document (the doctype, a `<title>`) as errors, so every
snippet starts with a short, valid preamble. `<head>`, `<body>` and the
closing `</html>` are optional in HTML, so leave them out and keep the
snippet within about 12 lines:

```html
<!DOCTYPE html>
<html lang="en">
<meta charset="utf-8">
<title>Menu</title>
<p>Today's soup: tomato.</p>
```

The checker reports every error, so a `validator` round's snippet must
have errors on `line` only (CI fails the round and lists any others).

Choose mistakes the checker reports on their own line: a stray end tag,
a missing required attribute (`<img>` without `alt`), a bad attribute
value, an element where it isn't allowed. Keep each tag on one line, since
the checker reports a tag's last line. Avoid mistakes reported somewhere
else: an unclosed element is reported at a later end tag (or the end of
the file), not where the closing tag is missing.

## JSON

CI parses JSON with Python's `json` module (Python 3.12 in CI), which stops
at the first error, so the planted mistake must be the first one. It also
rejects `NaN`, `Infinity` and `-Infinity`, which Python would otherwise
accept.

Plant mistakes Python reports on the line to fix, with the same wording in
every version:

- a single-quoted key (`'name': "Ada"`) or an unquoted key (`name: "Ada"`):
  `Expecting property name enclosed in double quotes`
- a single-quoted string (`"name": 'Ada'`), or a Python word such as
  `True` or `None` for a value: `Expecting value`

Avoid mistakes reported on another line. A missing comma between two
items is reported on the next item's line; a missing closing brace at the
end of the file; a trailing comma on the next line by 3.12 (but on the
comma's own line by 3.13). Check with Python 3.12.

## Check before you hand it over

```bash
flutter test test/content/contract_test.dart
VNU_JAR=/path/to/vnu.jar dart run tool/verify_snippets.dart --only=html,json
```

`vnu.jar` needs Java 17 or later; CI downloads it from the `vnu-jar` npm
package. Without `VNU_JAR`, HTML rounds are skipped locally (pass
`--allow-missing` to let skips pass) and checked in CI.

## Round lessons: teacher notes

A lesson made of rounds gets teacher notes like any other lesson (see
[teacher-notes-guide.md](teacher-notes-guide.md)), with these differences:

- **Hints** (2 to 3): ladder toward the wrong line. Only the last hint
  points at the line itself; the earlier ones point at what to look for
  ("check how each name is quoted").
- **Walkthrough**: the learner can open it before tapping, so say what
  each line is for without naming the flaw ("line 2 names the player").
  The mistake's own `explanation` covers what is wrong.
- **No `showOutput`**: rounds have no output, so no `say` step shows one.
- **`openFocusedGood`**: set it to `false` or leave it out: a round
  lesson has no good code section for it to open.
- **The tutor session** still needs 8 to 16 main-path steps with at least
  2 `ask` steps. Show a round's snippet with `sectionId` and `lines`, and
  ask the learner to predict which line trips a reader (or the checker)
  before revealing it.
