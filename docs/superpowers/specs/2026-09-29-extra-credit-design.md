# Extra credit: guided tours of real open-source projects

Status: approved design, 2026-09-29 (all four sections approved by the owner).
Scope: Part D, first stage (D1). The live in-browser sandbox is D2, later
(see "D2: live sandbox, later").

## Goal

Replace the Extra credit tab's "coming next" page with guided tours of
small, real, well-written open-source projects. Learners read the code
stop by stop, predict what it does, see what it prints, and get help from
the offline teacher notes and the AI teacher, with a score and a limited
help budget that make answering on your own worth something.

## Decisions

| Question | Decision |
|---|---|
| Scope | D1 now: projects, guided tours, recorded runs, teacher, scores. D2 (live sandbox) later. No paid tier |
| Where projects come from | A curated list bundled as small JSON; project source files fetched on demand from jsDelivr's GitHub mirror, pinned to a commit SHA |
| Licences | MIT, ISC, BSD-2-Clause, BSD-3-Clause only. No Apache-2.0 for now (NOTICE rules), no copyleft (GPL, LGPL, AGPL, MPL) |
| First version | Three projects: one each for Python, TypeScript and SQL |
| Learner activity | Guided code tour only (no free exploring, no editing, no challenges in D1) |
| Runs in D1 | Recorded output, verified in CI with the existing snippet runners, shown as "Recorded run" |
| Help limits | Points per stop, plus a shared help budget per tour that locks help on unanswered stops and refills over time |
| Competing | Against your own best score only; no leaderboards (they need accounts and a server) |
| Paid tier | Not in scope. It would need accounts, payments and a backend; a separate architectural decision |

## Section 1: projects and tours as content

- In the app: `content/projects/<projectId>.json` holds id, title,
  summary, language (`python`, `typescript` or `sql`), repo, the pinned
  commit SHA, licence and copyright line, the files to show, the run entry
  point, and the tour (6–10 stops).
- Fetched on open: the listed files, from
  `https://cdn.jsdelivr.net/gh/<owner>/<repo>@<commit-sha>/<path>`. Nothing
  downloads until a learner opens that project. Pinning to a commit means
  tours can't drift from the code. If a file can't be fetched: "Couldn't
  load this project. Check your connection." with Retry.
- Project size: under 8 files and about 400 lines, standard library only
  (Python), no npm imports (TypeScript), schema + seed data + queries
  (SQL). A self-contained excerpt of a larger project is allowed; the
  project says so and links the original.
- Attribution on every project: licence, copyright holder, and a link to
  the original at the pinned commit.
- Driver file: a project may bundle one small file written for the tour
  (at most 20 lines, inside the project JSON, not fetched) when the
  original code prints nothing on its own, e.g. a few lines that call a
  library and print the results. The app labels it "Written for this
  tour" and it is covered by this repo's licence, not the project's.
- Chosen projects (owner, 2026-09-29): Python, norvig/pytudes
  `py/lis.py` + `py/lispytest.py`; TypeScript, developit/mitt `index.ts`
  with a driver file; SQL, Bmowville/sql-mini-challenges (2–3 challenge
  folders). Details and commits: `.superpowers/project-shortlist.md`.
- Project selection is its own plan step: an agent shortlists candidates
  (allowed licence, size limits, no third-party packages, deterministic
  output, readable idiomatic code) and the owner picks three before any
  tour is written. Starting candidates to verify: Peter Norvig's spelling
  corrector (`spell.py`, pytudes, MIT); `mitt` (TypeScript event emitter,
  MIT); the Chinook sample database scripts (MIT) or NU Knight Lab's SQL
  Murder Mystery (MIT, but ships as a database file, so it may not fit).
- Stop kinds: `read` (a file, a line range, an explanation), `predict`
  (read plus a quiz-shaped multiple-choice question with a "why" per
  choice), `run` (the learner predicts the output, then reveals the
  recorded output). Every stop carries offline notes (hints, learner
  questions) in the lesson section-help shape.
- Schema version 6; `docs/contract.md` gets a "Projects" section.
- Content is written by agents, gated by CI and a reviewer agent; the
  owner reviews one tour as a sample before the other two are written.

## Section 2: runs in D1

- A run stop shows the project's recorded output, labelled "Recorded run",
  after the learner's prediction (the lesson predict-then-reveal flow).
- CI fetches the pinned commit and runs the entry point with the runners
  the lesson snippet check already uses (`tool/snippets/output_runners.dart`:
  `python3`, Node 22 for TypeScript, `sqlite3`), and fails if the output
  doesn't match the recording.
- A run stop's data (entry file, expected output) is exactly what D2 needs
  to turn it into a live Run button, so D1 content won't need redoing.

## Section 3: the tour screen, the teacher and scoring

- Extra credit tab: project cards (title, language, summary, file count,
  licence, best score). The chosen language's project first.
- Project page: header with licence, copyright and "View the original";
  file list opening a read-only viewer with line numbers (lesson code font
  and card style); Start tour / Continue tour (position saved on the
  device, like the lesson resume point).
