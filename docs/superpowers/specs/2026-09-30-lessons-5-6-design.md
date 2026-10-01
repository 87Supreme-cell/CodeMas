# Lessons 7 and 8, and two more find-the-mistake rounds each

Status: approved design, 2026-09-30

Scope: two new lessons for the general-purpose languages and two new rounds
each for the HTML and JSON find-the-mistake lessons. Content only: the app,
the contract and the CI checks do not change. The finish line, badges,
progress bar and language counts pick the new lessons up by themselves.

## Lesson 7: "Flat, not nested" (`flat-not-nested`, order 7)

- Idea: check the bad cases first and return early, instead of nesting
  `if`s several levels deep. The happy path reads straight down.
- Bad version (Python): one function with the checks nested three or more
  deep, the real work buried at the bottom.
- Good versions: Python, Dart, Swift, Java, Rust, TypeScript and C#, each
  idiomatic (Swift `guard`, early `return` elsewhere), all solving the same
  task with the same output.
- No SQL version: the idea does not fit SQL (as Part B decided for
  small functions).

## Lesson 8: "Check what comes in" (`check-input`, order 8)

- Idea: code that works on normal input but trusts whatever it is given;
  the kind of gap AI-written code often leaves. The bad version turns a
  negative quantity into a refund (or lets an out-of-range value through);
  the good version checks values at the boundary and rejects bad ones with
  a clear reason, before doing any work.
- Bad version (Python); good versions in Python, Dart, Swift, Java, Rust,
  TypeScript and C#.
- SQL good version: a table whose `CHECK` constraints refuse bad rows; the
  snippet shows the good row stored and the bad one rejected, with output
  exactly as `sqlite3 :memory:` prints it (as the other SQL snippets do).
  The reading key notes that the database is the last line of defence, not
  the only one.

## Find-the-mistake: two new rounds each

- HTML (`find-the-mistake-html`): a form field with no label; a button
  made from a clickable `div`. Checked by the W3C HTML validator where the
  validator flags it, otherwise marked as a reviewer's catch, as the
  existing rounds do.
- JSON (`find-the-mistake-json`): a number stored as a string (`"42"`); a
  key spelled two ways in the same file.

## For every new lesson and round

- Lesson sections follow `docs/contract.md` and the existing lessons: an
  intro, the bad version, the good versions, and a reading key; every code
  snippet's `expectedOutput` is what it really prints (CI verifies).
- A quiz of 4 or 5 questions with explanations and real-world examples.
- Teacher notes following `docs/teacher-notes-guide.md`: help for every
  section (hints, walkthrough, mistakes, questions), quiz rereads, and a
  tutor session with check-in questions, so CODEy can teach it.
- New rounds get teacher notes for their sections; existing quiz questions
  stay as they are.

## Out of scope

More than two new lessons, new lesson formats, app or contract changes,
premium-app (AI track) content.
