# CODEy, celebrations and the finish line

Status: approved design, 2026-09-30

Scope: the free app's reward loop. A robot mascot that teaches and
celebrates, a finish line with a progress bar and five badges, and a
certificate that will later link to the premium app (CodeMas AI, a separate
app with its own backend). The two new lessons per language get their own
spec.

## Decisions

| Question | Decision |
|---|---|
| Mascot | One robot, CODEy: a small monitor on a body, antenna on top |
| Faces | Idle: two blinking eyes over a blinking cursor. Happy: arc eyes, types `> nice`. Celebrating: hops, waves, types `> 🎉` (the popper drawn in code, not an emoji font), confetti |
| Where it appears | As the teacher (Ask the teacher, tutor sessions) and at celebrations |
| Finish line | In the chosen language: every lesson completed with its best quiz score at least 80%; plus every Extra credit tour with a best score at least half its maximum |
| Milestones | Five badges plus a progress bar |
| Reward | A certificate screen; a "Get CodeMas AI" button appears only when `premiumUrl` is set |
| Art | Drawn with `CustomPainter` and Flutter animation; no packages, no image assets |

## 1. CODEy

`lib/ui/core/ui/codey.dart`: `Codey({required CodeyMood mood, double size})`
with `enum CodeyMood { idle, happy, celebrating }`.

- Drawn by a `CustomPainter`: head (rounded rectangle, the theme's code
  background colour, dark outline), a dark screen, antenna with a bulb, body
  with a light. Face per mood:
  - idle: two cursor-block eyes that blink together about every 3 seconds
    (a quick squash), and an underscore cursor that blinks at 1 Hz;
  - happy: two arcs for eyes and the text `> nice` in the code font;
  - celebrating: `>` and a party popper drawn from shapes; the bot hops,
    one arm waves, confetti bursts above it.
- Colours come from `AppPalette` (code background, accent, muted), so it
  suits all four themes; screen and face colours meet WCAG AA contrast.
- Motion: one `AnimationController` per bot. When
  `MediaQuery.disableAnimationsOf(context)` is true the bot draws the still
  pose for its mood (eyes open, cursor shown, no hop or confetti).
- Semantics: an image labelled "CODEy" plus the mood ("CODEy, happy").

## 2. CODEy as the teacher

- Ask the teacher sheet: a small idle CODEy (about 40 px) in the header.
- Tutor session: a small CODEy beside the teacher's lines. After a
  correct choice it turns happy for about 1.5 seconds, then back to idle.
  Wrong answers keep it idle (no sad face).

## 3. Celebrations

`lib/ui/core/celebrations/`:

- `CelebrationOverlay.show(context, Celebration)`: an overlay entry (not a
  route, so navigation is untouched) with the celebrating CODEy, a title
  and confetti. It dismisses itself after about 2.5 seconds or on tap, and
  calls `SemanticsService.announce` with the title.
- A quick "happy" toast (CODEy happy plus a short line) for small wins.

Triggers:

| Event | Where it is detected | Celebration |
|---|---|---|
| Lesson completed (first time) | lesson / quiz flow where `Progress.markCompleted` happens | overlay, "Lesson complete!" |
| Quiz passed at 80% or more | quiz results | happy toast, "> nice" |
| Tutor session finished | tutor session end step | happy toast |
| Tour finished (first time) | tour end | overlay, "Tour complete!" |
| Badge newly earned | after any of the above, by comparing earned badges with the celebrated set | overlay, "Badge: <name>" (takes the place of the lesson or tour overlay when both happen at once) |

- Settings gets a "Celebrations" switch, on by default. Off: no overlays
  or toasts (the teacher's CODEy stays).
- Stored in shared_preferences under `settings.celebrations` (a bool).

## 4. Finish line, progress bar and badges

`lib/domain/models/finish_line.dart`, pure and built from data the app
already saves:

- `FinishLine.from({required ProgressReport report, required List<Project> projects, required Map<String, TourRecord> tours})`
  - lesson steps: each row of the report for the chosen language; a step
    is done when the lesson is completed and its best quiz score is at
    least 80% of its questions;
  - tour steps: each project; done when its record's best score is at
    least half of `maxScoreFor(project)`;
  - `stepsDone`, `stepCount`, `isFinished`.
- New lessons join automatically because the steps are counted from the
  lessons and projects that exist.
- Progress bar: on the Progress page and on the landing page ("4 of 9
  steps to the finish"). It shows only when a language is chosen.
- Badges, derived from the same data (`lib/domain/models/badge.dart`):

| Badge | Earned when |
|---|---|
| First lesson | any lesson step done |
| Halfway | at least half the lesson steps done |
| All lessons | every lesson step done |
| Tour guide | every tour step done |
| Finished | the finish line is reached |

- Badges show on Progress, earned ones lit and the rest dimmed with how to
  earn them.
- Celebrated badges are stored under `rewards.celebrated` (a JSON list of
  badge ids) so each celebrates once. Resetting progress clears it.

## 5. Certificate and invitation

- Route `/finished`: the celebrating CODEy, "You finished CodeMas in
  <language>", and the date the finish line was reached (the latest
  completion among its steps). Reached from the Finished celebration and
  from a "View certificate" button on Progress once finished.
- `content/app.json`: `{"schemaVersion": 1, "premiumUrl": null}`, read by a
  small `AppConfigRepository`. When `premiumUrl` is a valid https URL the
  certificate shows "Get CodeMas AI", opening it with the existing link
  launcher. Null or invalid: no button.

## 6. What does not change

- Lessons, quizzes, the teacher, tours and their saved data keep their
  formats. The finish line and badges only read them.
- No new packages and no network calls.
- Existing tests stay as they are; each new unit, view model and widget
  gets its own tests, including reduced motion and the Celebrations switch.

## Out of scope

Avatars, streaks, more badges, names on certificates, the premium app, its
final challenge and bot protection (they belong to the premium app's own
design), and the two new lessons per language.

## Amendments (from implementation planning, 2026-09-30)

- The Finished badge's overlay waits for the learner (View certificate or
  Close) instead of dismissing itself: a button that vanishes after 2.5
  seconds fails WCAG 2.2.1. Every other overlay dismisses itself.
- The certificate date is the latest lesson completion: tour records store
  no finish date, and their format does not change.
- Small-win toasts read "Quiz passed" and "Session finished" beside a happy
  CODEy typing `> nice`. A newly earned badge replaces a toast as well as a
  lesson or tour overlay.