- Tour screen: one stop at a time, Back / Next, "Stop 3 of 8". The code is
  shown with the stop's lines highlighted and scrolled into view, then the
  explanation, then the stop's question (predict: choices then Right / Not
  quite with the why; run: prediction box, Reveal, recorded output).
- Ask the teacher opens the existing help sheet: the stop's offline notes,
  and "Ask your own question" with the learner's AI provider, grounded in
  the stop's explanation, the highlighted lines plus nearby code, the
  tour's stop list and the project's file list. Citations are
  `[[stop-id]]` chips that jump to that stop.
- Spoiler rule: before a predict stop is answered or a run stop revealed,
  the AI gets no choice explanations or output, plus a hint-only rule;
  the sheet shows only hints and the AI box (other notes hidden).

### Scores and the help budget

- Points: a predict stop answered right first time earns 3, minus 1 per
  help use on that stop, minimum 1; wrong earns 0. A run stop: after
  Reveal the learner marks "I got it" / "Not quite" (predictions are free
  text); "I got it" scores like a right answer. Read stops don't score.
  The tour screen shows the running score ("Score 11 / 18"); the end shows
  the final score and the best.
- Help budget, before answering only: 3 uses per tour, shared across
  unanswered stops. One use = one hint revealed or one question sent to
  the AI teacher. When spent, help on unanswered stops is locked with
  "Help refills in 7:42"; it refills 1 use per 10 minutes, up to 3, in
  real time. Stored on the device per tour.
- After a stop is answered or revealed, help on it is free and unlimited.
- Best score per project on the device; a retake starts a fresh score and
  full budget, and only a higher score replaces the best.
- Never a trap: a stuck learner can always answer, reveal or skip (skip
  scores 0).
- Progress page: a "Projects toured" line. Finishing a tour marks the
  project done.

## Section 4: code structure, CI and testing

- Content: `content/projects/<projectId>.json`, schemaVersion 6. Stop ids
  `<projectId>.<slug>`. Commit is a 40-character SHA. Licence is one of
  the four allowed identifiers.
- Domain (pure Dart): `Project`, `TourStop` with parsing and validation
  (the Library guide / teacher notes pattern); `TourScore`; `HelpBudget`
  (3 uses, 1 per 10 minutes, from a saved timestamp and an injected
  `Clock`).
- Data: a project repository (bundled projects; fetches files from
  jsDelivr at the pinned commit through the existing `createHttpClient()`;
  caches for the session; never throws); a tour progress service and
  repository (position, best score, budget state per project in
  `shared_preferences`).
- UI: Extra credit screen, project page and file viewer, tour screen with
  a tour view model (stops, score, budget, reveal state); the help sheet
  gains an optional budget gate.
- AI teacher: `buildTourGrounding(stop, project, fileText)` alongside the
  lesson grounding; the existing ask view model and panel are reused.
- Routes inside the Extra credit tab: `/extra-credit`,
  `/extra-credit/project/:projectId`, `/extra-credit/project/:projectId/tour`.
  The Extra credit "coming next" page is removed.
- CI: `dart run tool/verify_projects.dart` fetches each pinned commit,
  checks the licence file matches, checks stop files and line ranges and
  size limits, and runs each run stop with the existing runners. The
  contract test validates project JSON offline, as for teacher notes.
- Tests: unit (parsing and validation, scoring, help budget refill and cap
  with a fake clock, repository with `MockClient` for jsDelivr, tour
  grounding and its spoiler rule); view models (stepping, scoring, budget
  lock and refill, best score kept only when beaten, resume); widget flows
  (tab → project → tour, answer a predict stop, use a hint, budget lock and
  countdown, "couldn't load" and Retry); functional check of the web build
  fetching a real project from jsDelivr.

## D2: live sandbox, later

Kept as the agreed design for when D2 is built:

- A static `web/sandbox/sandbox.html` in a hidden
  `<iframe sandbox="allow-scripts">` (no `allow-same-origin`: opaque
  origin, no access to the app's storage or keys). It creates a Web Worker
  from a Blob; each run happens in the worker.
- CSP on the sandbox page allows connections only to `cdn.jsdelivr.net`.
- Flutter talks to it with `postMessage` (`{runId, language, files,
  entry}` → `{runId, status, stdout, stderr, durationMs}`), ignoring
  messages from anything else.
- One runner module, `web/sandbox/runner.js`, used by the browser and by
  CI in Node: Python via Pyodide (pinned), TypeScript via the TypeScript
  compiler with a tiny `require` over the project's own files, SQL via
  sql.js with `sqlite3`-style output.
- Runtimes load from pinned jsDelivr URLs on first Run, cached by the
  browser. Limits: 10 seconds per run (the worker is killed and replaced),
  64 KB of output, no stdin, one run at a time.
- Learner sees "Setting up Python (about 10 MB, first time only)…",
  "Running…" with Stop, and plain errors (download failed, time limit,
  program error). Offline, run stops fall back to the recorded output.
- If a paid tier ever exists, D2 is a natural premium feature; that needs
  accounts, payments and a backend first.

## Out of scope for D1

Free exploring of whole projects, editing and re-running, challenges,
more than three projects, other languages' projects, the live sandbox,
leaderboards, a paid tier.
