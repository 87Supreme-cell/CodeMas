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

## HTML

CI checks HTML with the W3C Nu HTML checker (`vnu.jar`). It reports the
missing parts of a document (the doctype, a `<title>`) as errors, so write
every snippet as a whole small document:

```html
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>Menu</title>
</head>
<body>
<p>Today's soup: tomato.</p>
</body>
</html>
```

## JSON

CI parses JSON with Python's `json` module (Python 3.12 in CI), which stops
at the first error, so the planted mistake must be the first one. Python's
wording and line can change between versions: a trailing comma is reported
on the next line as `Expecting property name enclosed in double quotes` by
3.12, but as `Illegal trailing comma before end of object` on the comma's
line by 3.13. Prefer mistakes every version reports the same way (single
quotes, a missing comma between two items, a missing closing brace), and
check with Python 3.12.

## Check before you hand it over

```bash
flutter test test/content/contract_test.dart
VNU_JAR=/path/to/vnu.jar dart run tool/verify_snippets.dart --only=html,json
```

`vnu.jar` needs Java 17 or later; CI downloads it from the `vnu-jar` npm
package. Without `VNU_JAR`, HTML rounds are skipped locally (pass
`--allow-missing` to let skips pass) and checked in CI.

## Teacher notes

A round counts as a code section in teacher notes: 2 to 3 hints that
ladder toward the wrong line without naming it until the last, and a
walkthrough that explains the snippet. See
[teacher-notes-guide.md](teacher-notes-guide.md).
