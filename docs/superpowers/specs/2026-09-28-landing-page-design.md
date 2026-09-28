# CodeMas: splash, landing page, recent lessons and progress

Status: approved design, 2026-09-28
Scope: follows Part A (app shell). The menu-transition jitter, Part B (more
languages and library content) and Part C (AI teacher) get their own
designs, in that order.

## Goal

Give the app a real front door. On launch the learner sees a short branded
splash, then a landing page that says what the app does and offers
shortcuts to continue, recent lessons, progress, resources and settings,
above the existing language grid. The app is renamed CodeMas.

## Decisions

| Question | Decision |
|---|---|
| App name | CodeMas, in every user-visible place. The Dart package id stays `reading_good_code` (renaming it only rewrites ~35 files of imports) |
| Landing vs today's home | One page at `/`: hero and shortcut tiles on top, today's language grid below |
| Splash | Branded, on every launch, shown at least 800 ms, then fades (~300 ms) into the router; a matching static splash in `web/index.html` |
| "Previous sessions" | A Recent list: the last 5 lessons opened, one entry per lesson, with where the learner stopped |
| Progress checker | Its own page, `/progress`, opened from a landing tile |
| Recent storage | The single stored resume point becomes a list of resume points (approach A); the first entry is the resume point |

## Rename

User-visible "Reading Good Code" becomes "CodeMas" in:

- `lib/main.dart` (`MaterialApp.title`), the home app bar, the splash.
- `web/index.html` (`<title>`, `apple-mobile-web-app-title`, description
  if it names the app) and `web/manifest.json` (`name` "CodeMas",
  `short_name` "CodeMas").
- `README.md` heading and prose that names the app.

Tests that assert the title are updated. Package imports are unchanged.

## Splash

- `SplashScreen` (in `lib/ui/splash/`) replaces the bare spinner that
  `main.dart` shows while `SessionViewModel` loads. Content: a `‹/›` mark,
  "CodeMas", and the tagline "Learn to read code the way reviewers do",
  on the themed background, with a small progress indicator.
- The app switches to the router only when the session has loaded **and**
  at least 800 ms have passed since launch (`minSplashDuration`, a named
  constant, overridable in tests). The switch fades over ~300 ms.
- The router is still built only after the session loads, and the splash
  `MaterialApp` still uses `builder:` rather than `home:`, so deep links
  and web reloads keep working.
- `web/index.html` shows a static splash (same mark, name and background
  colour `#23432F`) inside the body, removed once Flutter's first frame
  renders, so there is no white flash before the engine boots.

## Landing page (`/`)

Top to bottom, in one scrolling list:

1. **Hero.** The tagline "Learn to read code the way reviewers do." as the
   heading (the app bar already says CodeMas, so the page names it only
   once), followed by two or three sentences: see a bad and a good version
   of the same task, predict what it prints, check yourself with a quiz,
   across ten languages.
2. **Continue card.** Today's Resume card, unchanged in look, shown when a
   resume point places into a lesson.
3. **Shortcut tiles**, in a responsive grid (same column logic as the
   language grid):
   - **Recent**: "N recent lessons", opens `/recent`. Shown only when the
     list is non-empty.
   - **Progress**: "x of y lessons done", opens `/progress`. Shown only
     when at least one lesson has progress. "Has progress" and "x of y"
     count the lessons for the chosen language (all lessons when none is
     chosen), matching the Progress page's default filter.
   - **Resources**: opens `/resources`; before a language is chosen it
     scrolls to the language grid instead (Resources is behind the
     language gate).
   - **Settings**: opens `/settings`, reloading the landing on return as
     the gear does today.
4. **"What do you want to learn?"** The existing language grid, unchanged.

The app bar keeps the Settings gear.

## Recent lessons

### Storage

`SessionService` stores a JSON list of `ResumePoint`s under the key
`session.recent`: newest first, at most 5 (`maxRecentLessons`), one entry
per lesson.

`SessionRepository` becomes:

| Method | Behaviour |
|---|---|
| `getRecent()` | The list, newest first |
| `saveResumePoint(point)` | Removes any entry for `point.lessonId`, puts `point` first, trims to 5 |
| `removeRecent(lessonId)` | Drops one entry (a lesson or section that no longer exists) |
| `clearRecent()` | Empties the list; replaces `clearResumePoint()` (used by Settings reset) |

`getResumePoint()` is removed: its only caller, the home page, now reads
`getRecent()`.

Migration: while `session.recent` is absent, the old `session.resume` key
is read as a one-entry list, until the first write or clear removes it. A
corrupt old key reads as an error; the reader clears both keys and logs,
as today's resume point does.

### Placement

The rule in `HomeViewModel._findResume` (a section folded away for the
current language resumes at the nearest focused section before it, or the
first focused section) moves to a pure function in `lib/domain/`:

```dart
PlacedResume? placeResume(ResumePoint point, List<Lesson> lessons, CodeLanguage? focus)
```

It returns the lesson, the placed section id, `sectionNumber` and
`sectionCount`, or null when the lesson/section is gone (the caller then
calls `removeRecent`) or the lesson has no focused sections (kept, not
shown). The Continue card, the Recent page and Progress all use it.

### Recent page (`/recent`)

Outside the tab shell, like Settings, with a back button to `/`. Up to 5
rows: lesson title; "Section x of y", or "Done" when the lesson's progress
is completed; and a relative time ("Today", "Yesterday", else "Sep 25").
Tapping a row opens `Routes.lesson(id, sectionId: placed)`. Empty state:
"No recent lessons yet" with a button back to the language grid.

## Progress page (`/progress`)

Outside the tab shell, with a back button to `/`.

- Data: the lesson list, then `getProgress(id)` and `getQuiz(quizId)` for
  each lesson (all local; progress is keyed by lesson id, so no new
  repository method is needed). A progress record that can't be read is
  shown as no progress and logged; the rest still load. The best quiz
  score is a count of correct answers, so the quiz gives the question
  count.
- **Filter toggle:** "Your language" (default when a language is chosen)
  or "All languages" (the only option when none is chosen). "Your
  language" lists lessons that include the chosen language and counts
  only its focused sections; "All" counts every section.
- **Summary:** lessons done out of lessons listed; sections read out of
  sections listed; average of best quiz scores as a percentage, over
  lessons with at least one attempt ("No quizzes yet" otherwise).
- **Rows, one per lesson:** title, sections read x/y, best quiz score as
  score/questions (or "–"), attempts, and completed date if done. Tapping
  a row opens the lesson.

## Routing

- New `Routes.recent = '/recent'` and `Routes.progress = '/progress'`,
  top-level routes beside `/settings`.
- `languageGate` lets `/recent` and `/progress` through without a
  language. Opening a lesson from them still goes via `/learn`, which the
  gate sends to `/` when no language is chosen.

## Error handling

Each new screen loads through the existing `Command` + `LoadStateView`
pattern with Retry. Storage write failures are logged, not shown, as
today. No new network access.

## Testing

TDD throughout, using the existing fakes in `test/testing/`.

- **Unit:** `SessionService` list upsert, de-duplication by lesson, cap of
  5, migration from `session.resume`, corrupt list; `placeResume` (moved
  cases from the home tests: folded section, missing lesson, missing
  section, no focused sections); an unreadable progress record shown as
  empty (Progress view model); relative-date formatting.
- **View models:** Home (tiles shown only with data, counts), Recent
  (placement, stale entry removed), Progress (summary maths, filter,
  All-only without a language).
- **Widgets/flow:** splash holds at least `minSplashDuration` then shows
  the landing; a deep link still lands on its target after the splash;
  the gate lets `/recent` and `/progress` through; "CodeMas" appears as
  the title.
- **Functional check** before push: 390 px and 1280 px, four themes, no
  console errors.

## Out of scope

- The menu-transition jitter (next, via systematic debugging).
- Renaming the Dart package.
- Parts B, C and D.
