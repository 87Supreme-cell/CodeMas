# CODEy, celebrations and the finish line Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the free app a reward loop: CODEy, a robot mascot drawn in code, sits with the teacher and celebrates; a finish line (every lesson in the chosen language passed at 80% or more, plus every Extra credit tour at half its points or more) shows as a progress bar with five badges; reaching it opens a certificate that can later invite learners to CodeMas AI.

**Architecture:** The finish line and badges are pure domain models (`FinishLine`, `RewardBadge`) counted from data the app already saves (`ProgressReport`, `Project`, `TourRecord`); nothing about them is stored except which badges were already celebrated (`rewards.celebrated`) and the Celebrations switch (`settings.celebrations`), both behind a new `RewardsRepository`. `content/app.json` is read by a small `AppConfigRepository`. `Codey` is a `StatefulWidget` with one `AnimationController` and a `CustomPainter`. An app-wide `CelebrationsViewModel` (next to `ThemeViewModel`) implements a small `CelebrationSink` interface: the quiz, tutor session and tour view models tell it what just happened, it compares earned badges with the celebrated set, decides which one celebration to show (a badge supersedes a lesson or tour overlay; the switch can turn everything off) and hands it to a `CelebrationHost` around the tab shell, which shows it with `CelebrationOverlay.show` as an overlay entry and announces it. The Progress page, the landing page and a new `/finished` certificate route read the finish line through one shared loader.

**Tech Stack:** Flutter 3.47.5 (web), Dart 3.5 language level, go_router 14, provider, shared_preferences, url_launcher (through the existing `LinkLauncher`), flutter_test. No new packages.

**Spec:** docs/superpowers/specs/2026-09-30-codey-rewards-design.md

## Global Constraints

- The mascot is named CODEy (the owner's change to the approved spec): user-facing and semantics name `CODEy`; Dart widget `Codey` in `lib/ui/core/ui/codey.dart`, `enum CodeyMood { idle, happy, celebrating }`, private painter `_CodeyPainter`; tests in `test/ui/core/codey_test.dart`.
- No new packages, no image assets, no emoji fonts: CODEy and the party popper are drawn with `CustomPainter` and shapes.
- No network calls: everything reads bundled content and `shared_preferences`.
- Reduced motion: when `MediaQuery.disableAnimationsOf(context)` is true, CODEy draws the still pose for its mood (eyes open, cursor shown, no hop, no wave, no confetti) and starts no timers.
- WCAG AA: CODEy's face on its screen reaches 4.5:1 in all four themes; its shape (shell or outline) reaches 3:1 against the page; celebration cards are solid `bgMid`, not glass.
- Lesson step done: lesson completed and best quiz score `>= passMarkFor(questionCount)` (80%, rounded up). Tour step done: tour finished at least once and `bestScore * 2 >= maxScoreFor(project)` (half the maximum).
- Storage keys: `settings.celebrations` (bool, missing means on) and `rewards.celebrated` (a sorted JSON list of badge ids). Reset progress clears `rewards.celebrated` and keeps `settings.celebrations`.
- `content/app.json` is exactly `{"schemaVersion": 1, "premiumUrl": null}` for now; `premiumUrl` is `null` or an absolute `https` URL with a host; its `schemaVersion` is its own, separate from the content versions 1 to 6.
- Badge ids, in order: `first-lesson`, `halfway`, `all-lessons`, `tour-guide`, `finished`; titles `First lesson`, `Halfway`, `All lessons`, `Tour guide`, `Finished`.
- Copy, exactly: `> nice` (typed on CODEy's screen when happy), `Lesson complete!`, `Tour complete!`, `Badge: <title>` (e.g. `Badge: Halfway`), `Quiz passed`, `Session finished`, `View certificate`, `Close`, `You finished CodeMas in <language>` (e.g. `You finished CodeMas in Dart`), `Finished on 30 September 2026`, `Get CodeMas AI`, `<done> of <count> steps to the finish` (e.g. `4 of 9 steps to the finish`), `Celebrations`, `Badges`, `Not at the finish line yet`, `See your progress`. Semantics labels `CODEy, idle`, `CODEy, happy`, `CODEy, celebrating`.
- Timings: idle eyes blink every 3 s (a 160 ms squash); idle cursor flips every 500 ms (1 Hz); a celebration plays once for 2.4 s, then rests; the tutor's CODEy stays happy 1.5 s after a right answer; an overlay dismisses itself after 2.5 s and a toast after 2 s, except the Finished badge's overlay, which waits for the learner.
- Existing tests stay exactly as they are: no existing test file is edited. New tests go in new files. `test/testing/` helpers may grow (new optional `testApp` parameters, a new `reward_fakes.dart`), with defaults that keep every existing test's behaviour: `testApp` starts with Celebrations off.
- Constructors of existing view models only gain optional parameters, so every existing call site and test still compiles.
- Layering (`test/architecture/layering_test.dart`): widgets never import repositories; nothing under `lib/ui` imports `lib/data/services`; `lib/domain` imports nothing from `data` or `ui`. Repositories and services return `Result` (`Ok` / `Error`); they never throw. `Result.error` takes an `Exception`.
- Dart language 3.5 (`sdk: ^3.5.0`): no null-aware collection elements, no dot shorthands. Flutter 3.47: no deprecated APIs (`withOpacity`, `SemanticsService.announce`; use `Color.withValues` and `SemanticsService.sendAnnouncement`); `flutter analyze` must print `No issues found!` (infos count).
- Flutter and Dart commands (`flutter test`, `flutter analyze`, `dart format`, `flutter run`, `flutter build`) must run with the Claude Bash sandbox disabled: they write to `/opt/homebrew/share/flutter/bin/cache`.
- `dart format` only the files you touch. Source files under 800 lines, functions under ~50 lines. Immutable models; view models are the only mutable state; test fakes may hold mutable fields.
- Commit messages: `<type>: <description>` (feat, fix, refactor, docs, test, chore). Branch: `feat/codebot-rewards` (already checked out).
- Widget tests: before tapping something found by scrolling, `await tester.ensureVisible(finder); await tester.pumpAndSettle();`. A celebrating CODEy animates for 2.4 s, so `pumpAndSettle` still settles; to look at an overlay before it dismisses itself, use `pump` with a duration.

## File map

| File | Responsibility |
|---|---|
| `lib/domain/models/quiz.dart` | `passMarkFor(int questionCount)`, used by `Quiz.passMark` and the finish line |
| `lib/domain/models/finish_line.dart` (new) | `FinishStepKind`, `FinishStep`, `FinishLine.from`, `isLessonStepDone`, `isTourStepDone` |
| `lib/domain/models/badge.dart` (new) | `enum RewardBadge` (id, title, how to earn, `isEarnedBy`), `earnedBadges` |
| `lib/domain/models/app_config.dart` (new) | `AppConfig`, `appConfigSchemaVersion`, `isHttpsUrl` |
| `lib/data/services/rewards_service.dart` (new) | `settings.celebrations` and `rewards.celebrated` in `shared_preferences` |
| `lib/data/repositories/rewards/rewards_repository.dart` (+ `_local`) (new) | the switch and the celebrated badge ids |
| `lib/data/services/content_service.dart` | `appConfigPath`, `loadAppConfig()` |
| `lib/data/repositories/app_config/app_config_repository.dart` (+ `_local`) (new) | the bundled app config, `AppConfig.none` when unreadable |
| `lib/config/dependencies.dart` | provides the new services and repositories, and `CelebrationsViewModel` in `appViewModels` |
| `content/app.json` (new), `pubspec.yaml` | the app config asset |
| `lib/ui/core/ui/codey.dart` (new) | `CodeyMood`, `Codey`, `CodeyPose`, `codeyPoseOf`, `_CodeyPainter`, `CodeyColors`, `contrastRatio` |
| `lib/ui/teacher/widgets/help_sheet.dart` | an idle 40 px CODEy in the sheet header |
| `lib/ui/teacher/view_models/tutor_session_viewmodel.dart`, `widgets/tutor_session_screen.dart` | `correctAnswers`; a CODEy beside the newest teacher line, happy 1.5 s after a right answer; the finished toast |
| `lib/ui/core/lesson_progress.dart` | `loadQuestionCounts` |
| `lib/ui/core/finish_line_loader.dart` (new) | `loadFinishLine` from the four repositories |
| `lib/ui/core/celebrations/celebration.dart` (new) | `RewardEvent`, `CelebrationStyle`, `Celebration`, `decideCelebration`, `CelebrationSink` |
| `lib/ui/core/view_models/celebrations_viewmodel.dart` (new) | the switch, badge comparison, the pending celebration |
| `lib/ui/core/celebrations/celebration_overlay.dart` (new) | `CelebrationOverlay.show`, `CelebrationHandle`, the overlay card and the toast |
| `lib/ui/core/celebrations/celebration_host.dart` (new) | shows what the view model hands over, around the tab shell |
| `lib/ui/quiz/view_models/quiz_viewmodel.dart`, `lib/ui/extra_credit/view_models/tour_viewmodel.dart` | tell the sink: lesson completed, quiz passed, tour completed |
| `lib/ui/core/ui/finish_line_bar.dart` (new) | the `<done> of <count> steps to the finish` bar |
| `lib/ui/progress/view_models/progress_viewmodel.dart`, `widgets/progress_screen.dart`, `widgets/badge_grid.dart` (new) | bar, badges, View certificate |
| `lib/ui/home/view_models/home_viewmodel.dart`, `widgets/home_screen.dart` | the landing page's bar |
| `lib/utils/long_date.dart` (new) | `longDate` (`30 September 2026`) |
| `lib/ui/certificate/view_models/certificate_viewmodel.dart`, `widgets/certificate_screen.dart` (new) | the certificate and Get CodeMas AI |
| `lib/routing/routes.dart`, `lib/routing/router.dart` | `Routes.finished`, the `/finished` route, the host around the shell, new view model arguments |
| `lib/ui/settings/view_models/settings_viewmodel.dart`, `widgets/settings_screen.dart` | reset clears celebrated badges; the Celebrations switch |
| `test/testing/reward_fakes.dart` (new), `test/testing/app.dart` | `FakeRewardsRepository`, `FakeAppConfigRepository`, `FakeCelebrationSink`; `testApp(rewards:, appConfig:)` |
| `docs/contract.md`, `README.md` | "App config" and "Rewards" sections; the feature |

---

### Task 1: The finish line and the badges

**Files:**
- Modify: `lib/domain/models/quiz.dart`
- Create: `lib/domain/models/finish_line.dart`, `lib/domain/models/badge.dart`
- Test: `test/domain/models/finish_line_test.dart`, `test/domain/models/badge_test.dart`

**Interfaces:**
- Consumes: `LessonProgressRow`, `ProgressReport` (`progress_report.dart`); `Project` (`project.dart`); `TourRecord` (`isFinished`, `bestScore`) (`tour_record.dart`); `maxScoreFor(Project)` (`tour_score.dart`); `sampleProject`, `sampleProjectVariant({required String id})` (`test/testing/project_fixture.dart`, 9 points).
- Produces:
  - `int passMarkFor(int questionCount)` in `quiz.dart`; `Quiz.passMark` returns `passMarkFor(questions.length)`.
  - `enum FinishStepKind { lesson, tour }`
  - `class FinishStep { const FinishStep({required FinishStepKind kind, required String id, required String title, required bool isDone, DateTime? completedAt}); }`
  - `bool isLessonStepDone(LessonProgressRow row)`, `bool isTourStepDone(Project project, TourRecord? record)`
  - `class FinishLine { const FinishLine(List<FinishStep> steps); factory FinishLine.from({required ProgressReport report, required List<Project> projects, required Map<String, TourRecord> tours}); List<FinishStep> steps; List<FinishStep> get lessonSteps; List<FinishStep> get tourSteps; int get stepCount; int get stepsDone; bool get isFinished; DateTime? get finishedAt; }`
  - `enum RewardBadge { firstLesson, halfway, allLessons, tourGuide, finished; String id; String title; String howToEarn; bool isEarnedBy(FinishLine line); static RewardBadge? byId(String id); }`
  - `List<RewardBadge> earnedBadges(FinishLine line)` (in `RewardBadge.values` order)

- [ ] **Step 1: Write the failing finish line test**

`test/domain/models/finish_line_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/finish_line.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress_report.dart';
import 'package:reading_good_code/domain/models/quiz.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';

import '../../testing/project_fixture.dart';

final _monday = DateTime.utc(2026, 9, 28, 12);
final _tuesday = DateTime.utc(2026, 9, 29, 12);

LessonProgressRow _row(
  String id, {
  DateTime? completedAt,
  int? best,
  int questions = 5,
}) =>
    LessonProgressRow(
      lesson: Lesson(
        id: id,
        order: 1,
        title: 'Lesson $id',
        summary: 'A lesson.',
        quizId: id,
        sections: const [],
      ),
      sectionsRead: 0,
      sectionCount: 0,
      bestScore: best,
      questionCount: questions,
      attempts: best == null ? 0 : 1,
      completedAt: completedAt,
    );

TourRecord _toured(int best) =>
    const TourRecord(projectId: 'sample-project').finished(best);

void main() {
  test('passMarkFor is 80% of the questions, rounded up', () {
    expect(passMarkFor(5), 4);
    expect(passMarkFor(4), 4);
    expect(passMarkFor(2), 2);
    expect(passMarkFor(0), 0);
  });

  test('a lesson step is done once completed with 80% or more', () {
    expect(isLessonStepDone(_row('a', completedAt: _monday, best: 4)), isTrue);
    expect(isLessonStepDone(_row('b', completedAt: _monday, best: 3)), isFalse);
    expect(isLessonStepDone(_row('c', best: 5)), isFalse);
  });

  test('a tour step is done once finished at half the points or more', () {
    // The fixture project has three scored stops: 9 points.
    expect(isTourStepDone(sampleProject, _toured(5)), isTrue);
    expect(isTourStepDone(sampleProject, _toured(4)), isFalse);
    expect(
      isTourStepDone(
        sampleProject,
        const TourRecord(projectId: 'sample-project', attempt: TourAttempt()),
      ),
      isFalse,
    );
    expect(isTourStepDone(sampleProject, null), isFalse);
  });

  test('counts the lessons in the report, then every project', () {
    final line = FinishLine.from(
      report: ProgressReport([
        _row('a', completedAt: _monday, best: 5),
        _row('b'),
      ]),
      projects: [sampleProject, sampleProjectVariant(id: 'other-project')],
      tours: {'sample-project': _toured(5)},
    );

    expect(line.steps.map((s) => s.id),
        ['a', 'b', 'sample-project', 'other-project']);
    expect(line.lessonSteps.map((s) => s.isDone), [true, false]);
    expect(line.tourSteps.map((s) => s.isDone), [true, false]);
    expect(line.stepsDone, 2);
    expect(line.stepCount, 4);
    expect(line.isFinished, isFalse);
    expect(line.finishedAt, isNull);
  });

  test('finished when every step is done, on the latest lesson completion',
      () {
    final line = FinishLine.from(
      report: ProgressReport([
        _row('a', completedAt: _tuesday, best: 4),
        _row('b', completedAt: _monday, best: 5),
      ]),
      projects: [sampleProject],
      tours: {'sample-project': _toured(9)},
    );

    expect(line.isFinished, isTrue);
    expect(line.finishedAt, _tuesday);
  });

  test('with no steps there is nothing to finish', () {
    final line = FinishLine.from(
      report: const ProgressReport([]),
      projects: const [],
      tours: const {},
    );

    expect(line.stepCount, 0);
    expect(line.isFinished, isFalse);
    expect(line.finishedAt, isNull);
  });
}
```

- [ ] **Step 2: Write the failing badge test**

`test/domain/models/badge_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/badge.dart';
import 'package:reading_good_code/domain/models/finish_line.dart';

FinishLine _line({
  required int lessonsDone,
  required int lessons,
  int toursDone = 0,
  int tours = 0,
}) =>
    FinishLine([
      for (var i = 0; i < lessons; i++)
        FinishStep(
          kind: FinishStepKind.lesson,
          id: 'lesson-$i',
          title: 'Lesson $i',
          isDone: i < lessonsDone,
        ),
      for (var i = 0; i < tours; i++)
        FinishStep(
          kind: FinishStepKind.tour,
          id: 'tour-$i',
          title: 'Tour $i',
          isDone: i < toursDone,
        ),
    ]);

void main() {
  test('five badges, in order, with their ids and titles', () {
    expect(RewardBadge.values.map((b) => b.id), [
      'first-lesson',
      'halfway',
      'all-lessons',
      'tour-guide',
      'finished',
    ]);
    expect(RewardBadge.values.map((b) => b.title), [
      'First lesson',
      'Halfway',
      'All lessons',
      'Tour guide',
      'Finished',
    ]);
    expect(RewardBadge.values.every((b) => b.howToEarn.isNotEmpty), isTrue);
    expect(RewardBadge.byId('halfway'), RewardBadge.halfway);
    expect(RewardBadge.byId('nope'), isNull);
  });

  test('nothing is earned at the start', () {
    expect(earnedBadges(_line(lessonsDone: 0, lessons: 4, tours: 2)), isEmpty);
  });

  test('First lesson, then Halfway at half the lessons', () {
    expect(earnedBadges(_line(lessonsDone: 1, lessons: 4, tours: 2)),
        [RewardBadge.firstLesson]);
    expect(earnedBadges(_line(lessonsDone: 1, lessons: 3)),
        [RewardBadge.firstLesson]);
    expect(earnedBadges(_line(lessonsDone: 2, lessons: 4, tours: 2)),
        [RewardBadge.firstLesson, RewardBadge.halfway]);
  });

  test('All lessons does not need the tours', () {
    expect(earnedBadges(_line(lessonsDone: 4, lessons: 4, tours: 2)), [
      RewardBadge.firstLesson,
      RewardBadge.halfway,
      RewardBadge.allLessons,
    ]);
  });

  test('Tour guide needs every tour, and no lesson', () {
    expect(
      earnedBadges(_line(lessonsDone: 0, lessons: 4, toursDone: 2, tours: 2)),
      [RewardBadge.tourGuide],
    );
    expect(
      earnedBadges(_line(lessonsDone: 0, lessons: 4, toursDone: 1, tours: 2)),
      isEmpty,
    );
  });

  test('Finished at the finish line, with every other badge', () {
    expect(
      earnedBadges(_line(lessonsDone: 4, lessons: 4, toursDone: 2, tours: 2)),
      RewardBadge.values,
    );
  });
}
```

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/domain/models/finish_line_test.dart test/domain/models/badge_test.dart`
Expected: FAIL, compilation errors: `finish_line.dart` and `badge.dart` don't exist, `passMarkFor` isn't defined.

- [ ] **Step 4: Share the pass mark**

`lib/domain/models/quiz.dart`, right after `const double _passFraction = 0.8;`:

```dart
/// Correct answers needed to pass a quiz of [questionCount] questions: 80%,
/// rounded up.
int passMarkFor(int questionCount) => (questionCount * _passFraction).ceil();
```

and replace the body of `passMark` in `class Quiz`:

```dart
  /// Correct answers needed to pass: 80% of the questions, rounded up.
  int get passMark => passMarkFor(questions.length);
```

- [ ] **Step 5: Write the finish line**

`lib/domain/models/finish_line.dart`:

```dart
import 'package:flutter/foundation.dart';

import 'progress_report.dart';
import 'project.dart';
import 'quiz.dart';
import 'tour_record.dart';
import 'tour_score.dart';

enum FinishStepKind { lesson, tour }

/// One step to the finish line: a lesson in the chosen language, or an
/// Extra credit tour.
@immutable
class FinishStep {
  const FinishStep({
    required this.kind,
    required this.id,
    required this.title,
    required this.isDone,
    this.completedAt,
  });

  final FinishStepKind kind;

  /// The lesson id or the project id.
  final String id;
  final String title;
  final bool isDone;

  /// When the lesson was completed. Tours save no date, so a tour step
  /// always has none.
  final DateTime? completedAt;
}

/// Completed, with a best quiz score of at least 80% of the questions.
bool isLessonStepDone(LessonProgressRow row) =>
    row.isCompleted && (row.bestScore ?? 0) >= passMarkFor(row.questionCount);

/// Finished at least once, with a best score of at least half the maximum.
bool isTourStepDone(Project project, TourRecord? record) =>
    record != null &&
    record.isFinished &&
    (record.bestScore ?? 0) * 2 >= maxScoreFor(project);

/// Every step to the end of CodeMas in one language: its lessons, then every
/// project's tour. Counted from saved progress each time, never stored, so
/// new lessons and projects join by themselves.
@immutable
class FinishLine {
  const FinishLine(this.steps);

  /// [report] holds the chosen language's lessons; [tours] is keyed by
  /// project id, and a project missing from it hasn't been toured.
  factory FinishLine.from({
    required ProgressReport report,
    required List<Project> projects,
    required Map<String, TourRecord> tours,
  }) =>
      FinishLine(List.unmodifiable([
        for (final row in report.rows)
          FinishStep(
            kind: FinishStepKind.lesson,
            id: row.lesson.id,
            title: row.lesson.title,
            isDone: isLessonStepDone(row),
            completedAt: row.completedAt,
          ),
        for (final project in projects)
          FinishStep(
            kind: FinishStepKind.tour,
            id: project.id,
            title: project.title,
            isDone: isTourStepDone(project, tours[project.id]),
          ),
      ]));

  final List<FinishStep> steps;

  List<FinishStep> get lessonSteps => _ofKind(FinishStepKind.lesson);
  List<FinishStep> get tourSteps => _ofKind(FinishStepKind.tour);

  int get stepCount => steps.length;
  int get stepsDone => steps.where((step) => step.isDone).length;

  bool get isFinished => steps.isNotEmpty && stepsDone == stepCount;

  /// When the finish line was reached: the latest completion among its
  /// steps. Only lessons save a date, so this is the latest lesson
  /// completion. Null until finished.
  DateTime? get finishedAt {
    if (!isFinished) return null;
    DateTime? latest;
    for (final step in steps) {
      final at = step.completedAt;
      if (at != null && (latest == null || at.isAfter(latest))) latest = at;
    }
    return latest;
  }

  List<FinishStep> _ofKind(FinishStepKind kind) =>
      List.unmodifiable(steps.where((step) => step.kind == kind));
}
```

- [ ] **Step 6: Write the badges**

`lib/domain/models/badge.dart` (named `RewardBadge`, because Material already has a `Badge` widget):

```dart
import 'finish_line.dart';

/// The five milestones on the way to the finish line, lowest first.
enum RewardBadge {
  firstLesson(
    'first-lesson',
    'First lesson',
    'Finish any lesson with 80% or more on its quiz.',
  ),
  halfway(
    'halfway',
    'Halfway',
    'Finish half the lessons with 80% or more on their quizzes.',
  ),
  allLessons(
    'all-lessons',
    'All lessons',
    'Finish every lesson with 80% or more on its quiz.',
  ),
  tourGuide(
    'tour-guide',
    'Tour guide',
    'Score at least half the points on every Extra credit tour.',
  ),
  finished(
    'finished',
    'Finished',
    'Reach the finish line: every lesson and every tour.',
  );

  const RewardBadge(this.id, this.title, this.howToEarn);

  /// Stored in `rewards.celebrated`; never change one.
  final String id;
  final String title;
  final String howToEarn;

  bool isEarnedBy(FinishLine line) {
    final lessons = line.lessonSteps;
    final lessonsDone = lessons.where((step) => step.isDone).length;
    final tours = line.tourSteps;
    return switch (this) {
      RewardBadge.firstLesson => lessonsDone >= 1,
      RewardBadge.halfway =>
        lessonsDone >= 1 && lessonsDone * 2 >= lessons.length,
      RewardBadge.allLessons =>
        lessons.isNotEmpty && lessonsDone == lessons.length,
      RewardBadge.tourGuide =>
        tours.isNotEmpty && tours.every((step) => step.isDone),
      RewardBadge.finished => line.isFinished,
    };
  }

  static RewardBadge? byId(String id) {
    for (final badge in values) {
      if (badge.id == id) return badge;
    }
    return null;
  }
}

/// The badges [line] has earned, lowest first.
List<RewardBadge> earnedBadges(FinishLine line) =>
    List.unmodifiable(RewardBadge.values.where((b) => b.isEarnedBy(line)));
```

- [ ] **Step 7: Run the tests to see them pass**

Run: `dart format lib/domain/models/quiz.dart lib/domain/models/finish_line.dart lib/domain/models/badge.dart test/domain/models/finish_line_test.dart test/domain/models/badge_test.dart && flutter test test/domain test/architecture && flutter analyze`
Expected: all pass (including the existing `quiz_test.dart`); `No issues found!`

- [ ] **Step 8: Commit**

```bash
git add lib/domain/models/quiz.dart lib/domain/models/finish_line.dart lib/domain/models/badge.dart test/domain/models/finish_line_test.dart test/domain/models/badge_test.dart
git commit -m "feat: count the finish line and five badges from saved progress"
```

---

### Task 2: Rewards on the device

**Files:**
- Create: `lib/data/services/rewards_service.dart`, `lib/data/repositories/rewards/rewards_repository.dart`, `lib/data/repositories/rewards/rewards_repository_local.dart`, `test/testing/reward_fakes.dart`
- Modify: `lib/config/dependencies.dart`, `lib/ui/settings/view_models/settings_viewmodel.dart`, `lib/routing/router.dart`, `test/testing/app.dart`
- Test: `test/data/repositories/rewards_repository_test.dart`, `test/ui/settings/settings_reset_rewards_test.dart`

**Interfaces:**
- Consumes: `SharedPreferences`; `Result` (`lib/utils/result.dart`); `SettingsViewModel`'s existing constructor.
- Produces:
  - `const String celebrationsKey = 'settings.celebrations'; const String celebratedKey = 'rewards.celebrated';`
  - `class RewardsService { RewardsService(SharedPreferences prefs); bool readCelebrations(); Future<Result<void>> writeCelebrations(bool on); Result<Set<String>> readCelebrated(); Future<Result<void>> writeCelebrated(Set<String> badgeIds); Future<Result<void>> clearCelebrated(); }`
  - `abstract class RewardsRepository { Future<Result<bool>> celebrationsOn(); Future<Result<void>> setCelebrationsOn(bool on); Future<Result<Set<String>>> celebratedBadgeIds(); Future<Result<void>> markCelebrated(Set<String> badgeIds); Future<Result<void>> resetCelebrated(); }`
  - `class RewardsRepositoryLocal implements RewardsRepository { RewardsRepositoryLocal({required RewardsService service}); }`
  - `SettingsViewModel({..., RewardsRepository? rewardsRepository})` (new optional parameter)
  - `test/testing/reward_fakes.dart`: `class FakeRewardsRepository implements RewardsRepository { FakeRewardsRepository({bool isOn = true, Set<String>? celebrated}); bool isOn; final Set<String> celebrated; bool failSaves; int resets; }`
  - `testApp({..., FakeRewardsRepository? rewards})`, defaulting to `FakeRewardsRepository(isOn: false)`

- [ ] **Step 1: Write the failing repository test**

`test/data/repositories/rewards_repository_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/repositories/rewards/rewards_repository_local.dart';
import 'package:reading_good_code/data/services/rewards_service.dart';
import 'package:reading_good_code/utils/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(RewardsRepositoryLocal, SharedPreferences)> _repositoryWith(
  Map<String, Object> values,
) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  return (RewardsRepositoryLocal(service: RewardsService(prefs)), prefs);
}

T _value<T>(Result<T> result) => (result as Ok<T>).value;

void main() {
  test('celebrations are on until switched off', () async {
    final (repository, prefs) = await _repositoryWith({});

    expect(_value(await repository.celebrationsOn()), isTrue);

    await repository.setCelebrationsOn(false);

    expect(_value(await repository.celebrationsOn()), isFalse);
    expect(prefs.getBool('settings.celebrations'), isFalse);
  });

  test('a stored switch that is not a bool reads as on', () async {
    final (repository, _) =
        await _repositoryWith({'settings.celebrations': 'off'});

    expect(_value(await repository.celebrationsOn()), isTrue);
  });

  test('no badge is celebrated at first', () async {
    final (repository, _) = await _repositoryWith({});

    expect(_value(await repository.celebratedBadgeIds()), <String>{});
  });

  test('saves each celebrated badge once, as a sorted JSON list', () async {
    final (repository, prefs) = await _repositoryWith({});

    await repository.markCelebrated({'halfway'});
    await repository.markCelebrated({'first-lesson', 'halfway'});

    expect(_value(await repository.celebratedBadgeIds()),
        {'first-lesson', 'halfway'});
    expect(prefs.getString('rewards.celebrated'), '["first-lesson","halfway"]');
  });

  test('an unreadable list reads as none, and the next save replaces it',
      () async {
    final (repository, _) =
        await _repositoryWith({'rewards.celebrated': 'not json'});

    expect(_value(await repository.celebratedBadgeIds()), <String>{});

    await repository.markCelebrated({'finished'});

    expect(_value(await repository.celebratedBadgeIds()), {'finished'});
  });

  test('resetCelebrated forgets the badges and keeps the switch', () async {
    final (repository, prefs) = await _repositoryWith({
      'settings.celebrations': false,
      'rewards.celebrated': '["halfway"]',
    });

    final result = await repository.resetCelebrated();

    expect(result, isA<Ok<void>>());
    expect(_value(await repository.celebratedBadgeIds()), <String>{});
    expect(prefs.getBool('settings.celebrations'), isFalse);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/data/repositories/rewards_repository_test.dart`
Expected: FAIL, the rewards files don't exist.

- [ ] **Step 3: Write the service**

`lib/data/services/rewards_service.dart`:

```dart
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/result.dart';

const String celebrationsKey = 'settings.celebrations';
const String celebratedKey = 'rewards.celebrated';

/// Stores the Celebrations switch and the ids of the badges already
/// celebrated, via shared_preferences. Like lesson progress, it holds no
/// personal data, so it is stored unencrypted.
class RewardsService {
  RewardsService(this._prefs);

  final SharedPreferences _prefs;

  /// On unless switched off; a stored value of another type reads as on.
  bool readCelebrations() {
    final value = _prefs.get(celebrationsKey);
    return value is bool ? value : true;
  }

  Future<Result<void>> writeCelebrations(bool on) async =>
      await _prefs.setBool(celebrationsKey, on)
          ? const Result.ok(null)
          : Result.error(Exception('Could not save the Celebrations setting'));

  Result<Set<String>> readCelebrated() {
    final raw = _prefs.getString(celebratedKey);
    if (raw == null) return Result.ok(Set.unmodifiable(<String>{}));
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<Object?> || decoded.any((id) => id is! String)) {
        throw const FormatException(
          'Stored celebrated badges are not a JSON list of badge ids',
        );
      }
      return Result.ok(Set.unmodifiable(decoded.cast<String>()));
    } on FormatException catch (e) {
      return Result.error(e);
    }
  }

  /// Replaces the stored set with [badgeIds], sorted so the value is stable.
  Future<Result<void>> writeCelebrated(Set<String> badgeIds) async {
    final saved = await _prefs.setString(
      celebratedKey,
      jsonEncode([...badgeIds]..sort()),
    );
    return saved
        ? const Result.ok(null)
        : Result.error(Exception('Could not save the celebrated badges'));
  }

  /// Removes the celebrated badges, and nothing else.
  Future<Result<void>> clearCelebrated() async =>
      await _prefs.remove(celebratedKey)
          ? const Result.ok(null)
          : Result.error(Exception('Could not reset the celebrated badges'));
}
```

- [ ] **Step 4: Write the repository**

`lib/data/repositories/rewards/rewards_repository.dart`:

```dart
import '../../../utils/result.dart';

/// The single source of truth for the Celebrations switch and which badges
/// have already been celebrated. The badges themselves are never stored:
/// they are counted from progress each time.
abstract class RewardsRepository {
  /// Whether celebrations show; on until the learner switches them off.
  Future<Result<bool>> celebrationsOn();

  Future<Result<void>> setCelebrationsOn(bool on);

  /// Ids of the badges already celebrated; none when the saved list can't
  /// be read (the next save replaces it).
  Future<Result<Set<String>>> celebratedBadgeIds();

  /// Adds [badgeIds] to the celebrated set.
  Future<Result<void>> markCelebrated(Set<String> badgeIds);

  /// Forgets every celebrated badge; the switch stays.
  Future<Result<void>> resetCelebrated();
}
```

`lib/data/repositories/rewards/rewards_repository_local.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../../utils/result.dart';
import '../../services/rewards_service.dart';
import 'rewards_repository.dart';

class RewardsRepositoryLocal implements RewardsRepository {
  RewardsRepositoryLocal({required RewardsService service})
      : _service = service;

  final RewardsService _service;

  @override
  Future<Result<bool>> celebrationsOn() async =>
      Result.ok(_service.readCelebrations());

  @override
  Future<Result<void>> setCelebrationsOn(bool on) =>
      _service.writeCelebrations(on);

  @override
  Future<Result<Set<String>>> celebratedBadgeIds() async {
    switch (_service.readCelebrated()) {
      case Ok(:final value):
        return Result.ok(value);
      case Error(:final error):
        debugPrint('Unreadable celebrated badges, starting fresh: $error');
        return Result.ok(Set.unmodifiable(<String>{}));
    }
  }

  /// An unreadable stored set is replaced rather than kept failing.
  @override
  Future<Result<void>> markCelebrated(Set<String> badgeIds) async {
    final current = switch (_service.readCelebrated()) {
      Ok(:final value) => value,
      Error() => const <String>{},
    };
    if (current.containsAll(badgeIds)) return const Result.ok(null);
    return _service.writeCelebrated({...current, ...badgeIds});
  }

  @override
  Future<Result<void>> resetCelebrated() => _service.clearCelebrated();
}
```

- [ ] **Step 5: Provide it**

`lib/config/dependencies.dart`: add the imports

```dart
import '../data/repositories/rewards/rewards_repository.dart';
import '../data/repositories/rewards/rewards_repository_local.dart';
import '../data/services/rewards_service.dart';
```

in `providersLocal`, after `Provider(create: (_) => TutorSessionService(preferences)),`:

```dart
      Provider(create: (_) => RewardsService(preferences)),
```

and after the `TutorSessionRepository` provider:

```dart
      Provider<RewardsRepository>(
        create: (context) => RewardsRepositoryLocal(service: context.read()),
      ),
```

- [ ] **Step 6: Run the repository test to see it pass**

Run: `dart format lib/data/services/rewards_service.dart lib/data/repositories/rewards lib/config/dependencies.dart test/data/repositories/rewards_repository_test.dart && flutter test test/data/repositories/rewards_repository_test.dart`
Expected: PASS (6 tests).

- [ ] **Step 7: Add the fake and the harness parameter**

`test/testing/reward_fakes.dart`:

```dart
import 'package:reading_good_code/data/repositories/rewards/rewards_repository.dart';
import 'package:reading_good_code/utils/result.dart';

/// The Celebrations switch and the celebrated badge ids, in memory.
class FakeRewardsRepository implements RewardsRepository {
  FakeRewardsRepository({this.isOn = true, Set<String>? celebrated})
      : celebrated = celebrated ?? {};

  bool isOn;
  final Set<String> celebrated;
  bool failSaves = false;

  /// How many times [resetCelebrated] was called.
  int resets = 0;

  @override
  Future<Result<bool>> celebrationsOn() async => Result.ok(isOn);

  @override
  Future<Result<void>> setCelebrationsOn(bool on) async {
    if (failSaves) return Result.error(Exception('save failed'));
    isOn = on;
    return const Result.ok(null);
  }

  @override
  Future<Result<Set<String>>> celebratedBadgeIds() async =>
      Result.ok(Set.unmodifiable(celebrated));

  @override
  Future<Result<void>> markCelebrated(Set<String> badgeIds) async {
    if (failSaves) return Result.error(Exception('save failed'));
    celebrated.addAll(badgeIds);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> resetCelebrated() async {
    resets++;
    if (failSaves) return Result.error(Exception('save failed'));
    celebrated.clear();
    return const Result.ok(null);
  }
}
```

`test/testing/app.dart`: add the imports

```dart
import 'package:reading_good_code/data/repositories/rewards/rewards_repository.dart';

import 'reward_fakes.dart';
```

add the parameter `FakeRewardsRepository? rewards,` after `FakeTutorSessionRepository? tutorSessions,`, and the provider after the `TutorSessionRepository` one:

```dart
        // Celebrations are off unless a test turns them on, so the flows
        // written before them run unchanged.
        Provider<RewardsRepository>.value(
            value: rewards ?? FakeRewardsRepository(isOn: false)),
```

- [ ] **Step 8: Write the failing reset test**

`test/ui/settings/settings_reset_rewards_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/ui/settings/view_models/settings_viewmodel.dart';

import '../../testing/fakes.dart';
import '../../testing/reward_fakes.dart';

SettingsViewModel _viewModel(FakeRewardsRepository rewards) =>
    SettingsViewModel(
      progressRepository: FakeProgressRepository(),
      sessionRepository: FakeSessionRepository(),
      tutorSessionRepository: FakeTutorSessionRepository(),
      aiProviderRepository: FakeAiProviderRepository(),
      ggufRepository: FakeGgufRepository(),
      rewardsRepository: rewards,
    );

void main() {
  test('reset forgets the celebrated badges and keeps the switch', () async {
    final rewards =
        FakeRewardsRepository(isOn: false, celebrated: {'first-lesson'});
    final viewModel = _viewModel(rewards);

    await viewModel.resetProgress.execute();

    expect(viewModel.resetProgress.completed, isTrue);
    expect(rewards.celebrated, isEmpty);
    expect(rewards.isOn, isFalse);
  });

  test('a failed reset of the celebrated badges is reported', () async {
    final rewards = FakeRewardsRepository()..failSaves = true;
    final viewModel = _viewModel(rewards);

    await viewModel.resetProgress.execute();

    expect(viewModel.resetProgress.error, isTrue);
    expect(rewards.resets, 1);
  });
}
```

- [ ] **Step 9: Run it to see it fail**

Run: `flutter test test/ui/settings/settings_reset_rewards_test.dart`
Expected: FAIL, `No named parameter with the name 'rewardsRepository'`.

- [ ] **Step 10: Reset clears the celebrated badges**

`lib/ui/settings/view_models/settings_viewmodel.dart`: add the import `import '../../../data/repositories/rewards/rewards_repository.dart';`, add `RewardsRepository? rewardsRepository,` as the last constructor parameter with the initializer `_rewardsRepository = rewardsRepository`, the field `final RewardsRepository? _rewardsRepository;`, and replace the `resetProgress` doc comment and `_resetProgress`:

```dart
  /// Clears every lesson's progress, the finished tutor sessions, the
  /// celebrated badges and the recent lessons. The theme, the chosen
  /// language, the Celebrations switch and tours stay.
  late final Command0<void> resetProgress;
```

```dart
  Future<Result<void>> _resetProgress() async {
    final result = await _progressRepository.resetAll();
    if (result case Error(:final error)) return Result.error(error);
    final sessions = await _tutorSessionRepository.resetAll();
    if (sessions case Error(:final error)) return Result.error(error);
    if (_rewardsRepository case final rewards?) {
      if (await rewards.resetCelebrated() case Error(:final error)) {
        return Result.error(error);
      }
    }
    return _sessionRepository.clearRecent();
  }
```

`lib/routing/router.dart`, in the `Routes.settings` route's `SettingsViewModel(...)`, after `ggufRepository: context.read(),`:

```dart
              rewardsRepository: context.read(),
```

- [ ] **Step 11: Run the tests and analyze**

Run: `dart format lib/ui/settings/view_models/settings_viewmodel.dart lib/routing/router.dart test/testing/reward_fakes.dart test/testing/app.dart test/ui/settings/settings_reset_rewards_test.dart && flutter test && flutter analyze`
Expected: every test passes, old and new; `No issues found!`

- [ ] **Step 12: Commit**

```bash
git add lib/data/services/rewards_service.dart lib/data/repositories/rewards lib/config/dependencies.dart lib/ui/settings/view_models/settings_viewmodel.dart lib/routing/router.dart test/testing/reward_fakes.dart test/testing/app.dart test/data/repositories/rewards_repository_test.dart test/ui/settings/settings_reset_rewards_test.dart
git commit -m "feat: save the Celebrations switch and celebrated badges; reset clears the badges"
```

---

### Task 3: The app config (`content/app.json`)

**Files:**
- Create: `lib/domain/models/app_config.dart`, `content/app.json`, `lib/data/repositories/app_config/app_config_repository.dart`, `lib/data/repositories/app_config/app_config_repository_local.dart`
- Modify: `pubspec.yaml`, `lib/data/services/content_service.dart`, `lib/config/dependencies.dart`, `test/testing/reward_fakes.dart`, `test/testing/app.dart`
- Test: `test/domain/models/app_config_test.dart`, `test/data/repositories/app_config_repository_test.dart`, `test/content/app_config_contract_test.dart`

**Interfaces:**
- Consumes: `JsonFields` (`onlyKeys`, `schemaVersion`, `optionalString`); `ContentService._loadOne`; `MapBundle` (`test/testing/map_bundle.dart`).
- Produces:
  - `const int appConfigSchemaVersion = 1;`, `bool isHttpsUrl(String value)`
  - `class AppConfig { const AppConfig({String? premiumUrl}); static const AppConfig none; factory AppConfig.fromJson(Map<String, Object?> json); final String? premiumUrl; }`
  - `const String appConfigPath = 'content/app.json';`, `Future<Result<AppConfig>> ContentService.loadAppConfig()`
  - `abstract class AppConfigRepository { Future<Result<AppConfig>> getConfig(); }`, `class AppConfigRepositoryLocal implements AppConfigRepository { AppConfigRepositoryLocal({required ContentService contentService}); }`
  - `class FakeAppConfigRepository implements AppConfigRepository { FakeAppConfigRepository({AppConfig config = AppConfig.none}); AppConfig config; }`
  - `testApp({..., FakeAppConfigRepository? appConfig})`

- [ ] **Step 1: Write the failing model test**

`test/domain/models/app_config_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/app_config.dart';

Map<String, Object?> _json(Object? premiumUrl) =>
    {'schemaVersion': 1, 'premiumUrl': premiumUrl};

void main() {
  test('no premium URL yet', () {
    expect(AppConfig.fromJson(_json(null)).premiumUrl, isNull);
  });

  test('keeps a valid https URL', () {
    expect(
      AppConfig.fromJson(_json('https://example.com/codemas-ai')).premiumUrl,
      'https://example.com/codemas-ai',
    );
  });

  test('anything but an absolute https URL means no button', () {
    for (final url in [
      'http://example.com',
      '/pricing',
      'not a url',
      'https://',
      '',
    ]) {
      expect(AppConfig.fromJson(_json(url)).premiumUrl, isNull, reason: url);
    }
  });

  test('rejects another schemaVersion, an unknown key or a non-string URL',
      () {
    expect(() => AppConfig.fromJson({'schemaVersion': 2, 'premiumUrl': null}),
        throwsFormatException);
    expect(() => AppConfig.fromJson({..._json(null), 'premium': true}),
        throwsFormatException);
    expect(() => AppConfig.fromJson(_json(7)), throwsFormatException);
    expect(() => AppConfig.fromJson({'premiumUrl': null}),
        throwsFormatException);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/domain/models/app_config_test.dart`
Expected: FAIL, `app_config.dart` doesn't exist.

- [ ] **Step 3: Write the model**

`lib/domain/models/app_config.dart`:

```dart
import 'package:flutter/foundation.dart';

import 'json_fields.dart';

/// `content/app.json` has its own schema version, separate from the lesson
/// and project versions.
const int appConfigSchemaVersion = 1;

const Set<String> _keys = {'schemaVersion', 'premiumUrl'};

/// Whether [value] is an absolute https URL with a host.
bool isHttpsUrl(String value) {
  final uri = Uri.tryParse(value);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

/// App-wide settings bundled with the content.
@immutable
class AppConfig {
  const AppConfig({this.premiumUrl});

  factory AppConfig.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json)..onlyKeys(_keys);
    fields.schemaVersion(
      oldest: appConfigSchemaVersion,
      newest: appConfigSchemaVersion,
    );
    final url = fields.optionalString('premiumUrl');
    return AppConfig(premiumUrl: url != null && isHttpsUrl(url) ? url : null);
  }

  /// No premium URL: the certificate shows no "Get CodeMas AI".
  static const AppConfig none = AppConfig();

  /// Where "Get CodeMas AI" leads; null when unset or not a valid https URL.
  final String? premiumUrl;
}
```

- [ ] **Step 4: Run it to see it pass**

Run: `flutter test test/domain/models/app_config_test.dart`
Expected: PASS (4 tests).

- [ ] **Step 5: Add the asset**

`content/app.json`:

```json
{
  "schemaVersion": 1,
  "premiumUrl": null
}
```

`pubspec.yaml`, under `flutter: assets:`, after `    - content/projects/`:

```yaml
    - content/app.json
```

- [ ] **Step 6: Write the failing repository and contract tests**

`test/data/repositories/app_config_repository_test.dart`:

```dart
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/repositories/app_config/app_config_repository_local.dart';
import 'package:reading_good_code/data/services/content_service.dart';
import 'package:reading_good_code/domain/models/app_config.dart';
import 'package:reading_good_code/utils/result.dart';

import '../../testing/map_bundle.dart';

AppConfigRepositoryLocal _repositoryWith(AssetBundle bundle) =>
    AppConfigRepositoryLocal(contentService: ContentService(bundle));

Future<String?> _premiumUrl(AppConfigRepositoryLocal repository) async =>
    ((await repository.getConfig()) as Ok<AppConfig>).value.premiumUrl;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('reads the premium URL', () async {
    final repository = _repositoryWith(MapBundle({
      'content/app.json':
          '{"schemaVersion": 1, "premiumUrl": "https://example.com/ai"}',
    }));

    expect(await _premiumUrl(repository), 'https://example.com/ai');
  });

  test('a missing file means no premium URL', () async {
    expect(await _premiumUrl(_repositoryWith(MapBundle({}))), isNull);
  });

  test('a malformed file means no premium URL', () async {
    final repository = _repositoryWith(MapBundle({
      'content/app.json': '{"schemaVersion": 1, "premiumUrl": 7}',
    }));

    expect(await _premiumUrl(repository), isNull);
  });

  test('the bundled file has no premium URL yet', () async {
    expect(await _premiumUrl(_repositoryWith(rootBundle)), isNull);
  });
}
```

`test/content/app_config_contract_test.dart`:

```dart
// Checks content/app.json against docs/contract.md ("App config").
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/app_config.dart';

void main() {
  test('content/app.json has exactly the app config shape', () {
    final json = jsonDecode(File('content/app.json').readAsStringSync())
        as Map<String, Object?>;

    expect(json.keys.toSet(), {'schemaVersion', 'premiumUrl'});
    final config = AppConfig.fromJson(json);
    final raw = json['premiumUrl'];
    expect(raw == null || config.premiumUrl == raw, isTrue,
        reason: 'premiumUrl must be null or an absolute https URL');
  });

  test('content/app.json is listed in pubspec.yaml', () {
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('- content/app.json'));
  });
}
```

- [ ] **Step 7: Run them to see them fail**

Run: `flutter test test/data/repositories/app_config_repository_test.dart test/content/app_config_contract_test.dart`
Expected: the repository test FAILS to compile (`app_config_repository_local.dart` doesn't exist); the contract test passes already.

- [ ] **Step 8: Read it through the content service and a repository**

`lib/data/services/content_service.dart`: add the import `import '../../domain/models/app_config.dart';`, the constant after `projectsDirectory`:

```dart
const String appConfigPath = 'content/app.json';
```

and, after `loadProjects()`:

```dart
  /// The app settings bundled in `content/app.json`.
  Future<Result<AppConfig>> loadAppConfig() =>
      _loadOne(appConfigPath, AppConfig.fromJson);
```

`lib/data/repositories/app_config/app_config_repository.dart`:

```dart
import '../../../domain/models/app_config.dart';
import '../../../utils/result.dart';

/// The single source of truth for the bundled app config.
abstract class AppConfigRepository {
  /// The bundled config; [AppConfig.none] when the file is missing or
  /// can't be read, so a bad file only hides the premium button.
  Future<Result<AppConfig>> getConfig();
}
```

`lib/data/repositories/app_config/app_config_repository_local.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../../domain/models/app_config.dart';
import '../../../utils/result.dart';
import '../../services/content_service.dart';
import 'app_config_repository.dart';

class AppConfigRepositoryLocal implements AppConfigRepository {
  AppConfigRepositoryLocal({required ContentService contentService})
      : _contentService = contentService;

  final ContentService _contentService;

  @override
  Future<Result<AppConfig>> getConfig() async {
    switch (await _contentService.loadAppConfig()) {
      case Ok(:final value):
        return Result.ok(value);
      case Error(:final error):
        debugPrint('Unreadable app config, using none: $error');
        return const Result.ok(AppConfig.none);
    }
  }
}
```

`lib/config/dependencies.dart`: add the imports

```dart
import '../data/repositories/app_config/app_config_repository.dart';
import '../data/repositories/app_config/app_config_repository_local.dart';
```

and after the `RewardsRepository` provider:

```dart
      Provider<AppConfigRepository>(
        create: (context) =>
            AppConfigRepositoryLocal(contentService: context.read()),
      ),
```

- [ ] **Step 9: Add the fake and the harness parameter**

`test/testing/reward_fakes.dart`: add the imports

```dart
import 'package:reading_good_code/data/repositories/app_config/app_config_repository.dart';
import 'package:reading_good_code/domain/models/app_config.dart';
```

and at the end:

```dart
/// Serves [config]; set it to give the certificate a premium URL.
class FakeAppConfigRepository implements AppConfigRepository {
  FakeAppConfigRepository({this.config = AppConfig.none});

  AppConfig config;

  @override
  Future<Result<AppConfig>> getConfig() async => Result.ok(config);
}
```

`test/testing/app.dart`: add the import `import 'package:reading_good_code/data/repositories/app_config/app_config_repository.dart';`, the parameter `FakeAppConfigRepository? appConfig,` after `FakeRewardsRepository? rewards,`, and after the `RewardsRepository` provider:

```dart
        Provider<AppConfigRepository>.value(
            value: appConfig ?? FakeAppConfigRepository()),
```

- [ ] **Step 10: Run the tests and analyze**

Run: `dart format lib/domain/models/app_config.dart lib/data/services/content_service.dart lib/data/repositories/app_config lib/config/dependencies.dart test/testing/reward_fakes.dart test/testing/app.dart test/domain/models/app_config_test.dart test/data/repositories/app_config_repository_test.dart test/content/app_config_contract_test.dart && flutter test test/domain test/data test/content test/architecture && flutter analyze`
Expected: all pass (the existing `contract_test.dart` too: `content/app.json` sits outside every folder it reads); `No issues found!`

- [ ] **Step 11: Commit**

```bash
git add content/app.json pubspec.yaml lib/domain/models/app_config.dart lib/data/services/content_service.dart lib/data/repositories/app_config lib/config/dependencies.dart test/testing/reward_fakes.dart test/testing/app.dart test/domain/models/app_config_test.dart test/data/repositories/app_config_repository_test.dart test/content/app_config_contract_test.dart
git commit -m "feat: bundle content/app.json with an optional premium URL"
```

---
### Task 4: CODEy, the robot

**Files:**
- Create: `lib/ui/core/ui/codey.dart`
- Test: `test/ui/core/codey_test.dart`

**Interfaces:**
- Consumes: `AppPalette` (`codeBg`, `accent`, `correct`, `incorrect`, `muted`, `bgTop`, `bgMid`) and `AppPalette.of`; `codeFontFamily` (`lib/ui/core/themes/app_theme.dart`); `ThemeChoice.values`, `AppPalette.forChoice`.
- Produces:
  - `enum CodeyMood { idle, happy, celebrating }`
  - `class Codey extends StatefulWidget { const Codey({required CodeyMood mood, double size = 64, Key? key}); }` (width `size`, height `size * codeyAspect`)
  - `const double codeyAspect = 1.4; const Duration codeyBlinkEvery, codeyBlinkLength, codeyCursorFlip, codeyCelebrateLength;`
  - `class CodeyPose { const CodeyPose({required CodeyMood mood, required double progress, required bool cursorOn}); }` (progress 0 is the still pose)
  - `@visibleForTesting CodeyPose codeyPoseOf(CustomPaint paint)` (reads the private `_CodeyPainter`)
  - `class CodeyColors { factory CodeyColors.of(AppPalette palette); Color shell, outline, screen, face, light; List<Color> confetti; }`
  - `double contrastRatio(Color a, Color b)`
  - Semantics: an image labelled `CODEy, <mood>` (`CODEy, idle`, `CODEy, happy`, `CODEy, celebrating`).

- [ ] **Step 1: Write the failing test**

`test/ui/core/codey_test.dart`:

```dart
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_palette.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/core/ui/codey.dart';

Widget _app(
  Widget codey, {
  bool reduceMotion = false,
  ThemeChoice theme = ThemeChoice.fallback,
}) =>
    MaterialApp(
      theme: AppTheme.build(theme),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: child!,
      ),
      home: Scaffold(body: Center(child: codey)),
    );

Finder get _paint => find.descendant(
      of: find.byType(Codey),
      matching: find.byType(CustomPaint),
    );

CodeyPose _pose(WidgetTester tester) =>
    codeyPoseOf(tester.widget<CustomPaint>(_paint));

void main() {
  testWidgets('is an image labelled with its mood', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final mood in CodeyMood.values) {
      await tester.pumpWidget(_app(Codey(mood: mood)));

      expect(
        tester.getSemantics(find.byType(Codey)),
        containsSemantics(label: 'CODEy, ${mood.name}', isImage: true),
      );
    }
    semantics.dispose();
  });

  testWidgets('idle: the cursor blinks at 1 Hz and the eyes every 3 seconds',
      (tester) async {
    await tester.pumpWidget(_app(const Codey(mood: CodeyMood.idle)));
    expect(_pose(tester).cursorOn, isTrue);

    await tester.pump(codeyCursorFlip);
    expect(_pose(tester).cursorOn, isFalse);
    await tester.pump(codeyCursorFlip);
    expect(_pose(tester).cursorOn, isTrue);
    expect(_pose(tester).progress, 0);

    // 3 seconds in, a blink starts.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 80));
    expect(_pose(tester).progress, greaterThan(0));

    await tester.pump(codeyBlinkLength);
    expect(_pose(tester).progress, 0);
  });

  testWidgets('happy holds still', (tester) async {
    await tester.pumpWidget(_app(const Codey(mood: CodeyMood.happy)));
    await tester.pump(const Duration(seconds: 4));

    expect(_pose(tester).progress, 0);
    expect(_pose(tester).cursorOn, isTrue);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('celebrating plays once, then rests', (tester) async {
    await tester.pumpWidget(_app(const Codey(mood: CodeyMood.celebrating)));
    await tester.pump(const Duration(milliseconds: 1200));
    expect(_pose(tester).progress, closeTo(0.5, 0.05));

    await tester.pumpAndSettle();

    expect(_pose(tester).progress, 0);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('a new mood starts its own motion', (tester) async {
    await tester.pumpWidget(_app(const Codey(mood: CodeyMood.happy)));
    await tester.pumpWidget(_app(const Codey(mood: CodeyMood.celebrating)));
    await tester.pump(const Duration(milliseconds: 600));

    expect(_pose(tester).mood, CodeyMood.celebrating);
    expect(_pose(tester).progress, greaterThan(0));
  });

  testWidgets('with reduced motion every mood holds its still pose',
      (tester) async {
    for (final mood in CodeyMood.values) {
      await tester.pumpWidget(_app(Codey(mood: mood), reduceMotion: true));
      await tester.pump(const Duration(seconds: 4));

      expect(_pose(tester).progress, 0, reason: mood.name);
      expect(_pose(tester).cursorOn, isTrue, reason: mood.name);
      expect(tester.binding.hasScheduledFrame, isFalse, reason: mood.name);
    }
  });

  testWidgets('paints every mood in every theme, small and large',
      (tester) async {
    for (final choice in ThemeChoice.values) {
      for (final mood in CodeyMood.values) {
        for (final size in [40.0, 160.0]) {
          await tester
              .pumpWidget(_app(Codey(mood: mood, size: size), theme: choice));
          await tester.pump(const Duration(milliseconds: 600));

          expect(tester.takeException(), isNull);
          expect(tester.getSize(_paint), Size(size, size * codeyAspect));
        }
      }
    }
  });

  for (final choice in ThemeChoice.values) {
    test('${choice.label}: the face reaches WCAG AA and the shape shows', () {
      final palette = AppPalette.forChoice(choice);
      final colors = CodeyColors.of(palette);

      expect(contrastRatio(colors.face, colors.screen),
          greaterThanOrEqualTo(4.5));
      final shape = math.max(
        contrastRatio(colors.shell, palette.bgMid),
        contrastRatio(colors.outline, palette.bgMid),
      );
      expect(shape, greaterThanOrEqualTo(3));
    });
  }
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/ui/core/codey_test.dart`
Expected: FAIL, `codey.dart` doesn't exist.

- [ ] **Step 3: Write CODEy**

`lib/ui/core/ui/codey.dart`:

```dart
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../themes/app_palette.dart';
import '../themes/app_theme.dart';

/// What CODEy's face shows.
enum CodeyMood { idle, happy, celebrating }

/// Height over width: the room above the head holds the antenna, the hop
/// and the confetti.
const double codeyAspect = 1.4;

const Duration codeyBlinkEvery = Duration(seconds: 3);
const Duration codeyBlinkLength = Duration(milliseconds: 160);

/// Half a cursor blink (on this long, then off this long): 1 Hz.
const Duration codeyCursorFlip = Duration(milliseconds: 500);

/// One celebration: hops, a wave and confetti, then CODEy rests.
const Duration codeyCelebrateLength = Duration(milliseconds: 2400);

const double _defaultSize = 64;
const double _wcagAaText = 4.5;
const double _lightShellLuminance = 0.5;
const int _confettiPieces = 12;
const Color _screenColor = Color(0xFF11141C);
const Color _darkInk = Color(0xFF1B1F2A);
const Color _white = Color(0xFFFFFFFF);

/// The WCAG contrast ratio between two opaque colours.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (light, dark) = la > lb ? (la, lb) : (lb, la);
  return (light + 0.05) / (dark + 0.05);
}

/// CODEy's colours in one theme.
@immutable
class CodeyColors {
  const CodeyColors({
    required this.shell,
    required this.outline,
    required this.screen,
    required this.face,
    required this.light,
    required this.confetti,
  });

  factory CodeyColors.of(AppPalette palette) {
    final face = [palette.accent, palette.correct, palette.bgTop].firstWhere(
      (color) => contrastRatio(color, _screenColor) >= _wcagAaText,
      orElse: () => _white,
    );
    return CodeyColors(
      shell: palette.codeBg,
      outline: palette.codeBg.computeLuminance() > _lightShellLuminance
          ? _darkInk
          : palette.muted,
      screen: _screenColor,
      face: face,
      light: palette.accent,
      confetti: List.unmodifiable(
        [palette.accent, face, palette.correct, palette.incorrect],
      ),
    );
  }

  /// Head and body: the theme's code background.
  final Color shell;

  /// Dark on a light shell, the theme's muted text on a dark one, so the
  /// shape shows on every background.
  final Color outline;

  /// Always dark, like a terminal.
  final Color screen;

  /// Eyes, cursor and text: the first of the accent, the "correct" blue and
  /// the top background colour that reaches WCAG AA on [screen].
  final Color face;

  /// The antenna bulb and the light on the body.
  final Color light;
  final List<Color> confetti;

  @override
  bool operator ==(Object other) =>
      other is CodeyColors &&
      other.shell == shell &&
      other.outline == outline &&
      other.screen == screen &&
      other.face == face &&
      other.light == light &&
      listEquals(other.confetti, confetti);

  @override
  int get hashCode => Object.hash(
      shell, outline, screen, face, light, Object.hashAll(confetti));
}

/// What CODEy is doing at one moment.
@immutable
class CodeyPose {
  const CodeyPose({
    required this.mood,
    required this.progress,
    required this.cursorOn,
  });

  final CodeyMood mood;

  /// 0 to 1 through the current motion: a blink when idle, the celebration
  /// when celebrating. 0 is the still pose.
  final double progress;

  /// Whether the idle cursor is showing.
  final bool cursorOn;

  @override
  bool operator ==(Object other) =>
      other is CodeyPose &&
      other.mood == mood &&
      other.progress == progress &&
      other.cursorOn == cursorOn;

  @override
  int get hashCode => Object.hash(mood, progress, cursorOn);
}

/// The pose a [Codey]'s [CustomPaint] is drawing, for tests.
@visibleForTesting
CodeyPose codeyPoseOf(CustomPaint paint) =>
    (paint.painter! as _CodeyPainter).pose;

/// CODEy: a small monitor on a body, with an antenna. Idle, it blinks and
/// its cursor blinks; happy, it has arc eyes and types `> nice`;
/// celebrating, it hops, waves and throws confetti once. With reduced motion
/// it holds the still pose for its mood.
class Codey extends StatefulWidget {
  const Codey({required this.mood, this.size = _defaultSize, super.key});

  final CodeyMood mood;

  /// The width in logical pixels; the height is [codeyAspect] times it.
  final double size;

  @override
  State<Codey> createState() => _CodeyState();
}

class _CodeyState extends State<Codey> with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(vsync: this)
    ..addStatusListener(_restWhenDone);
  Timer? _blinkTimer;
  Timer? _cursorTimer;
  bool _cursorOn = true;
  bool? _stillPose;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still == _stillPose) return;
    _stillPose = still;
    _start();
  }

  @override
  void didUpdateWidget(Codey oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood) _start();
  }

  /// Stops what was playing and starts the current mood's motion; nothing
  /// at all with reduced motion.
  void _start() {
    _blinkTimer?.cancel();
    _cursorTimer?.cancel();
    _motion
      ..stop()
      ..value = 0;
    _cursorOn = true;
    if (_stillPose ?? false) return;
    switch (widget.mood) {
      case CodeyMood.idle:
        _blinkTimer =
            Timer.periodic(codeyBlinkEvery, (_) => _play(codeyBlinkLength));
        _cursorTimer = Timer.periodic(
          codeyCursorFlip,
          (_) => setState(() => _cursorOn = !_cursorOn),
        );
      case CodeyMood.happy:
        break;
      case CodeyMood.celebrating:
        _play(codeyCelebrateLength);
    }
  }

  void _play(Duration length) {
    _motion.duration = length;
    _motion.forward(from: 0);
  }

  /// A finished motion goes back to the still pose.
  void _restWhenDone(AnimationStatus status) {
    if (status == AnimationStatus.completed) _motion.value = 0;
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _cursorTimer?.cancel();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = CodeyColors.of(AppPalette.of(context));
    return Semantics(
      image: true,
      label: 'CODEy, ${widget.mood.name}',
      child: AnimatedBuilder(
        animation: _motion,
        builder: (context, _) => CustomPaint(
          size: Size(widget.size, widget.size * codeyAspect),
          painter: _CodeyPainter(
            pose: CodeyPose(
              mood: widget.mood,
              progress: _motion.value,
              cursorOn: _cursorOn,
            ),
            colors: colors,
          ),
        ),
      ),
    );
  }
}

/// Draws CODEy in a box `s` wide and `s * codeyAspect` tall. Every length
/// is a fraction of `s`, so it scales to any size.
class _CodeyPainter extends CustomPainter {
  _CodeyPainter({required this.pose, required this.colors});

  final CodeyPose pose;
  final CodeyColors colors;

  CodeyMood get _mood => pose.mood;
  double get _t => pose.progress;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final headroom = size.height - s;
    final lift = _mood == CodeyMood.celebrating ? _hopHeight(_t) * s : 0.0;
    canvas
      ..save()
      ..translate(0, headroom - lift);
    _paintBody(canvas, s);
    final screen = _paintHead(canvas, s);
    _paintFace(canvas, screen, s);
    canvas.restore();
    if (_mood == CodeyMood.celebrating) _paintConfetti(canvas, s, headroom);
  }

  /// Four hops that shrink to nothing as the celebration ends.
  static double _hopHeight(double t) =>
      0.08 * math.sin(t * math.pi * 4).abs() * (1 - t);

  Paint _fill(Color color) => Paint()..color = color;

  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  void _paintBody(Canvas canvas, double s) {
    final arm = _stroke(colors.outline, s * 0.045);
    canvas.drawLine(Offset(s * 0.26, s * 0.74), Offset(s * 0.13, s * 0.9), arm);
    // The right arm hangs down, or waves up high when celebrating.
    final angle = _mood == CodeyMood.celebrating
        ? -0.9 + 0.45 * math.sin(_t * math.pi * 6)
        : 0.95;
    final shoulder = Offset(s * 0.74, s * 0.74);
    canvas.drawLine(
      shoulder,
      shoulder + Offset(math.cos(angle), math.sin(angle)) * (s * 0.17),
      arm,
    );
    canvas.drawRect(
      Rect.fromLTRB(s * 0.44, s * 0.6, s * 0.56, s * 0.68),
      _fill(colors.outline),
    );
    final body = RRect.fromLTRBR(
        s * 0.26, s * 0.67, s * 0.74, s * 0.98, Radius.circular(s * 0.07));
    canvas
      ..drawRRect(body, _fill(colors.shell))
      ..drawRRect(body, _stroke(colors.outline, s * 0.035))
      ..drawCircle(Offset(s * 0.5, s * 0.8), s * 0.045, _fill(colors.light));
  }

  /// The antenna and the head; returns the screen's rectangle.
  Rect _paintHead(Canvas canvas, double s) {
    canvas
      ..drawLine(Offset(s * 0.5, s * 0.04), Offset(s * 0.5, s * 0.12),
          _stroke(colors.outline, s * 0.03))
      ..drawCircle(Offset(s * 0.5, s * 0.04), s * 0.04, _fill(colors.light));
    final head = RRect.fromLTRBR(
        s * 0.1, s * 0.12, s * 0.9, s * 0.62, Radius.circular(s * 0.1));
    canvas
      ..drawRRect(head, _fill(colors.shell))
      ..drawRRect(head, _stroke(colors.outline, s * 0.035));
    final screen = Rect.fromLTRB(s * 0.17, s * 0.19, s * 0.83, s * 0.55);
    canvas.drawRRect(
      RRect.fromRectAndRadius(screen, Radius.circular(s * 0.05)),
      _fill(colors.screen),
    );
    return screen;
  }

  void _paintFace(Canvas canvas, Rect screen, double s) {
    final eyeY = screen.top + screen.height * 0.4;
    final eyes = [
      Offset(screen.left + screen.width * 0.3, eyeY),
      Offset(screen.left + screen.width * 0.7, eyeY),
    ];
    switch (_mood) {
      case CodeyMood.idle:
        // Cursor-block eyes that squash together for a blink.
        final squash = math.sin(_t * math.pi);
        for (final eye in eyes) {
          canvas.drawRect(
            Rect.fromCenter(
                center: eye, width: s * 0.09, height: s * 0.13 * (1 - 0.85 * squash)),
            _fill(colors.face),
          );
        }
        if (pose.cursorOn) {
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset(screen.center.dx, screen.bottom - s * 0.07),
              width: s * 0.14,
              height: s * 0.03,
            ),
            _fill(colors.face),
          );
        }
      case CodeyMood.happy:
        for (final eye in eyes) {
          canvas.drawArc(
            Rect.fromCenter(
                center: eye + Offset(0, s * 0.03), width: s * 0.12, height: s * 0.1),
            math.pi,
            math.pi,
            false,
            _stroke(colors.face, s * 0.03),
          );
        }
        _text(canvas, '> nice',
            Offset(screen.center.dx, screen.bottom - s * 0.09), s * 0.11);
      case CodeyMood.celebrating:
        _text(canvas, '>',
            Offset(screen.left + screen.width * 0.22, screen.center.dy), s * 0.16);
        _paintPopper(canvas, screen, s);
    }
  }

  /// A party popper from shapes: a cone and three bits of paper at its
  /// mouth.
  void _paintPopper(Canvas canvas, Rect screen, double s) {
    Offset at(double x, double y) =>
        Offset(screen.left + screen.width * x, screen.top + screen.height * y);
    canvas.drawPath(
      Path()..addPolygon([at(0.42, 0.82), at(0.62, 0.22), at(0.84, 0.44)], true),
      _fill(colors.face),
    );
    final bits = [at(0.78, 0.14), at(0.9, 0.3), at(0.68, 0.08)];
    for (final (index, bit) in bits.indexed) {
      canvas.drawCircle(bit, s * 0.02,
          _fill(colors.confetti[(index + 2) % colors.confetti.length]));
    }
  }

  /// Twelve pieces that burst up from the antenna, fall a little and fade.
  void _paintConfetti(Canvas canvas, double s, double headroom) {
    if (_t <= 0 || _t >= 1) return;
    final origin = Offset(s * 0.5, headroom);
    final spread = Curves.easeOut.transform(_t);
    for (var i = 0; i < _confettiPieces; i++) {
      final angle = -math.pi / 2 + (i - (_confettiPieces - 1) / 2) * 0.24;
      final at = origin +
          Offset(math.cos(angle), math.sin(angle)) * (s * 0.5 * spread) +
          Offset(0, s * 0.3 * _t * _t);
      final color = colors.confetti[i % colors.confetti.length]
          .withValues(alpha: 1 - _t);
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(i * 0.7 + _t * 6)
        ..drawRect(
          Rect.fromCenter(
              center: Offset.zero, width: s * 0.045, height: s * 0.025),
          _fill(color),
        )
        ..restore();
    }
  }

  void _text(Canvas canvas, String text, Offset center, double fontSize) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: colors.face,
          fontSize: fontSize,
          fontFamily: codeFontFamily,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
        canvas, center - Offset(painter.width / 2, painter.height / 2));
    painter.dispose();
  }

  @override
  bool shouldRepaint(_CodeyPainter oldDelegate) =>
      oldDelegate.pose != pose || oldDelegate.colors != colors;
}
```

Why timers rather than a repeating controller for idle: a repeating animation keeps frames scheduled, so every existing `pumpAndSettle` on a screen with an idle CODEy would time out. Timers schedule a frame only when the cursor flips or a blink runs, and are cancelled in `dispose`.

- [ ] **Step 4: Run it to see it pass**

Run: `dart format lib/ui/core/ui/codey.dart test/ui/core/codey_test.dart && flutter test test/ui/core/codey_test.dart && flutter analyze`
Expected: PASS (7 widget tests and 4 contrast tests); `No issues found!`

- [ ] **Step 5: Commit**

```bash
git add lib/ui/core/ui/codey.dart test/ui/core/codey_test.dart
git commit -m "feat: CODEy, a robot drawn in code with idle, happy and celebrating moods"
```

---

### Task 5: CODEy as the teacher

**Files:**
- Modify: `lib/ui/teacher/widgets/help_sheet.dart`, `lib/ui/teacher/view_models/tutor_session_viewmodel.dart`, `lib/ui/teacher/widgets/tutor_session_screen.dart`
- Test: `test/ui/teacher/help_sheet_codey_test.dart`, `test/ui/teacher/tutor_session_codey_test.dart`

**Interfaces:**
- Consumes: `Codey`, `CodeyMood` (Task 4); `ReactionLine.wasCorrect`, `TutorSessionViewModel.transcript`; `AskTeacherButton`, `demoSection`, `demoHelp` (`test/ui/teacher/demo_help.dart`); `setScreenSize` (`test/testing/app.dart`).
- Produces:
  - `int get correctAnswers` on `TutorSessionViewModel`: right choices in the transcript so far (0 after `startOver`).
  - The help sheet header shows `Codey(mood: CodeyMood.idle, size: 40)`.
  - The tutor session shows one `Codey` (40 px, key `ValueKey('tutor-codey')`) beside the newest teacher line: happy for 1.5 s after a right answer, idle otherwise.

- [ ] **Step 1: Write the failing tests**

`test/ui/teacher/help_sheet_codey_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/core/ui/codey.dart';
import 'package:reading_good_code/ui/teacher/widgets/help_sheet.dart';

import '../../testing/app.dart';
import 'demo_help.dart';

void main() {
  testWidgets('the Ask the teacher sheet has an idle CODEy in its header',
      (tester) async {
    setScreenSize(tester, const Size(800, 1600));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(ThemeChoice.fallback),
      home: const Scaffold(
        body: AskTeacherButton(section: demoSection, help: demoHelp),
      ),
    ));
    await tester.tap(find.byKey(const ValueKey('ask-teacher-demo.code')));
    await tester.pumpAndSettle();

    final codey = tester.widget<Codey>(find.descendant(
      of: find.byKey(const ValueKey('help-sheet')),
      matching: find.byType(Codey),
    ));
    expect(codey.mood, CodeyMood.idle);
    expect(codey.size, 40);
  });
}
```

`test/ui/teacher/tutor_session_codey_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/core/ui/codey.dart';
import 'package:reading_good_code/ui/teacher/view_models/tutor_session_viewmodel.dart';
import 'package:reading_good_code/ui/teacher/widgets/tutor_session_screen.dart';

import '../../testing/app.dart';
import '../../testing/fakes.dart';

TutorSessionViewModel _viewModel() => TutorSessionViewModel(
      lessonId: 'sample',
      lessonRepository: FakeLessonRepository(),
      teacherRepository: FakeTeacherRepository(),
      tutorSessionRepository: FakeTutorSessionRepository(),
      focus: CodeLanguage.dart,
    );

/// From the start of the sample session to its first question.
void _toFirstQuestion(TutorSessionViewModel viewModel) {
  viewModel
    ..continueOn()
    ..continueOn();
}

CodeyMood _mood(WidgetTester tester) =>
    tester.widget<Codey>(find.byKey(const ValueKey('tutor-codey'))).mood;

Future<TutorSessionViewModel> _pumpAtFirstQuestion(WidgetTester tester) async {
  setScreenSize(tester, const Size(800, 1400));
  final viewModel = _viewModel();
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(ThemeChoice.fallback),
    home: TutorSessionScreen(viewModel: viewModel),
  ));
  await tester.pumpAndSettle();
  _toFirstQuestion(viewModel);
  await tester.pumpAndSettle();
  return viewModel;
}

void main() {
  test('counts the right answers so far; starting over counts none',
      () async {
    final viewModel = _viewModel();
    await Future<void>.delayed(Duration.zero);
    _toFirstQuestion(viewModel);
    expect(viewModel.correctAnswers, 0);

    viewModel.choose((viewModel.currentStep! as AskStep).correctChoice);
    expect(viewModel.correctAnswers, 1);

    viewModel.startOver();
    expect(viewModel.correctAnswers, 0);
  });

  test('a wrong answer does not count', () async {
    final viewModel = _viewModel();
    await Future<void>.delayed(Duration.zero);
    _toFirstQuestion(viewModel);

    final ask = viewModel.currentStep! as AskStep;
    viewModel.choose(ask.choices.firstWhere((c) => !c.correct));

    expect(viewModel.correctAnswers, 0);
  });

  testWidgets('CODEy is happy for 1.5 seconds after a right answer',
      (tester) async {
    await _pumpAtFirstQuestion(tester);
    expect(_mood(tester), CodeyMood.idle);

    // The sample session's first choice is the right one.
    await tester.tap(find.byKey(const ValueKey('session-choice-0')));
    await tester.pump();
    expect(_mood(tester), CodeyMood.happy);

    await tester.pump(const Duration(milliseconds: 1400));
    expect(_mood(tester), CodeyMood.happy);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_mood(tester), CodeyMood.idle);
  });

  testWidgets('a wrong answer keeps CODEy idle', (tester) async {
    await _pumpAtFirstQuestion(tester);

    await tester.tap(find.byKey(const ValueKey('session-choice-1')));
    await tester.pump();

    expect(_mood(tester), CodeyMood.idle);
  });
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/ui/teacher/help_sheet_codey_test.dart test/ui/teacher/tutor_session_codey_test.dart`
Expected: FAIL: no `Codey` in the sheet; `correctAnswers` isn't defined.

- [ ] **Step 3: CODEy in the sheet header**

`lib/ui/teacher/widgets/help_sheet.dart`: add the import `import '../../core/ui/codey.dart';`, the constant after `_sheetHeightFactor`:

```dart
const double _headerCodeySize = 40;
```

and in `_SheetHeader.build`, make the `Row`'s children start with CODEy:

```dart
    return Row(
      children: [
        const Codey(mood: CodeyMood.idle, size: _headerCodeySize),
        const SizedBox(width: 12),
        Expanded(
```

(the rest of the `Row` is unchanged).

- [ ] **Step 4: Count the right answers**

`lib/ui/teacher/view_models/tutor_session_viewmodel.dart`, after the `transcript` getter:

```dart
  /// Right choices so far in this run; 0 again after [startOver].
  int get correctAnswers => _transcript
      .whereType<ReactionLine>()
      .where((line) => line.wasCorrect)
      .length;
```

- [ ] **Step 5: CODEy beside the newest teacher line**

`lib/ui/teacher/widgets/tutor_session_screen.dart`: add `import 'dart:async';` and `import '../../core/ui/codey.dart';`, the constants after `_otherSideInset`:

```dart
const double _teacherCodeySize = 40;

/// How long CODEy stays happy after a right answer.
const Duration _cheerLength = Duration(milliseconds: 1500);
```

in `_Conversation.build`, replace the `if (newest.isNotEmpty) Semantics(...)` child with a row that puts CODEy outside the live region (so its label isn't announced with every message):

```dart
        if (newest.isNotEmpty)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TeacherCodey(
                key: const ValueKey('tutor-codey'),
                correctAnswers: viewModel.correctAnswers,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  container: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final entry in newest) _entry(entry),
                    ],
                  ),
                ),
              ),
            ],
          ),
```

and add at the end of the file:

```dart
/// The teacher's CODEy: idle, and happy for [_cheerLength] each time
/// [correctAnswers] goes up. A wrong answer changes nothing.
class _TeacherCodey extends StatefulWidget {
  const _TeacherCodey({required this.correctAnswers, super.key});

  final int correctAnswers;

  @override
  State<_TeacherCodey> createState() => _TeacherCodeyState();
}

class _TeacherCodeyState extends State<_TeacherCodey> {
  Timer? _cheer;
  bool _isHappy = false;

  @override
  void didUpdateWidget(_TeacherCodey oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.correctAnswers > oldWidget.correctAnswers) {
      _cheer?.cancel();
      _isHappy = true;
      _cheer = Timer(_cheerLength, () => setState(() => _isHappy = false));
    } else if (widget.correctAnswers < oldWidget.correctAnswers) {
      // Started over.
      _cheer?.cancel();
      _isHappy = false;
    }
  }

  @override
  void dispose() {
    _cheer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Codey(
        mood: _isHappy ? CodeyMood.happy : CodeyMood.idle,
        size: _teacherCodeySize,
      );
}
```

- [ ] **Step 6: Run the tests and analyze**

Run: `dart format lib/ui/teacher/widgets/help_sheet.dart lib/ui/teacher/view_models/tutor_session_viewmodel.dart lib/ui/teacher/widgets/tutor_session_screen.dart test/ui/teacher/help_sheet_codey_test.dart test/ui/teacher/tutor_session_codey_test.dart && flutter test test/ui/teacher test/ui/ai_teacher_flow_test.dart test/ui/extra_credit && flutter analyze`
Expected: all pass, including the existing help sheet, tutor session (live region) and tour tests; `No issues found!`

- [ ] **Step 7: Commit**

```bash
git add lib/ui/teacher/widgets/help_sheet.dart lib/ui/teacher/view_models/tutor_session_viewmodel.dart lib/ui/teacher/widgets/tutor_session_screen.dart test/ui/teacher/help_sheet_codey_test.dart test/ui/teacher/tutor_session_codey_test.dart
git commit -m "feat: CODEy teaches in Ask the teacher and cheers right answers in tutor sessions"
```

---

### Task 6: The finish line loader and the celebrations view model

**Files:**
- Modify: `lib/ui/core/lesson_progress.dart`, `lib/config/dependencies.dart`, `test/testing/reward_fakes.dart`
- Create: `lib/ui/core/finish_line_loader.dart`, `lib/ui/core/celebrations/celebration.dart`, `lib/ui/core/view_models/celebrations_viewmodel.dart`
- Test: `test/ui/core/finish_line_loader_test.dart`, `test/ui/core/celebration_test.dart`, `test/ui/core/celebrations_viewmodel_test.dart`

**Interfaces:**
- Consumes: `FinishLine.from`, `RewardBadge`, `earnedBadges` (Task 1); `RewardsRepository`, `FakeRewardsRepository` (Task 2); `LessonRepository` (`getLessons`, `getQuiz`), `ProgressRepository`, `ProjectRepository.getProjects`, `TourProgressRepository.getRecord`; `buildProgressReport`, `loadLessonProgress`; `Command0`.
- Produces:
  - `Future<Map<String, int>> loadQuestionCounts(LessonRepository repository, List<Lesson> lessons)` in `lesson_progress.dart`
  - `Future<FinishLine?> loadFinishLine({required LessonRepository lessonRepository, required ProgressRepository progressRepository, required ProjectRepository projectRepository, required TourProgressRepository tourProgressRepository, required CodeLanguage language})` (null when lessons or projects can't be read)
  - `enum RewardEvent { lessonCompleted, quizPassed, tutorSessionFinished, tourCompleted }`, `enum CelebrationStyle { overlay, toast }`
  - `class Celebration { const Celebration({required CelebrationStyle style, required String title, RewardBadge? badge}); factory Celebration.forEvent(RewardEvent event); factory Celebration.forBadge(RewardBadge badge); String? get actionLabel; }`
  - `Celebration? decideCelebration({RewardEvent? event, required List<RewardBadge> newBadges, required bool isOn})`
  - `abstract interface class CelebrationSink { Future<void> celebrate({RewardEvent? event, CodeLanguage? language}); }`
  - `class CelebrationsViewModel extends ChangeNotifier implements CelebrationSink { CelebrationsViewModel({required RewardsRepository rewardsRepository, required LessonRepository lessonRepository, required ProgressRepository progressRepository, required ProjectRepository projectRepository, required TourProgressRepository tourProgressRepository}); Command0<void> load; bool get isOn; Future<void> setOn(bool on); Celebration? get pending; Celebration? takePending(); }`
  - `appViewModels` also provides `CelebrationsViewModel`.
  - `test/testing/reward_fakes.dart`: `typedef CelebrateCall = ({RewardEvent? event, CodeLanguage? language}); class FakeCelebrationSink implements CelebrationSink { final List<CelebrateCall> calls; }`

- [ ] **Step 1: Write the failing loader test**

`test/ui/core/finish_line_loader_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/finish_line.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/ui/core/finish_line_loader.dart';
import 'package:reading_good_code/ui/core/lesson_progress.dart';

import '../../testing/fakes.dart';
import '../../testing/tour_fakes.dart';

final _finishedAt = DateTime.utc(2026, 9, 30, 12);

/// The sample lesson, completed with 2 of 2 on its quiz.
final _completed = Progress(
  lessonId: 'sample',
  sectionsViewed: const {'sample.intro', 'sample.code'},
  quizBestScore: 2,
  quizAttempts: 1,
  completedAt: _finishedAt,
);

Future<FinishLine?> _load({
  FakeLessonRepository? lessons,
  FakeProgressRepository? progress,
  FakeProjectRepository? projects,
  FakeTourProgressRepository? tours,
  CodeLanguage language = CodeLanguage.dart,
}) =>
    loadFinishLine(
      lessonRepository: lessons ?? FakeLessonRepository(),
      progressRepository: progress ?? FakeProgressRepository(),
      projectRepository: projects ?? FakeProjectRepository(),
      tourProgressRepository: tours ?? FakeTourProgressRepository(),
      language: language,
    );

void main() {
  test("loadQuestionCounts counts each lesson's quiz, leaving out missing ones",
      () async {
    const noQuiz = Lesson(
      id: 'no-quiz',
      order: 2,
      title: 'No quiz',
      summary: 'A lesson whose quiz is missing.',
      quizId: 'missing',
      sections: [],
    );

    final counts = await loadQuestionCounts(
        FakeLessonRepository(), const [sampleLesson, noQuiz]);

    expect(counts, {'sample': 2});
  });

  test('one step per lesson in the language, then one per project', () async {
    final line = await _load();

    expect(line!.steps.map((s) => s.id), ['sample', 'sample-project']);
    expect(line.stepsDone, 0);
  });

  test('a lesson without the language is not a step', () async {
    final line = await _load(language: CodeLanguage.csharp);

    expect(line!.steps.map((s) => s.id), ['sample-project']);
  });

  test('a passed lesson and a tour at half the points finish the line',
      () async {
    final line = await _load(
      progress: FakeProgressRepository()..saved['sample'] = _completed,
      tours: FakeTourProgressRepository(records: {
        'sample-project':
            const TourRecord(projectId: 'sample-project').finished(5),
      }),
    );

    expect(line!.isFinished, isTrue);
    expect(line.finishedAt, _finishedAt);
  });

  test('no finish line when lessons or projects cannot be read', () async {
    expect(await _load(lessons: FakeLessonRepository(fail: true)), isNull);
    expect(await _load(projects: FakeProjectRepository()..failProjects = true),
        isNull);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/ui/core/finish_line_loader_test.dart`
Expected: FAIL, `finish_line_loader.dart` doesn't exist and `loadQuestionCounts` isn't defined.

- [ ] **Step 3: Write the loader**

`lib/ui/core/lesson_progress.dart`: add the imports

```dart
import '../../data/repositories/lesson/lesson_repository.dart';
import '../../domain/models/quiz.dart';
```

and at the end:

```dart
/// Each lesson's quiz question count, keyed by lesson id. A quiz that can't
/// be read is logged and left out (an unknown count).
Future<Map<String, int>> loadQuestionCounts(
  LessonRepository repository,
  List<Lesson> lessons,
) async {
  final counts = <String, int>{};
  for (final lesson in lessons) {
    switch (await repository.getQuiz(lesson.quizId)) {
      case Ok<Quiz>(:final value):
        counts[lesson.id] = value.questions.length;
      case Error(:final error):
        debugPrint('No quiz for ${lesson.id}: $error');
    }
  }
  return Map.unmodifiable(counts);
}
```

`lib/ui/core/finish_line_loader.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../data/repositories/lesson/lesson_repository.dart';
import '../../data/repositories/progress/progress_repository.dart';
import '../../data/repositories/project/project_repository.dart';
import '../../data/repositories/tour_progress/tour_progress_repository.dart';
import '../../domain/models/finish_line.dart';
import '../../domain/models/lesson.dart';
import '../../domain/models/progress_report.dart';
import '../../domain/models/project.dart';
import '../../domain/models/tour_record.dart';
import '../../utils/result.dart';
import 'lesson_progress.dart';

/// The finish line in [language], from saved lesson progress, quiz question
/// counts and tour records. Null when the lessons or the projects can't be
/// read: a line counted without them would be wrong, so none is shown.
Future<FinishLine?> loadFinishLine({
  required LessonRepository lessonRepository,
  required ProgressRepository progressRepository,
  required ProjectRepository projectRepository,
  required TourProgressRepository tourProgressRepository,
  required CodeLanguage language,
}) async {
  final lessonsResult = await lessonRepository.getLessons();
  if (lessonsResult case Error(:final error)) {
    debugPrint('No finish line, the lessons failed to load: $error');
    return null;
  }
  final projectsResult = await projectRepository.getProjects();
  if (projectsResult case Error(:final error)) {
    debugPrint('No finish line, the projects failed to load: $error');
    return null;
  }
  final lessons = (lessonsResult as Ok<List<Lesson>>).value;
  final projects = (projectsResult as Ok<List<Project>>).value;
  final report = buildProgressReport(
    lessons: lessons,
    progress: await loadLessonProgress(progressRepository, lessons),
    questionCounts: await loadQuestionCounts(lessonRepository, lessons),
    focus: language,
  );
  final tours = <String, TourRecord>{
    for (final project in projects)
      project.id: switch (await tourProgressRepository.getRecord(project.id)) {
        Ok(:final value) => value,
        Error() => TourRecord.empty(project.id),
      },
  };
  return FinishLine.from(report: report, projects: projects, tours: tours);
}
```

- [ ] **Step 4: Run it to see it pass**

Run: `flutter test test/ui/core/finish_line_loader_test.dart test/ui/core/lesson_progress_test.dart`
Expected: PASS.

- [ ] **Step 5: Write the failing celebration test**

`test/ui/core/celebration_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/badge.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';

void main() {
  test('each event has its celebration', () {
    final lesson = Celebration.forEvent(RewardEvent.lessonCompleted);
    expect(lesson.style, CelebrationStyle.overlay);
    expect(lesson.title, 'Lesson complete!');

    final tour = Celebration.forEvent(RewardEvent.tourCompleted);
    expect(tour.style, CelebrationStyle.overlay);
    expect(tour.title, 'Tour complete!');

    final quiz = Celebration.forEvent(RewardEvent.quizPassed);
    expect(quiz.style, CelebrationStyle.toast);
    expect(quiz.title, 'Quiz passed');

    final session = Celebration.forEvent(RewardEvent.tutorSessionFinished);
    expect(session.style, CelebrationStyle.toast);
    expect(session.title, 'Session finished');
  });

  test('a new badge takes the place of the lesson overlay', () {
    final celebration = decideCelebration(
      event: RewardEvent.lessonCompleted,
      newBadges: [RewardBadge.firstLesson, RewardBadge.halfway],
      isOn: true,
    )!;

    expect(celebration.style, CelebrationStyle.overlay);
    expect(celebration.title, 'Badge: Halfway');
    expect(celebration.badge, RewardBadge.halfway);
    expect(celebration.actionLabel, isNull);
  });

  test('the highest new badge wins; Finished links to the certificate', () {
    final celebration = decideCelebration(
      event: RewardEvent.tourCompleted,
      newBadges: [RewardBadge.finished, RewardBadge.tourGuide],
      isOn: true,
    )!;

    expect(celebration.title, 'Badge: Finished');
    expect(celebration.actionLabel, 'View certificate');
  });

  test('without a new badge the event celebrates; with neither, nothing', () {
    expect(
      decideCelebration(
        event: RewardEvent.quizPassed,
        newBadges: const [],
        isOn: true,
      )!
          .title,
      'Quiz passed',
    );
    expect(decideCelebration(newBadges: const [], isOn: true), isNull);
  });

  test('switched off, nothing celebrates', () {
    expect(
      decideCelebration(
        event: RewardEvent.lessonCompleted,
        newBadges: [RewardBadge.finished],
        isOn: false,
      ),
      isNull,
    );
  });
}
```

- [ ] **Step 6: Run it to see it fail**

Run: `flutter test test/ui/core/celebration_test.dart`
Expected: FAIL, `celebration.dart` doesn't exist.

- [ ] **Step 7: Write the celebration and the decision**

`lib/ui/core/celebrations/celebration.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../../domain/models/badge.dart';
import '../../../domain/models/lesson.dart';

/// Something a learner just did that may deserve a celebration.
enum RewardEvent { lessonCompleted, quizPassed, tutorSessionFinished, tourCompleted }

/// An overlay covers the screen with the celebrating CODEy; a toast is a
/// small happy CODEy with a short line.
enum CelebrationStyle { overlay, toast }

@immutable
class Celebration {
  const Celebration({required this.style, required this.title, this.badge});

  factory Celebration.forEvent(RewardEvent event) => switch (event) {
        RewardEvent.lessonCompleted => const Celebration(
            style: CelebrationStyle.overlay, title: 'Lesson complete!'),
        RewardEvent.tourCompleted => const Celebration(
            style: CelebrationStyle.overlay, title: 'Tour complete!'),
        RewardEvent.quizPassed =>
          const Celebration(style: CelebrationStyle.toast, title: 'Quiz passed'),
        RewardEvent.tutorSessionFinished => const Celebration(
            style: CelebrationStyle.toast, title: 'Session finished'),
      };

  factory Celebration.forBadge(RewardBadge badge) => Celebration(
        style: CelebrationStyle.overlay,
        title: 'Badge: ${badge.title}',
        badge: badge,
      );

  final CelebrationStyle style;

  /// Shown under CODEy and announced to screen readers.
  final String title;

  /// The badge being celebrated, if any.
  final RewardBadge? badge;

  /// The Finished badge offers the certificate; nothing else has an action.
  String? get actionLabel =>
      badge == RewardBadge.finished ? 'View certificate' : null;
}

/// The one celebration to show: nothing when switched off; otherwise the
/// highest newly earned badge, which takes the place of the event's own
/// celebration; otherwise the event's.
Celebration? decideCelebration({
  RewardEvent? event,
  required List<RewardBadge> newBadges,
  required bool isOn,
}) {
  if (!isOn) return null;
  if (newBadges.isNotEmpty) {
    return Celebration.forBadge(
      newBadges.reduce((a, b) => a.index >= b.index ? a : b),
    );
  }
  return event == null ? null : Celebration.forEvent(event);
}

/// Where view models report what just happened. [language] is the chosen
/// language, for the badge check; without one only [event] counts. With no
/// [event], only newly earned badges celebrate.
abstract interface class CelebrationSink {
  Future<void> celebrate({RewardEvent? event, CodeLanguage? language});
}
```

- [ ] **Step 8: Run it to see it pass**

Run: `flutter test test/ui/core/celebration_test.dart`
Expected: PASS (5 tests).

- [ ] **Step 9: Write the failing view model test**

`test/testing/reward_fakes.dart`: add the imports

```dart
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';
```

and at the end:

```dart
typedef CelebrateCall = ({RewardEvent? event, CodeLanguage? language});

/// Records every celebrate call.
class FakeCelebrationSink implements CelebrationSink {
  final List<CelebrateCall> calls = [];

  @override
  Future<void> celebrate({RewardEvent? event, CodeLanguage? language}) async {
    calls.add((event: event, language: language));
  }
}
```

`test/ui/core/celebrations_viewmodel_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';
import 'package:reading_good_code/ui/core/view_models/celebrations_viewmodel.dart';

import '../../testing/fakes.dart';
import '../../testing/reward_fakes.dart';
import '../../testing/tour_fakes.dart';

const _lessonBadges = {'first-lesson', 'halfway', 'all-lessons'};

/// The only lesson, completed with 2 of 2 on its quiz.
FakeProgressRepository _lessonDone() => FakeProgressRepository()
  ..saved['sample'] = Progress(
    lessonId: 'sample',
    sectionsViewed: const {'sample.intro', 'sample.code'},
    quizBestScore: 2,
    quizAttempts: 1,
    completedAt: DateTime.utc(2026, 9, 30, 12),
  );

FakeTourProgressRepository _toured() => FakeTourProgressRepository(records: {
      'sample-project':
          const TourRecord(projectId: 'sample-project').finished(5),
    });

Future<CelebrationsViewModel> _loaded({
  FakeRewardsRepository? rewards,
  FakeProgressRepository? progress,
  FakeTourProgressRepository? tours,
}) async {
  final viewModel = CelebrationsViewModel(
    rewardsRepository: rewards ?? FakeRewardsRepository(),
    lessonRepository: FakeLessonRepository(),
    progressRepository: progress ?? FakeProgressRepository(),
    projectRepository: FakeProjectRepository(),
    tourProgressRepository: tours ?? FakeTourProgressRepository(),
  );
  addTearDown(viewModel.dispose);
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  test('starts on the saved switch', () async {
    final viewModel = await _loaded(rewards: FakeRewardsRepository(isOn: false));

    expect(viewModel.isOn, isFalse);
  });

  test('switching saves it at once', () async {
    final rewards = FakeRewardsRepository();
    final viewModel = await _loaded(rewards: rewards);
    var notified = 0;
    viewModel.addListener(() => notified++);

    await viewModel.setOn(false);

    expect(viewModel.isOn, isFalse);
    expect(rewards.isOn, isFalse);
    expect(notified, 1);
  });

  test('a completed lesson whose badges were celebrated says Lesson complete!',
      () async {
    final viewModel = await _loaded(
      rewards: FakeRewardsRepository(celebrated: {..._lessonBadges}),
      progress: _lessonDone(),
    );
    var notified = 0;
    viewModel.addListener(() => notified++);

    await viewModel.celebrate(
        event: RewardEvent.lessonCompleted, language: CodeLanguage.dart);

    expect(viewModel.pending!.title, 'Lesson complete!');
    expect(notified, 1);
  });

  test('new badges take its place, and each celebrates once', () async {
    final rewards = FakeRewardsRepository();
    final viewModel =
        await _loaded(rewards: rewards, progress: _lessonDone());

    await viewModel.celebrate(
        event: RewardEvent.lessonCompleted, language: CodeLanguage.dart);

    expect(viewModel.takePending()!.title, 'Badge: All lessons');
    expect(rewards.celebrated, _lessonBadges);

    await viewModel.celebrate(
        event: RewardEvent.quizPassed, language: CodeLanguage.dart);

    expect(viewModel.takePending()!.title, 'Quiz passed');
  });

  test('reaching the finish line celebrates Finished', () async {
    final rewards = FakeRewardsRepository(celebrated: {..._lessonBadges});
    final viewModel = await _loaded(
        rewards: rewards, progress: _lessonDone(), tours: _toured());

    await viewModel.celebrate(
        event: RewardEvent.tourCompleted, language: CodeLanguage.dart);

    final celebration = viewModel.takePending()!;
    expect(celebration.title, 'Badge: Finished');
    expect(celebration.actionLabel, 'View certificate');
    expect(rewards.celebrated, containsAll(['tour-guide', 'finished']));
  });

  test('switched off, nothing shows, but new badges are still marked',
      () async {
    final rewards = FakeRewardsRepository(isOn: false);
    final viewModel =
        await _loaded(rewards: rewards, progress: _lessonDone());

    await viewModel.celebrate(
        event: RewardEvent.lessonCompleted, language: CodeLanguage.dart);

    expect(viewModel.pending, isNull);
    expect(rewards.celebrated, _lessonBadges);
  });

  test('without a language only the event counts', () async {
    final rewards = FakeRewardsRepository();
    final viewModel =
        await _loaded(rewards: rewards, progress: _lessonDone());

    await viewModel.celebrate(event: RewardEvent.tutorSessionFinished);

    expect(viewModel.pending!.title, 'Session finished');
    expect(rewards.celebrated, isEmpty);
  });

  test('no event and no new badge shows nothing', () async {
    final viewModel = await _loaded();
    var notified = 0;
    viewModel.addListener(() => notified++);

    await viewModel.celebrate(language: CodeLanguage.dart);

    expect(viewModel.pending, isNull);
    expect(notified, 0);
  });

  test('takePending hands the celebration over once', () async {
    final viewModel = await _loaded();
    await viewModel.celebrate(event: RewardEvent.quizPassed);

    expect(viewModel.takePending(), isNotNull);
    expect(viewModel.takePending(), isNull);
    expect(viewModel.pending, isNull);
  });
}
```

- [ ] **Step 10: Run it to see it fail**

Run: `flutter test test/ui/core/celebrations_viewmodel_test.dart`
Expected: FAIL, `celebrations_viewmodel.dart` doesn't exist.

- [ ] **Step 11: Write the view model**

`lib/ui/core/view_models/celebrations_viewmodel.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/progress/progress_repository.dart';
import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/rewards/rewards_repository.dart';
import '../../../data/repositories/tour_progress/tour_progress_repository.dart';
import '../../../domain/models/badge.dart';
import '../../../domain/models/lesson.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../celebrations/celebration.dart';
import '../finish_line_loader.dart';

/// The app-wide Celebrations switch, and the one celebration waiting to be
/// shown. Lives above the router, like the theme, so Settings and every
/// screen share it; `CelebrationHost` shows what it hands over.
class CelebrationsViewModel extends ChangeNotifier implements CelebrationSink {
  CelebrationsViewModel({
    required RewardsRepository rewardsRepository,
    required LessonRepository lessonRepository,
    required ProgressRepository progressRepository,
    required ProjectRepository projectRepository,
    required TourProgressRepository tourProgressRepository,
  })  : _rewards = rewardsRepository,
        _lessons = lessonRepository,
        _progress = progressRepository,
        _projects = projectRepository,
        _tours = tourProgressRepository {
    load = Command0(_load)..execute();
  }

  final RewardsRepository _rewards;
  final LessonRepository _lessons;
  final ProgressRepository _progress;
  final ProjectRepository _projects;
  final TourProgressRepository _tours;

  late final Command0<void> load;

  bool _isOn = true;
  bool _hasChosen = false;

  /// Whether overlays and toasts show. The teacher's CODEy shows either way.
  bool get isOn => _isOn;

  Celebration? _pending;

  /// The celebration waiting to be shown, if any.
  Celebration? get pending => _pending;

  /// Hands over [pending] once; the next call returns null.
  Celebration? takePending() {
    final celebration = _pending;
    _pending = null;
    return celebration;
  }

  /// Switches at once, then saves. A failed save is only logged: the
  /// switch still applies until the app restarts.
  Future<void> setOn(bool on) async {
    _hasChosen = true;
    _isOn = on;
    notifyListeners();
    final result = await _rewards.setCelebrationsOn(on);
    if (result case Error(:final error)) {
      debugPrint('Could not save the Celebrations setting: $error');
    }
  }

  @override
  Future<void> celebrate({RewardEvent? event, CodeLanguage? language}) async {
    final newBadges = language == null
        ? const <RewardBadge>[]
        : await _takeNewBadges(language);
    final celebration =
        decideCelebration(event: event, newBadges: newBadges, isOn: _isOn);
    if (celebration == null) return;
    _pending = celebration;
    notifyListeners();
  }

  /// Badges earned but not yet celebrated. They are marked celebrated even
  /// when celebrations are off, so switching them on never replays old
  /// ones. If the celebrated set can't be read, nothing is new (rather than
  /// everything, every time).
  Future<List<RewardBadge>> _takeNewBadges(CodeLanguage language) async {
    final line = await loadFinishLine(
      lessonRepository: _lessons,
      progressRepository: _progress,
      projectRepository: _projects,
      tourProgressRepository: _tours,
      language: language,
    );
    if (line == null) return const [];
    final celebratedResult = await _rewards.celebratedBadgeIds();
    if (celebratedResult case Error(:final error)) {
      debugPrint('Could not read the celebrated badges: $error');
      return const [];
    }
    final celebrated = (celebratedResult as Ok<Set<String>>).value;
    final fresh = [
      for (final badge in earnedBadges(line))
        if (!celebrated.contains(badge.id)) badge,
    ];
    if (fresh.isEmpty) return const [];
    final saved = await _rewards.markCelebrated({for (final b in fresh) b.id});
    if (saved case Error(:final error)) {
      debugPrint('Could not save the celebrated badges: $error');
    }
    return List.unmodifiable(fresh);
  }

  Future<Result<void>> _load() async {
    switch (await _rewards.celebrationsOn()) {
      case Ok(:final value):
        // A switch flipped while loading wins over the saved value.
        if (!_hasChosen && value != _isOn) {
          _isOn = value;
          notifyListeners();
        }
        return const Result.ok(null);
      case Error(:final error):
        return Result.error(error);
    }
  }
}
```

- [ ] **Step 12: Provide it app-wide**

`lib/config/dependencies.dart`: add the import `import '../ui/core/view_models/celebrations_viewmodel.dart';`, change the `appViewModels` doc comment to

```dart
/// View models that live above the router because every screen uses them.
/// Needs the theme, session, rewards, lesson, progress, project and tour
/// progress repositories provided above it, real or fake.
```

and add to its list, after the `SessionViewModel` provider:

```dart
      ChangeNotifierProvider(
        create: (context) => CelebrationsViewModel(
          rewardsRepository: context.read(),
          lessonRepository: context.read(),
          progressRepository: context.read(),
          projectRepository: context.read(),
          tourProgressRepository: context.read(),
        ),
      ),
```

(`testApp` already provides every one of these, the rewards since Task 2.)

- [ ] **Step 13: Run the tests and analyze**

Run: `dart format lib/ui/core/lesson_progress.dart lib/ui/core/finish_line_loader.dart lib/ui/core/celebrations/celebration.dart lib/ui/core/view_models/celebrations_viewmodel.dart lib/config/dependencies.dart test/testing/reward_fakes.dart test/ui/core/finish_line_loader_test.dart test/ui/core/celebration_test.dart test/ui/core/celebrations_viewmodel_test.dart && flutter test && flutter analyze`
Expected: every test passes (the whole suite, because every app test now builds `CelebrationsViewModel`); `No issues found!`

- [ ] **Step 14: Commit**

```bash
git add lib/ui/core/lesson_progress.dart lib/ui/core/finish_line_loader.dart lib/ui/core/celebrations/celebration.dart lib/ui/core/view_models/celebrations_viewmodel.dart lib/config/dependencies.dart test/testing/reward_fakes.dart test/ui/core/finish_line_loader_test.dart test/ui/core/celebration_test.dart test/ui/core/celebrations_viewmodel_test.dart
git commit -m "feat: decide which celebration to show, one badge at a time"
```

---

### Task 7: The celebration overlay, the toast and the host

**Files:**
- Create: `lib/ui/core/celebrations/celebration_overlay.dart`, `lib/ui/core/celebrations/celebration_host.dart`
- Modify: `lib/routing/routes.dart`, `lib/routing/router.dart`
- Test: `test/ui/core/celebration_overlay_test.dart`, `test/ui/core/celebration_host_test.dart`

**Interfaces:**
- Consumes: `Celebration`, `CelebrationStyle` (Task 6); `CelebrationsViewModel` (`takePending`, `celebrate`) (Task 6); `Codey`, `CodeyMood`, `codeyPoseOf` (Task 4); `AppPalette`; `SemanticsService.sendAnnouncement`.
- Produces:
  - `const Duration overlayShowsFor = Duration(milliseconds: 2500); const Duration toastShowsFor = Duration(seconds: 2);`
  - `class CelebrationHandle { bool get isShowing; void dismiss(); }`
  - `abstract final class CelebrationOverlay { static CelebrationHandle show(BuildContext context, Celebration celebration, {VoidCallback? onAction}); }`
  - Keys: `celebration-overlay` (the scrim), `celebration-toast`, `celebration-title`, `celebration-action`, `celebration-close`.
  - `class CelebrationHost extends StatefulWidget { const CelebrationHost({required Widget child, Key? key}); }` (its action pushes `Routes.finished`)
  - `Routes.finished = '/finished'`
  - The router's tab shell is wrapped: `CelebrationHost(child: AppShell(navigationShell: shell))`.

- [ ] **Step 1: Write the failing overlay test**

`test/ui/core/celebration_overlay_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/badge.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration_overlay.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/core/ui/codey.dart';

Future<void> _show(
  WidgetTester tester,
  Celebration celebration, {
  VoidCallback? onAction,
  bool reduceMotion = false,
}) async {
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(ThemeChoice.fallback),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: child!,
    ),
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          key: const ValueKey('celebrate'),
          onPressed: () =>
              CelebrationOverlay.show(context, celebration, onAction: onAction),
          child: const Text('Celebrate'),
        ),
      ),
    ),
  ));
  await tester.tap(find.byKey(const ValueKey('celebrate')));
  await tester.pump();
}

Finder get _title => find.byKey(const ValueKey('celebration-title'));

CodeyMood _mood(WidgetTester tester) =>
    tester.widget<Codey>(find.byType(Codey)).mood;

void main() {
  final lesson = Celebration.forEvent(RewardEvent.lessonCompleted);

  testWidgets('an overlay shows the celebrating CODEy and announces its title',
      (tester) async {
    await _show(tester, lesson);

    expect(find.text('Lesson complete!'), findsOneWidget);
    expect(_mood(tester), CodeyMood.celebrating);
    expect(tester.takeAnnouncements().map((a) => a.message),
        ['Lesson complete!']);
  });

  testWidgets('it goes away by itself after 2.5 seconds', (tester) async {
    await _show(tester, lesson);

    await tester.pump(const Duration(milliseconds: 2400));
    expect(_title, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(_title, findsNothing);
  });

  testWidgets('a tap dismisses it early', (tester) async {
    await _show(tester, lesson);

    await tester.tap(find.byKey(const ValueKey('celebration-overlay')));
    await tester.pump();

    expect(_title, findsNothing);
  });

  testWidgets('a toast shows a happy CODEy and goes after 2 seconds',
      (tester) async {
    await _show(tester, Celebration.forEvent(RewardEvent.quizPassed));

    expect(find.byKey(const ValueKey('celebration-toast')), findsOneWidget);
    expect(find.text('Quiz passed'), findsOneWidget);
    expect(_mood(tester), CodeyMood.happy);

    await tester.pump(toastShowsFor);
    await tester.pumpAndSettle();
    expect(_title, findsNothing);
  });

  testWidgets('the Finished badge waits for the learner and runs its action',
      (tester) async {
    var opened = 0;
    await _show(tester, Celebration.forBadge(RewardBadge.finished),
        onAction: () => opened++);

    await tester.pump(const Duration(seconds: 10));
    expect(find.text('Badge: Finished'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('celebration-action')));
    await tester.pumpAndSettle();

    expect(opened, 1);
    expect(_title, findsNothing);
  });

  testWidgets('Close dismisses it without the action', (tester) async {
    var opened = 0;
    await _show(tester, Celebration.forBadge(RewardBadge.finished),
        onAction: () => opened++);

    await tester.tap(find.byKey(const ValueKey('celebration-close')));
    await tester.pumpAndSettle();

    expect(opened, 0);
    expect(_title, findsNothing);
  });

  testWidgets('with reduced motion CODEy holds still; the title is announced',
      (tester) async {
    await _show(tester, lesson, reduceMotion: true);
    await tester.pump(const Duration(milliseconds: 500));

    final paint = tester.widget<CustomPaint>(find.descendant(
        of: find.byType(Codey), matching: find.byType(CustomPaint)));
    expect(codeyPoseOf(paint).progress, 0);
    expect(tester.takeAnnouncements().map((a) => a.message),
        ['Lesson complete!']);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/ui/core/celebration_overlay_test.dart`
Expected: FAIL, `celebration_overlay.dart` doesn't exist.

- [ ] **Step 3: Write the overlay and the toast**

`lib/ui/core/celebrations/celebration_overlay.dart`:

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../themes/app_palette.dart';
import '../ui/codey.dart';
import 'celebration.dart';

const Duration overlayShowsFor = Duration(milliseconds: 2500);
const Duration toastShowsFor = Duration(seconds: 2);

const double _overlayCodeySize = 120;
const double _toastCodeySize = 40;
const double _cardMaxWidth = 360;
const double _cardRadius = 24;

/// Keeps the toast above the bottom navigation bar.
const double _toastBottomGap = 96;
const Color _scrim = Color(0x8A000000);

/// A celebration on screen.
class CelebrationHandle {
  CelebrationHandle._();

  OverlayEntry? _entry;

  bool get isShowing => _entry != null;

  /// Takes the celebration away; later calls do nothing.
  void dismiss() {
    final entry = _entry;
    _entry = null;
    entry?.remove();
  }
}

abstract final class CelebrationOverlay {
  /// Shows [celebration] above everything, as an overlay entry rather than
  /// a route, so navigation is untouched, and announces its title to screen
  /// readers. An overlay goes after [overlayShowsFor] and a toast after
  /// [toastShowsFor], or on a tap. One with an action (the Finished badge's
  /// "View certificate") stays until the learner acts or closes it, so no
  /// one has to beat a timer to press it; [onAction] runs after it closes.
  static CelebrationHandle show(
    BuildContext context,
    Celebration celebration, {
    VoidCallback? onAction,
  }) {
    final handle = CelebrationHandle._();
    final entry = OverlayEntry(
      builder: (_) => switch (celebration.style) {
        CelebrationStyle.overlay => _OverlayCard(
            celebration: celebration,
            onDismiss: handle.dismiss,
            onAction: onAction,
          ),
        CelebrationStyle.toast =>
          _Toast(celebration: celebration, onDismiss: handle.dismiss),
      },
    );
    handle._entry = entry;
    Overlay.of(context, rootOverlay: true).insert(entry);
    unawaited(SemanticsService.sendAnnouncement(
      View.of(context),
      celebration.title,
      Directionality.of(context),
    ));
    return handle;
  }
}

/// Calls [onDismiss] after [after]; never when [after] is null.
class _AutoDismiss extends StatefulWidget {
  const _AutoDismiss({
    required this.after,
    required this.onDismiss,
    required this.child,
  });

  final Duration? after;
  final VoidCallback onDismiss;
  final Widget child;

  @override
  State<_AutoDismiss> createState() => _AutoDismissState();
}

class _AutoDismissState extends State<_AutoDismiss> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.after case final after?) {
      _timer = Timer(after, widget.onDismiss);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// A solid card in the theme's mid background colour, which every palette's
/// text reaches WCAG AA against (glass over a scrim would not).
class _SolidCard extends StatelessWidget {
  const _SolidCard({required this.padding, required this.child});

  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Material(
      color: palette.bgMid,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_cardRadius),
        side: BorderSide(color: palette.glassBorder),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _OverlayCard extends StatelessWidget {
  const _OverlayCard({
    required this.celebration,
    required this.onDismiss,
    required this.onAction,
  });

  final Celebration celebration;
  final VoidCallback onDismiss;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final action = celebration.actionLabel;
    return _AutoDismiss(
      after: action == null ? overlayShowsFor : null,
      onDismiss: onDismiss,
      child: GestureDetector(
        key: const ValueKey('celebration-overlay'),
        behavior: HitTestBehavior.opaque,
        onTap: onDismiss,
        child: ColoredBox(
          color: _scrim,
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _cardMaxWidth),
                  child: _SolidCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Codey(
                          mood: CodeyMood.celebrating,
                          size: _overlayCodeySize,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          celebration.title,
                          key: const ValueKey('celebration-title'),
                          textAlign: TextAlign.center,
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: palette.text,
                          ),
                        ),
                        if (action != null) ...[
                          const SizedBox(height: 20),
                          FilledButton(
                            key: const ValueKey('celebration-action'),
                            onPressed: () {
                              onDismiss();
                              onAction?.call();
                            },
                            child: Text(action),
                          ),
                          TextButton(
                            key: const ValueKey('celebration-close'),
                            onPressed: onDismiss,
                            child: const Text('Close'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Toast extends StatelessWidget {
  const _Toast({required this.celebration, required this.onDismiss});

  final Celebration celebration;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return _AutoDismiss(
      after: toastShowsFor,
      onDismiss: onDismiss,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, _toastBottomGap),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _cardMaxWidth),
              child: GestureDetector(
                key: const ValueKey('celebration-toast'),
                onTap: onDismiss,
                child: _SolidCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Codey(
                          mood: CodeyMood.happy, size: _toastCodeySize),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          celebration.title,
                          key: const ValueKey('celebration-title'),
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: palette.text,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run it to see it pass**

Run: `flutter test test/ui/core/celebration_overlay_test.dart`
Expected: PASS (7 tests).

- [ ] **Step 5: Write the failing host test**

`test/ui/core/celebration_host_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/routing/routes.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration_host.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/core/view_models/celebrations_viewmodel.dart';

import '../../testing/fakes.dart';
import '../../testing/reward_fakes.dart';
import '../../testing/tour_fakes.dart';

const _lessonBadges = {'first-lesson', 'halfway', 'all-lessons'};

Future<CelebrationsViewModel> _pumpHost(
  WidgetTester tester, {
  required FakeRewardsRepository rewards,
  FakeTourProgressRepository? tours,
}) async {
  final celebrations = CelebrationsViewModel(
    rewardsRepository: rewards,
    lessonRepository: FakeLessonRepository(),
    progressRepository: FakeProgressRepository()
      ..saved['sample'] = Progress(
        lessonId: 'sample',
        sectionsViewed: const {'sample.intro', 'sample.code'},
        quizBestScore: 2,
        quizAttempts: 1,
        completedAt: DateTime.utc(2026, 9, 30, 12),
      ),
    projectRepository: FakeProjectRepository(),
    tourProgressRepository: tours ?? FakeTourProgressRepository(),
  );
  addTearDown(celebrations.dispose);
  final router = GoRouter(routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const CelebrationHost(
        child: Scaffold(body: Text('A tab')),
      ),
    ),
    GoRoute(
      path: Routes.finished,
      builder: (context, state) => const Scaffold(body: Text('Certificate')),
    ),
  ]);
  addTearDown(router.dispose);
  await tester.pumpWidget(ChangeNotifierProvider.value(
    value: celebrations,
    child: MaterialApp.router(
      theme: AppTheme.build(ThemeChoice.fallback),
      routerConfig: router,
    ),
  ));
  await tester.pumpAndSettle();
  return celebrations;
}

void main() {
  testWidgets('shows what the view model hands over', (tester) async {
    final celebrations = await _pumpHost(tester,
        rewards: FakeRewardsRepository(celebrated: {..._lessonBadges}));

    await celebrations.celebrate(
        event: RewardEvent.lessonCompleted, language: CodeLanguage.dart);
    await tester.pump();

    expect(find.text('Lesson complete!'), findsOneWidget);
    expect(celebrations.pending, isNull);
  });

  testWidgets('the Finished badge opens the certificate', (tester) async {
    final celebrations = await _pumpHost(
      tester,
      rewards: FakeRewardsRepository(celebrated: {..._lessonBadges}),
      tours: FakeTourProgressRepository(records: {
        'sample-project':
            const TourRecord(projectId: 'sample-project').finished(5),
      }),
    );

    await celebrations.celebrate(
        event: RewardEvent.tourCompleted, language: CodeLanguage.dart);
    await tester.pump();
    expect(find.text('Badge: Finished'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('celebration-action')));
    await tester.pumpAndSettle();

    expect(find.text('Certificate'), findsOneWidget);
    expect(find.text('Badge: Finished'), findsNothing);
  });

  testWidgets('switched off, nothing shows', (tester) async {
    final celebrations =
        await _pumpHost(tester, rewards: FakeRewardsRepository(isOn: false));

    await celebrations.celebrate(
        event: RewardEvent.lessonCompleted, language: CodeLanguage.dart);
    await tester.pump();

    expect(find.byKey(const ValueKey('celebration-overlay')), findsNothing);
  });
}
```

- [ ] **Step 6: Run it to see it fail**

Run: `flutter test test/ui/core/celebration_host_test.dart`
Expected: FAIL, `celebration_host.dart` doesn't exist and `Routes.finished` isn't defined.

- [ ] **Step 7: Write the host and the route name**

`lib/routing/routes.dart`, after `static const String progress = '/progress';`:

```dart
  /// The certificate, once the finish line is reached.
  static const String finished = '/finished';
```

`lib/ui/core/celebrations/celebration_host.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../routing/routes.dart';
import '../view_models/celebrations_viewmodel.dart';
import 'celebration_overlay.dart';

/// Shows each celebration [CelebrationsViewModel] hands over. It wraps the
/// tab shell, so the quiz, the tutor session and the tour celebrate without
/// knowing about overlays. A new celebration replaces one still showing.
class CelebrationHost extends StatefulWidget {
  const CelebrationHost({required this.child, super.key});

  final Widget child;

  @override
  State<CelebrationHost> createState() => _CelebrationHostState();
}

class _CelebrationHostState extends State<CelebrationHost> {
  late final CelebrationsViewModel _celebrations =
      context.read<CelebrationsViewModel>();
  CelebrationHandle? _showing;

  @override
  void initState() {
    super.initState();
    _celebrations.addListener(_showPending);
  }

  void _showPending() {
    if (!mounted) return;
    final celebration = _celebrations.takePending();
    if (celebration == null) return;
    _showing?.dismiss();
    _showing = CelebrationOverlay.show(
      context,
      celebration,
      onAction: () => GoRouter.of(context).push(Routes.finished),
    );
  }

  @override
  void dispose() {
    _celebrations.removeListener(_showPending);
    _showing?.dismiss();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
```

- [ ] **Step 8: Wrap the tab shell**

`lib/routing/router.dart`: add the import `import '../ui/core/celebrations/celebration_host.dart';` and change the `StatefulShellRoute.indexedStack` builder to:

```dart
          builder: (context, state, shell) =>
              CelebrationHost(child: AppShell(navigationShell: shell)),
```

- [ ] **Step 9: Run the tests and analyze**

Run: `dart format lib/ui/core/celebrations lib/routing/routes.dart lib/routing/router.dart test/ui/core/celebration_overlay_test.dart test/ui/core/celebration_host_test.dart && flutter test && flutter analyze`
Expected: every test passes (the shell tests too: the host only wraps it); `No issues found!`

- [ ] **Step 10: Commit**

```bash
git add lib/ui/core/celebrations lib/routing/routes.dart lib/routing/router.dart test/ui/core/celebration_overlay_test.dart test/ui/core/celebration_host_test.dart
git commit -m "feat: celebration overlay and toast with CODEy, shown over the tabs"
```

---

### Task 8: Celebrate what the learner does

**Files:**
- Modify: `lib/ui/quiz/view_models/quiz_viewmodel.dart`, `lib/ui/teacher/view_models/tutor_session_viewmodel.dart`, `lib/ui/extra_credit/view_models/tour_viewmodel.dart`, `lib/routing/router.dart`
- Test: `test/ui/quiz/quiz_celebration_test.dart`, `test/ui/teacher/tutor_session_celebration_test.dart`, `test/ui/extra_credit/tour_celebration_test.dart`, `test/ui/celebration_flow_test.dart`

**Interfaces:**
- Consumes: `CelebrationSink`, `RewardEvent` (Task 6); `FakeCelebrationSink`, `FakeRewardsRepository` (`test/testing/reward_fakes.dart`); `Progress.isCompleted`; `TourRecord.isFinished`; `testApp`.
- Produces (all new parameters optional, so every existing call still compiles):
  - `QuizViewModel({..., CelebrationSink? celebrations})`: after a saved attempt, `lessonCompleted` when this attempt completed the lesson for the first time, else `quizPassed` when it passed; nothing when it failed or didn't save.
  - `TutorSessionViewModel({..., CelebrationSink? celebrations})`: `tutorSessionFinished` when the end step is reached, once per session run.
  - `TourViewModel({..., CelebrationSink? celebrations, CodeLanguage? language})`: after `finish()`, `tourCompleted` the first time the tour is finished, else `event: null` (only newly earned badges, e.g. a retake that reaches half the points).
  - Every call passes the chosen language (`focus`, or the tour's `language`).
  - The router passes `celebrations: context.read<CelebrationsViewModel>()` to all three, and `language: session.language` to the tour.

- [ ] **Step 1: Write the failing view model tests**

`test/ui/quiz/quiz_celebration_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';
import 'package:reading_good_code/ui/quiz/view_models/quiz_viewmodel.dart';

import '../../testing/fakes.dart';
import '../../testing/reward_fakes.dart';

final _now = DateTime.utc(2026, 9, 30, 12);

const Progress _allRead = Progress(
  lessonId: 'sample',
  sectionsViewed: {'sample.intro', 'sample.code'},
  quizBestScore: null,
  quizAttempts: 0,
  completedAt: null,
);

Future<(QuizViewModel, FakeCelebrationSink)> _quiz(
  FakeProgressRepository progress,
) async {
  final sink = FakeCelebrationSink();
  final viewModel = QuizViewModel(
    lessonId: 'sample',
    lessonRepository: FakeLessonRepository(),
    progressRepository: progress,
    teacherRepository: FakeTeacherRepository(),
    focus: CodeLanguage.dart,
    clock: () => _now,
    celebrations: sink,
  );
  await Future<void>.delayed(Duration.zero);
  return (viewModel, sink);
}

Future<void> _answer(QuizViewModel viewModel, List<String> choiceIds) async {
  for (final id in choiceIds) {
    viewModel
      ..selectChoice(id)
      ..next();
  }
  await Future<void>.delayed(Duration.zero);
}

void main() {
  test('completing the lesson for the first time celebrates it', () async {
    final (viewModel, sink) =
        await _quiz(FakeProgressRepository()..saved['sample'] = _allRead);

    await _answer(viewModel, ['a', 'b']);

    expect(sink.calls, [
      (event: RewardEvent.lessonCompleted, language: CodeLanguage.dart),
    ]);
  });

  test('passing with sections still unread is a quiz pass', () async {
    final (viewModel, sink) = await _quiz(FakeProgressRepository());

    await _answer(viewModel, ['a', 'b']);

    expect(sink.calls, [
      (event: RewardEvent.quizPassed, language: CodeLanguage.dart),
    ]);
  });

  test('passing a lesson completed before is a quiz pass', () async {
    final done = _allRead.withQuizAttempt(2).markCompleted(_now);
    final (viewModel, sink) =
        await _quiz(FakeProgressRepository()..saved['sample'] = done);

    await _answer(viewModel, ['a', 'b']);

    expect(sink.calls.single.event, RewardEvent.quizPassed);
  });

  test('a failed attempt or a failed save celebrates nothing', () async {
    final (failed, failedSink) = await _quiz(FakeProgressRepository());
    await _answer(failed, ['b', 'a']);
    expect(failedSink.calls, isEmpty);

    final (unsaved, unsavedSink) =
        await _quiz(FakeProgressRepository()..failSaves = true);
    await _answer(unsaved, ['a', 'b']);
    expect(unsavedSink.calls, isEmpty);
  });
}
```

`test/ui/teacher/tutor_session_celebration_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';
import 'package:reading_good_code/ui/teacher/view_models/tutor_session_viewmodel.dart';

import '../../testing/fakes.dart';
import '../../testing/reward_fakes.dart';

/// Answers every question correctly until the end step.
void _walkToEnd(TutorSessionViewModel viewModel) {
  while (viewModel.currentStep is! EndStep) {
    switch (viewModel.currentStep!) {
      case SayStep():
        viewModel.continueOn();
      case AskStep(:final correctChoice):
        viewModel.choose(correctChoice);
      case EndStep():
        return;
    }
  }
}

void main() {
  test('reaching the end celebrates once per session run', () async {
    final sink = FakeCelebrationSink();
    final viewModel = TutorSessionViewModel(
      lessonId: 'sample',
      lessonRepository: FakeLessonRepository(),
      teacherRepository: FakeTeacherRepository(),
      tutorSessionRepository: FakeTutorSessionRepository(),
      focus: CodeLanguage.dart,
      celebrations: sink,
    );
    await Future<void>.delayed(Duration.zero);

    _walkToEnd(viewModel);
    await Future<void>.delayed(Duration.zero);

    expect(sink.calls, [
      (event: RewardEvent.tutorSessionFinished, language: CodeLanguage.dart),
    ]);

    viewModel.startOver();
    _walkToEnd(viewModel);
    await Future<void>.delayed(Duration.zero);

    expect(sink.calls, hasLength(1));
  });
}
```

`test/ui/extra_credit/tour_celebration_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';
import 'package:reading_good_code/ui/extra_credit/view_models/tour_viewmodel.dart';

import '../../testing/reward_fakes.dart';
import '../../testing/tour_fakes.dart';

Future<(TourViewModel, FakeCelebrationSink)> _tour(
  FakeTourProgressRepository tours,
) async {
  final sink = FakeCelebrationSink();
  final viewModel = TourViewModel(
    projectId: 'sample-project',
    projectRepository: FakeProjectRepository(),
    tourProgressRepository: tours,
    clock: () => DateTime.utc(2026, 9, 30, 12),
    celebrations: sink,
    language: CodeLanguage.python,
  );
  addTearDown(viewModel.dispose);
  await Future<void>.delayed(Duration.zero);
  return (viewModel, sink);
}

void main() {
  test('finishing a tour the first time celebrates it', () async {
    final (viewModel, sink) = await _tour(FakeTourProgressRepository());

    await viewModel.finish();

    expect(sink.calls, [
      (event: RewardEvent.tourCompleted, language: CodeLanguage.python),
    ]);
  });

  test('finishing it again only checks for new badges', () async {
    final (viewModel, sink) = await _tour(FakeTourProgressRepository(records: {
      'sample-project': const TourRecord(projectId: 'sample-project').finished(3),
    }));

    await viewModel.finish();

    expect(sink.calls, [(event: null, language: CodeLanguage.python)]);
  });
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/ui/quiz/quiz_celebration_test.dart test/ui/teacher/tutor_session_celebration_test.dart test/ui/extra_credit/tour_celebration_test.dart`
Expected: FAIL, `No named parameter with the name 'celebrations'` (and `'language'` for the tour).

- [ ] **Step 3: The quiz reports a completion or a pass**

`lib/ui/quiz/view_models/quiz_viewmodel.dart`: add the import `import '../../core/celebrations/celebration.dart';`, add `CelebrationSink? celebrations,` after `this.focus,` in the constructor with the initializer `_celebrations = celebrations`, the field

```dart
  final CelebrationSink? _celebrations;
```

and replace `_submit` with:

```dart
  Future<Result<Progress>> _submit() async {
    final lesson = _lesson;
    if (lesson == null) return Result.error(Exception('Quiz not loaded'));

    final progressResult = await _progressRepository.getProgress(lessonId);
    if (progressResult case Error(:final error)) return Result.error(error);

    final before = (progressResult as Ok<Progress>).value;
    var progress = before.withQuizAttempt(score);
    final allSectionsViewed = lesson
        .sectionsFor(focus)
        .every((s) => progress.sectionsViewed.contains(s.id));
    if (passed && allSectionsViewed) {
      progress = progress.markCompleted(_clock());
    }

    final saveResult = await _progressRepository.saveProgress(progress);
    if (saveResult case Error(:final error)) return Result.error(error);
    if (_rewardFor(before: before, after: progress) case final event?) {
      await _celebrations?.celebrate(event: event, language: focus);
    }
    return Result.ok(progress);
  }

  /// Completing the lesson outranks passing the quiz; a failed attempt
  /// celebrates nothing (it can't earn a badge either).
  RewardEvent? _rewardFor({required Progress before, required Progress after}) {
    if (!before.isCompleted && after.isCompleted) {
      return RewardEvent.lessonCompleted;
    }
    return passed ? RewardEvent.quizPassed : null;
  }
```

- [ ] **Step 4: The tutor session reports its end**

`lib/ui/teacher/view_models/tutor_session_viewmodel.dart`: add the import `import '../../core/celebrations/celebration.dart';`, add `CelebrationSink? celebrations,` after `this.focus,` with the initializer `_celebrations = celebrations`, the field `final CelebrationSink? _celebrations;`, and replace `_markFinished`:

```dart
  /// Saves that the session reached its end, then celebrates. A failed save
  /// is only logged: the learner has still finished, and the session
  /// carries on as usual. Once per run of this view model.
  Future<void> _markFinished() async {
    if (_markedFinished) return;
    _markedFinished = true;
    final result = await _tutorSessionRepository.markFinished(lessonId);
    if (result case Error(:final error)) {
      debugPrint('Could not save the finished tutor session: $error');
    }
    await _celebrations?.celebrate(
      event: RewardEvent.tutorSessionFinished,
      language: focus,
    );
  }
```

- [ ] **Step 5: The tour reports its first finish**

`lib/ui/extra_credit/view_models/tour_viewmodel.dart`: add the import `import '../../core/celebrations/celebration.dart';`, add to the constructor, after `AiTeacherRepository? aiTeacherRepository,`:

```dart
    CelebrationSink? celebrations,
    this.language,
```

with the initializer `_celebrations = celebrations`, the fields

```dart
  final CelebrationSink? _celebrations;

  /// The chosen language, for the badge check; null skips it.
  final CodeLanguage? language;
```

and replace `finish`:

```dart
  /// Ends the attempt: the project is done, and the score replaces the
  /// best only when it is higher. The first finish celebrates the tour; a
  /// retake only checks for newly earned badges.
  Future<void> finish() async {
    if (_isAtEnd) return;
    final record = _current;
    final isFirstFinish = !record.isFinished;
    _bestBefore = record.bestScore;
    _finalScore = _attempt.score;
    _record = record.finished(_attempt.score);
    _isAtEnd = true;
    notifyListeners();
    _logFailure(await _tours.saveRecord(_record!));
    await _celebrations?.celebrate(
      event: isFirstFinish ? RewardEvent.tourCompleted : null,
      language: language,
    );
  }
```

- [ ] **Step 6: Run the view model tests to see them pass**

Run: `flutter test test/ui/quiz test/ui/teacher test/ui/extra_credit`
Expected: PASS, new and existing.

- [ ] **Step 7: Wire the router**

`lib/routing/router.dart`: add the import `import '../ui/core/view_models/celebrations_viewmodel.dart';`; in the quiz route's `QuizViewModel(...)` and the tutor session route's `TutorSessionViewModel(...)`, after `focus: session.language,`:

```dart
                              celebrations:
                                  context.read<CelebrationsViewModel>(),
```

and in the tour route's `TourViewModel(...)`, after `aiTeacherRepository: context.read(),`:

```dart
                              celebrations:
                                  context.read<CelebrationsViewModel>(),
                              language: session.language,
```

- [ ] **Step 8: Write the failing flow test**

`test/ui/celebration_flow_test.dart`:

```dart
// Passing the quiz through the real router and screens, with Celebrations
// on: the overlay appears over the tabs and goes by itself.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/routing/routes.dart';

import '../testing/app.dart';
import '../testing/fakes.dart';
import '../testing/reward_fakes.dart';

const Progress _allRead = Progress(
  lessonId: 'sample',
  sectionsViewed: {'sample.intro', 'sample.code'},
  quizBestScore: null,
  quizAttempts: 0,
  completedAt: null,
);

Future<void> _openQuiz(WidgetTester tester, FakeRewardsRepository rewards) async {
  await tester.pumpWidget(testApp(
    session: FakeSessionRepository(language: CodeLanguage.dart),
    progress: FakeProgressRepository()..saved['sample'] = _allRead,
    rewards: rewards,
  ));
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(Scaffold).first))
      .go(Routes.quiz('sample'));
  await tester.pumpAndSettle();
}

Future<void> _tapNext(WidgetTester tester) async {
  final next = find.byKey(const ValueKey('next-question'));
  await tester.ensureVisible(next);
  await tester.pumpAndSettle();
  await tester.tap(next);
}

/// Answers both questions right; stops just after the last Next, before
/// any celebration has had time to go.
Future<void> _passQuiz(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('choice-a')));
  await tester.pumpAndSettle();
  await _tapNext(tester);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('choice-b')));
  await tester.pumpAndSettle();
  await _tapNext(tester);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('completing the only lesson celebrates its highest badge',
      (tester) async {
    await _openQuiz(tester, FakeRewardsRepository());

    await _passQuiz(tester);

    expect(find.text('Badge: All lessons'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Badge: All lessons'), findsNothing);
    expect(find.text('Passed. Nice work.'), findsOneWidget);
  });

  testWidgets('with its badges celebrated, it says Lesson complete!',
      (tester) async {
    await _openQuiz(
      tester,
      FakeRewardsRepository(
          celebrated: {'first-lesson', 'halfway', 'all-lessons'}),
    );

    await _passQuiz(tester);

    expect(find.text('Lesson complete!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('with Celebrations off, nothing shows', (tester) async {
    await _openQuiz(tester, FakeRewardsRepository(isOn: false));

    await _passQuiz(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('celebration-overlay')), findsNothing);
    expect(find.text('Passed. Nice work.'), findsOneWidget);
  });
}
```

- [ ] **Step 9: Run it**

Run: `flutter test test/ui/celebration_flow_test.dart`
Expected: PASS (3 tests). If it fails with no overlay, Step 7 was missed.

- [ ] **Step 10: Run everything and analyze**

Run: `dart format lib/ui/quiz/view_models/quiz_viewmodel.dart lib/ui/teacher/view_models/tutor_session_viewmodel.dart lib/ui/extra_credit/view_models/tour_viewmodel.dart lib/routing/router.dart test/ui/quiz/quiz_celebration_test.dart test/ui/teacher/tutor_session_celebration_test.dart test/ui/extra_credit/tour_celebration_test.dart test/ui/celebration_flow_test.dart && flutter test && flutter analyze`
Expected: every test passes; `No issues found!`

- [ ] **Step 11: Commit**

```bash
git add lib/ui/quiz/view_models/quiz_viewmodel.dart lib/ui/teacher/view_models/tutor_session_viewmodel.dart lib/ui/extra_credit/view_models/tour_viewmodel.dart lib/routing/router.dart test/ui/quiz/quiz_celebration_test.dart test/ui/teacher/tutor_session_celebration_test.dart test/ui/extra_credit/tour_celebration_test.dart test/ui/celebration_flow_test.dart
git commit -m "feat: celebrate lessons, quizzes, tutor sessions, tours and new badges"
```

---

### Task 9: The progress bar and badges on Progress and the landing page

**Files:**
- Create: `lib/ui/core/ui/finish_line_bar.dart`, `lib/ui/progress/widgets/badge_grid.dart`
- Modify: `lib/ui/progress/view_models/progress_viewmodel.dart`, `lib/ui/progress/widgets/progress_screen.dart`, `lib/ui/home/view_models/home_viewmodel.dart`, `lib/ui/home/widgets/home_screen.dart`, `lib/routing/router.dart`
- Test: `test/ui/core/finish_line_bar_test.dart`, `test/ui/progress/progress_finish_line_test.dart`, `test/ui/home/home_finish_line_test.dart`

**Interfaces:**
- Consumes: `FinishLine`, `RewardBadge` (Task 1); `loadFinishLine`, `loadQuestionCounts` (Task 6); `Routes.finished` (Task 7); `GlassPanel`, `AppPalette`; `testApp`, `setScreenSize`.
- Produces:
  - `class FinishLineBar extends StatelessWidget { const FinishLineBar({required int stepsDone, required int stepCount, Key? key}); }`: `<done> of <count> steps to the finish` over a progress bar; one semantics node with that label and a `<n>%` value.
  - `class BadgeGrid extends StatelessWidget { const BadgeGrid({required FinishLine line, Key? key}); }` and `class BadgeTile extends StatelessWidget { const BadgeTile({required RewardBadge badge, required bool isEarned, Key? key}); }` (key `badge-<id>`; earned lit in the accent colour with an award icon; not earned in the muted colour, with a lock icon and how to earn it)
  - `FinishLine? get finishLine` on `ProgressViewModel` (in its `language`, regardless of the "All languages" filter) and on `HomeViewModel`; null without a language or without the project repositories.
  - `HomeViewModel({..., ProjectRepository? projectRepository, TourProgressRepository? tourProgressRepository})`
  - Keys: `progress-finish-line`, `home-finish-line`, `view-certificate` (only once finished, it pushes `Routes.finished`).
  - The Progress bar sits after the summary, and the landing bar after the shortcut tiles, so nothing above them moves.

- [ ] **Step 1: Write the failing bar test**

`test/ui/core/finish_line_bar_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/core/ui/finish_line_bar.dart';

void main() {
  testWidgets('says how many steps are done, as text and as a bar',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(ThemeChoice.fallback),
      home: const Scaffold(
        body: FinishLineBar(
          key: ValueKey('bar'),
          stepsDone: 4,
          stepCount: 9,
        ),
      ),
    ));

    expect(find.text('4 of 9 steps to the finish'), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator));
    expect(bar.value, closeTo(4 / 9, 0.001));
    expect(
      tester.getSemantics(find.byKey(const ValueKey('bar'))),
      containsSemantics(label: '4 of 9 steps to the finish', value: '44%'),
    );
    semantics.dispose();
  });

  testWidgets('no steps is an empty bar, not a division by zero',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(ThemeChoice.fallback),
      home: const Scaffold(body: FinishLineBar(stepsDone: 0, stepCount: 0)),
    ));

    final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator));
    expect(bar.value, 0);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/ui/core/finish_line_bar_test.dart`
Expected: FAIL, `finish_line_bar.dart` doesn't exist.

- [ ] **Step 3: Write the bar**

`lib/ui/core/ui/finish_line_bar.dart`:

```dart
import 'package:flutter/material.dart';

import '../themes/app_palette.dart';
import 'glass_panel.dart';

const double _barHeight = 8;
const double _percent = 100;

/// "4 of 9 steps to the finish" over a progress bar, read by screen readers
/// as one line with a percentage.
class FinishLineBar extends StatelessWidget {
  const FinishLineBar({
    required this.stepsDone,
    required this.stepCount,
    super.key,
  });

  final int stepsDone;
  final int stepCount;

  String get _text => '$stepsDone of $stepCount steps to the finish';

  double get _fraction => stepCount == 0 ? 0 : stepsDone / stepCount;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      container: true,
      label: _text,
      value: '${(_fraction * _percent).round()}%',
      child: ExcludeSemantics(
        child: GlassPanel(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _text,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(_barHeight / 2),
                child: LinearProgressIndicator(
                  value: _fraction,
                  minHeight: _barHeight,
                  color: palette.accent,
                  backgroundColor: palette.track,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run it to see it pass**

Run: `flutter test test/ui/core/finish_line_bar_test.dart`
Expected: PASS.

- [ ] **Step 5: Write the failing Progress and landing tests**

`test/ui/progress/progress_finish_line_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/progress/view_models/progress_viewmodel.dart';
import 'package:reading_good_code/ui/progress/widgets/progress_screen.dart';

import '../../testing/app.dart';
import '../../testing/fakes.dart';
import '../../testing/tour_fakes.dart';

final _completed = Progress(
  lessonId: 'sample',
  sectionsViewed: const {'sample.intro', 'sample.code'},
  quizBestScore: 2,
  quizAttempts: 1,
  completedAt: DateTime.utc(2026, 9, 30, 12),
);

Future<ProgressViewModel> _loaded({
  CodeLanguage? language = CodeLanguage.dart,
  bool withProjects = true,
  bool lessonDone = false,
  bool toured = false,
}) async {
  final viewModel = ProgressViewModel(
    lessonRepository: FakeLessonRepository(),
    progressRepository: FakeProgressRepository()
      ..saved.addAll({if (lessonDone) 'sample': _completed}),
    projectRepository: withProjects ? FakeProjectRepository() : null,
    tourProgressRepository: withProjects
        ? FakeTourProgressRepository(records: {
            if (toured)
              'sample-project':
                  const TourRecord(projectId: 'sample-project').finished(5),
          })
        : null,
    language: language,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

Future<void> _pump(WidgetTester tester, ProgressViewModel viewModel) async {
  setScreenSize(tester, const Size(800, 2000));
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(ThemeChoice.fallback),
    home: ProgressScreen(viewModel: viewModel),
  ));
  await tester.pumpAndSettle();
}

void main() {
  test('counts the finish line in the chosen language', () async {
    final viewModel = await _loaded(lessonDone: true);

    expect(viewModel.finishLine!.stepsDone, 1);
    expect(viewModel.finishLine!.stepCount, 2);
  });

  test('the "All languages" filter leaves the finish line alone', () async {
    final viewModel = await _loaded(lessonDone: true);

    viewModel.setShowAll(true);

    expect(viewModel.finishLine!.stepCount, 2);
  });

  test('no finish line without a language or the project repositories',
      () async {
    expect((await _loaded(language: null)).finishLine, isNull);
    expect((await _loaded(withProjects: false)).finishLine, isNull);
  });

  testWidgets('shows the bar and all five badges, earned ones lit',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, await _loaded(lessonDone: true));

    expect(find.text('1 of 2 steps to the finish'), findsOneWidget);
    expect(find.text('Badges'), findsOneWidget);
    for (final id in [
      'first-lesson',
      'halfway',
      'all-lessons',
      'tour-guide',
      'finished',
    ]) {
      expect(find.byKey(ValueKey('badge-$id')), findsOneWidget);
    }
    expect(
      tester.getSemantics(find.byKey(const ValueKey('badge-first-lesson'))),
      containsSemantics(label: 'First lesson, earned'),
    );
    expect(
      find.text('Score at least half the points on every Extra credit tour.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('view-certificate')), findsNothing);
    semantics.dispose();
  });

  testWidgets('offers the certificate once finished', (tester) async {
    await _pump(tester, await _loaded(lessonDone: true, toured: true));

    expect(find.text('2 of 2 steps to the finish'), findsOneWidget);
    expect(find.byKey(const ValueKey('view-certificate')), findsOneWidget);
  });
}
```

`test/ui/home/home_finish_line_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/ui/home/view_models/home_viewmodel.dart';

import '../../testing/app.dart';
import '../../testing/fakes.dart';
import '../../testing/tour_fakes.dart';

Future<HomeViewModel> _loaded({CodeLanguage? focus = CodeLanguage.dart}) async {
  final viewModel = HomeViewModel(
    languageRepository: FakeLanguageRepository(),
    lessonRepository: FakeLessonRepository(),
    progressRepository: FakeProgressRepository(),
    sessionRepository: FakeSessionRepository(),
    projectRepository: FakeProjectRepository(),
    tourProgressRepository: FakeTourProgressRepository(),
    focus: focus,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  test('counts the finish line in the chosen language', () async {
    final viewModel = await _loaded();

    expect(viewModel.finishLine!.stepCount, 2);
    expect(viewModel.finishLine!.stepsDone, 0);
  });

  test('no finish line before a language is chosen', () async {
    expect((await _loaded(focus: null)).finishLine, isNull);
  });

  testWidgets('the landing page shows the bar once a language is chosen',
      (tester) async {
    await tester.pumpWidget(testApp(
      session: FakeSessionRepository(language: CodeLanguage.dart),
    ));
    await tester.pumpAndSettle();

    final bar = find.byKey(const ValueKey('home-finish-line'));
    await tester.scrollUntilVisible(bar, 100,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('0 of 2 steps to the finish'), findsOneWidget);
  });

  testWidgets('and not before', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('home-finish-line'), skipOffstage: false),
      findsNothing,
    );
  });
}
```

- [ ] **Step 6: Run them to see them fail**

Run: `flutter test test/ui/progress/progress_finish_line_test.dart test/ui/home/home_finish_line_test.dart`
Expected: FAIL: `finishLine` isn't defined; `HomeViewModel` has no `projectRepository`.

- [ ] **Step 7: The badges**

`lib/ui/progress/widgets/badge_grid.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../domain/models/badge.dart';
import '../../../domain/models/finish_line.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';

const double _tileWidth = 160;

/// All five badges: earned ones lit, the rest dimmed with how to earn them.
class BadgeGrid extends StatelessWidget {
  const BadgeGrid({required this.line, super.key});

  final FinishLine line;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Badges',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final badge in RewardBadge.values)
                BadgeTile(
                  key: ValueKey('badge-${badge.id}'),
                  badge: badge,
                  isEarned: badge.isEarnedBy(line),
                ),
            ],
          ),
        ],
      );
}

/// Dimmed means the muted text colour, which reaches WCAG AA in every
/// theme, rather than lowered opacity, which would not.
class BadgeTile extends StatelessWidget {
  const BadgeTile({required this.badge, required this.isEarned, super.key});

  final RewardBadge badge;
  final bool isEarned;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    // Semantics outermost, so the tile owns its node (and tests keyed on
    // the tile find it).
    return Semantics(
      container: true,
      label: isEarned
          ? '${badge.title}, earned'
          : '${badge.title}, not earned yet. ${badge.howToEarn}',
      child: ExcludeSemantics(
        child: SizedBox(
          width: _tileWidth,
          child: GlassPanel(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  isEarned ? Icons.emoji_events : Icons.lock_outline,
                  color: isEarned ? palette.accent : palette.muted,
                ),
                const SizedBox(height: 6),
                Text(
                  badge.title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isEarned ? palette.text : palette.muted,
                  ),
                ),
                if (!isEarned) ...[
                  const SizedBox(height: 4),
                  Text(
                    badge.howToEarn,
                    style: textTheme.bodySmall?.copyWith(color: palette.muted),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 8: The Progress page counts and shows the finish line**

`lib/ui/progress/view_models/progress_viewmodel.dart`: add the imports

```dart
import '../../../domain/models/finish_line.dart';
import '../../core/finish_line_loader.dart';
```

and remove `import '../../../domain/models/quiz.dart';`. Add, after the tutor session getters:

```dart
  FinishLine? _finishLine;

  /// The finish line in [language], whatever the "All languages" filter
  /// says; null without a language, without the project repositories, or
  /// when lessons or projects can't be read.
  FinishLine? get finishLine => _finishLine;
```

In `_load`, replace the question-count loop and its assignment with the shared helper, and load the finish line before notifying:

```dart
  Future<Result<void>> _load() async {
    final lessonsResult = await _lessonRepository.getLessons();
    if (lessonsResult case Error(:final error)) return Result.error(error);
    final lessons = (lessonsResult as Ok<List<Lesson>>).value;

    _lessons = lessons;
    _progress = await loadLessonProgress(_progressRepository, lessons);
    _questionCounts = await loadQuestionCounts(_lessonRepository, lessons);
    await _loadProjects();
    await _loadTutorSessions(lessons);
    await _loadFinishLine();
    notifyListeners();
    return const Result.ok(null);
  }
```

and add after `_loadTutorSessions`:

```dart
  Future<void> _loadFinishLine() async {
    final language = this.language;
    final projects = _projectRepository;
    final tours = _tourProgressRepository;
    if (language == null || projects == null || tours == null) return;
    _finishLine = await loadFinishLine(
      lessonRepository: _lessonRepository,
      progressRepository: _progressRepository,
      projectRepository: projects,
      tourProgressRepository: tours,
      language: language,
    );
  }
```

`lib/ui/progress/widgets/progress_screen.dart`: add the imports

```dart
import '../../core/ui/finish_line_bar.dart';
import 'badge_grid.dart';
```

and in `_ProgressBody.build`, between `const SizedBox(height: 16),` (after `_Summary`) and `if (report.rows.isEmpty)`:

```dart
        if (viewModel.finishLine case final line?) ...[
          FinishLineBar(
            key: const ValueKey('progress-finish-line'),
            stepsDone: line.stepsDone,
            stepCount: line.stepCount,
          ),
          const SizedBox(height: 16),
          BadgeGrid(line: line),
          if (line.isFinished) ...[
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                key: const ValueKey('view-certificate'),
                onPressed: () => context.push(Routes.finished),
                icon: const Icon(Icons.workspace_premium_outlined),
                label: const Text('View certificate'),
              ),
            ),
          ],
          const SizedBox(height: 16),
        ],
```

- [ ] **Step 9: The landing page shows the bar**

`lib/ui/home/view_models/home_viewmodel.dart`: add the imports

```dart
import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/tour_progress/tour_progress_repository.dart';
import '../../../domain/models/finish_line.dart';
import '../../core/finish_line_loader.dart';
```

add to the constructor, after `required SessionRepository sessionRepository,`:

```dart
    ProjectRepository? projectRepository,
    TourProgressRepository? tourProgressRepository,
```

with the initializers `_projectRepository = projectRepository, _tourProgressRepository = tourProgressRepository`, the fields

```dart
  final ProjectRepository? _projectRepository;
  final TourProgressRepository? _tourProgressRepository;

  FinishLine? _finishLine;

  /// The finish line in [focus]; null before a language is chosen.
  FinishLine? get finishLine => _finishLine;
```

in `_load`, just before `notifyListeners();`:

```dart
    _finishLine = await _loadFinishLine();
```

and the method:

```dart
  Future<FinishLine?> _loadFinishLine() async {
    final language = focus;
    final projects = _projectRepository;
    final tours = _tourProgressRepository;
    if (language == null || projects == null || tours == null) return null;
    return loadFinishLine(
      lessonRepository: _lessonRepository,
      progressRepository: _progressRepository,
      projectRepository: projects,
      tourProgressRepository: tours,
      language: language,
    );
  }
```

`lib/ui/home/widgets/home_screen.dart`: add the import `import '../../core/ui/finish_line_bar.dart';` and, in `_HomeBodyState.build`, right after the `ShortcutTiles(...)` child:

```dart
        if (widget.viewModel.finishLine case final line?) ...[
          const SizedBox(height: 14),
          FinishLineBar(
            key: const ValueKey('home-finish-line'),
            stepsDone: line.stepsDone,
            stepCount: line.stepCount,
          ),
        ],
```

`lib/routing/router.dart`, in the home route's `HomeViewModel(...)`, after `sessionRepository: context.read(),`:

```dart
              projectRepository: context.read(),
              tourProgressRepository: context.read(),
```

- [ ] **Step 10: Run the tests and analyze**

Run: `dart format lib/ui/core/ui/finish_line_bar.dart lib/ui/progress lib/ui/home lib/routing/router.dart test/ui/core/finish_line_bar_test.dart test/ui/progress/progress_finish_line_test.dart test/ui/home/home_finish_line_test.dart && flutter test && flutter analyze`
Expected: every test passes, including the existing Progress, landing and app flow tests (the new parts sit below what they look at); `No issues found!`

- [ ] **Step 11: Commit**

```bash
git add lib/ui/core/ui/finish_line_bar.dart lib/ui/progress lib/ui/home lib/routing/router.dart test/ui/core/finish_line_bar_test.dart test/ui/progress/progress_finish_line_test.dart test/ui/home/home_finish_line_test.dart
git commit -m "feat: finish line progress bar and badges on Progress and the landing page"
```

---

### Task 10: The certificate (`/finished`)

**Files:**
- Create: `lib/utils/long_date.dart`, `lib/ui/certificate/view_models/certificate_viewmodel.dart`, `lib/ui/certificate/widgets/certificate_screen.dart`
- Modify: `lib/routing/router.dart`
- Test: `test/utils/long_date_test.dart`, `test/ui/certificate/certificate_test.dart`, `test/ui/certificate_flow_test.dart`

**Interfaces:**
- Consumes: `loadFinishLine` (Task 6); `AppConfigRepository`, `AppConfig`, `FakeAppConfigRepository` (Task 3); `Codey` (Task 4); `Routes.finished` (Task 7); the Progress page's `view-certificate` button (Task 9); `openLink` and `LinkLauncher`, `FakeLinkLauncher`; `LoadStateView`, `GlassPanel`; `languageGate`.
- Produces:
  - `String longDate(DateTime when)`: `30 September 2026`, by the local calendar.
  - `class CertificateViewModel extends ChangeNotifier { CertificateViewModel({required LessonRepository lessonRepository, required ProgressRepository progressRepository, required ProjectRepository projectRepository, required TourProgressRepository tourProgressRepository, required AppConfigRepository appConfigRepository, CodeLanguage? language}); Command0<void> load; CodeLanguage? language; FinishLine? get finishLine; bool get isFinished; DateTime? get finishedAt; String? get premiumUrl; String get title; }`
  - `class CertificateScreen extends StatelessWidget { const CertificateScreen({required CertificateViewModel viewModel, Key? key}); }`
  - Keys: `certificate-title`, `certificate-date`, `get-codemas-ai`, `certificate-not-yet`, `certificate-see-progress`.
  - A top-level `GoRoute(path: Routes.finished)`. Not in `languageGate`'s open list, so without a language it redirects home.

- [ ] **Step 1: Write the failing date test**

`test/utils/long_date_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/utils/long_date.dart';

void main() {
  test('day, month name and year, by the local calendar', () {
    expect(longDate(DateTime(2026, 9, 30, 12)), '30 September 2026');
    expect(longDate(DateTime(2027, 1, 1)), '1 January 2027');
    expect(longDate(DateTime(2026, 12, 31, 23, 59)), '31 December 2026');
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/utils/long_date_test.dart`
Expected: FAIL, `long_date.dart` doesn't exist.

- [ ] **Step 3: Write it**

`lib/utils/long_date.dart`:

```dart
const List<String> _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// "30 September 2026", by the local calendar. The app has no intl
/// package, and a certificate wants the whole month name.
String longDate(DateTime when) {
  final local = when.toLocal();
  return '${local.day} ${_monthNames[local.month - 1]} ${local.year}';
}
```

- [ ] **Step 4: Run it to see it pass**

Run: `flutter test test/utils/long_date_test.dart`
Expected: PASS.

- [ ] **Step 5: Write the failing certificate tests**

`test/ui/certificate/certificate_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:reading_good_code/domain/models/app_config.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/ui/certificate/view_models/certificate_viewmodel.dart';
import 'package:reading_good_code/ui/certificate/widgets/certificate_screen.dart';
import 'package:reading_good_code/ui/core/links/link_launcher.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/core/ui/codey.dart';
import 'package:reading_good_code/utils/long_date.dart';

import '../../testing/fakes.dart';
import '../../testing/reward_fakes.dart';
import '../../testing/tour_fakes.dart';

const _premium = 'https://example.com/codemas-ai';
final _finishedAt = DateTime.utc(2026, 9, 30, 12);

Future<CertificateViewModel> _loaded({
  bool finished = true,
  String? premiumUrl,
  CodeLanguage? language = CodeLanguage.dart,
}) async {
  final viewModel = CertificateViewModel(
    lessonRepository: FakeLessonRepository(),
    progressRepository: FakeProgressRepository()
      ..saved['sample'] = Progress(
        lessonId: 'sample',
        sectionsViewed: const {'sample.intro', 'sample.code'},
        quizBestScore: 2,
        quizAttempts: 1,
        completedAt: _finishedAt,
      ),
    projectRepository: FakeProjectRepository(),
    tourProgressRepository: FakeTourProgressRepository(records: {
      if (finished)
        'sample-project':
            const TourRecord(projectId: 'sample-project').finished(5),
    }),
    appConfigRepository: FakeAppConfigRepository(
        config: AppConfig(premiumUrl: premiumUrl)),
    language: language,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

Future<FakeLinkLauncher> _pump(
  WidgetTester tester,
  CertificateViewModel viewModel,
) async {
  final links = FakeLinkLauncher();
  await tester.pumpWidget(Provider<LinkLauncher>.value(
    value: links,
    child: MaterialApp(
      theme: AppTheme.build(ThemeChoice.fallback),
      home: CertificateScreen(viewModel: viewModel),
    ),
  ));
  await tester.pumpAndSettle();
  return links;
}

void main() {
  test('finished: the language, the date and no premium URL yet', () async {
    final viewModel = await _loaded();

    expect(viewModel.isFinished, isTrue);
    expect(viewModel.finishedAt, _finishedAt);
    expect(viewModel.title, 'You finished CodeMas in Dart');
    expect(viewModel.premiumUrl, isNull);
  });

  test('not finished, or no language: no certificate', () async {
    expect((await _loaded(finished: false)).isFinished, isFalse);
    final noLanguage = await _loaded(language: null);
    expect(noLanguage.isFinished, isFalse);
    expect(noLanguage.finishLine, isNull);
  });

  test('reads the premium URL from the app config', () async {
    expect((await _loaded(premiumUrl: _premium)).premiumUrl, _premium);
  });

  testWidgets('shows the celebrating CODEy, the language and the date',
      (tester) async {
    await _pump(tester, await _loaded());

    expect(find.text('You finished CodeMas in Dart'), findsOneWidget);
    expect(find.text('Finished on ${longDate(_finishedAt)}'), findsOneWidget);
    expect(tester.widget<Codey>(find.byType(Codey)).mood,
        CodeyMood.celebrating);
    expect(find.text('Get CodeMas AI'), findsNothing);
  });

  testWidgets('Get CodeMas AI opens the premium URL', (tester) async {
    final links = await _pump(tester, await _loaded(premiumUrl: _premium));

    await tester.tap(find.byKey(const ValueKey('get-codemas-ai')));
    await tester.pumpAndSettle();

    expect(links.opened, [_premium]);
  });

  testWidgets('before the finish line it says how far there is to go',
      (tester) async {
    await _pump(tester, await _loaded(finished: false));

    expect(find.text('Not at the finish line yet'), findsOneWidget);
    expect(find.text('1 of 2 steps to the finish'), findsOneWidget);
    expect(find.byKey(const ValueKey('certificate-title')), findsNothing);
  });
}
```

`test/ui/certificate_flow_test.dart`:

```dart
// The certificate through the real router: from the Progress page, and
// closed to anyone without a language.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/routing/router.dart';
import 'package:reading_good_code/routing/routes.dart';

import '../testing/app.dart';
import '../testing/fakes.dart';
import '../testing/tour_fakes.dart';

void _openAt(WidgetTester tester, String location) {
  tester.binding.platformDispatcher.defaultRouteNameTestValue = location;
  addTearDown(
      tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
}

void main() {
  test('the certificate needs a language', () {
    expect(Routes.finished, '/finished');
    expect(languageGate(language: null, location: Routes.finished), '/');
    expect(
      languageGate(language: CodeLanguage.dart, location: Routes.finished),
      isNull,
    );
  });

  testWidgets('View certificate on Progress opens it, and Back returns',
      (tester) async {
    _openAt(tester, Routes.progress);
    await tester.pumpWidget(testApp(
      session: FakeSessionRepository(language: CodeLanguage.dart),
      progress: FakeProgressRepository()
        ..saved['sample'] = Progress(
          lessonId: 'sample',
          sectionsViewed: const {'sample.intro', 'sample.code'},
          quizBestScore: 2,
          quizAttempts: 1,
          completedAt: DateTime.utc(2026, 9, 30, 12),
        ),
      tours: FakeTourProgressRepository(records: {
        'sample-project':
            const TourRecord(projectId: 'sample-project').finished(5),
      }),
    ));
    await tester.pumpAndSettle();

    final button = find.byKey(const ValueKey('view-certificate'));
    await tester.scrollUntilVisible(button, 100,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.text('You finished CodeMas in Dart'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Progress'), findsOneWidget);
  });

  testWidgets('without a language /finished goes home', (tester) async {
    _openAt(tester, Routes.finished);
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    expect(find.text('What do you want to learn?'), findsOneWidget);
  });
}
```

- [ ] **Step 6: Run them to see them fail**

Run: `flutter test test/ui/certificate/certificate_test.dart test/ui/certificate_flow_test.dart`
Expected: FAIL, the certificate files don't exist.

- [ ] **Step 7: Write the view model**

`lib/ui/certificate/view_models/certificate_viewmodel.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../../data/repositories/app_config/app_config_repository.dart';
import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/progress/progress_repository.dart';
import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/tour_progress/tour_progress_repository.dart';
import '../../../domain/models/app_config.dart';
import '../../../domain/models/finish_line.dart';
import '../../../domain/models/lesson.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../core/finish_line_loader.dart';

/// The certificate: whether the finish line is reached in [language], when,
/// and where "Get CodeMas AI" leads, if anywhere yet.
class CertificateViewModel extends ChangeNotifier {
  CertificateViewModel({
    required LessonRepository lessonRepository,
    required ProgressRepository progressRepository,
    required ProjectRepository projectRepository,
    required TourProgressRepository tourProgressRepository,
    required AppConfigRepository appConfigRepository,
    this.language,
  })  : _lessons = lessonRepository,
        _progress = progressRepository,
        _projects = projectRepository,
        _tours = tourProgressRepository,
        _appConfig = appConfigRepository {
    load = Command0(_load)..execute();
  }

  final LessonRepository _lessons;
  final ProgressRepository _progress;
  final ProjectRepository _projects;
  final TourProgressRepository _tours;
  final AppConfigRepository _appConfig;

  /// The chosen language; the router only opens this page with one.
  final CodeLanguage? language;

  late final Command0<void> load;

  FinishLine? _finishLine;
  FinishLine? get finishLine => _finishLine;

  AppConfig _config = AppConfig.none;

  bool get isFinished => _finishLine?.isFinished ?? false;

  DateTime? get finishedAt => _finishLine?.finishedAt;

  /// Where "Get CodeMas AI" leads; null shows no button.
  String? get premiumUrl => _config.premiumUrl;

  String get title =>
      'You finished CodeMas in ${language?.label ?? 'your language'}';

  Future<Result<void>> _load() async {
    final language = this.language;
    if (language != null) {
      _finishLine = await loadFinishLine(
        lessonRepository: _lessons,
        progressRepository: _progress,
        projectRepository: _projects,
        tourProgressRepository: _tours,
        language: language,
      );
    }
    _config = switch (await _appConfig.getConfig()) {
      Ok(:final value) => value,
      Error() => AppConfig.none,
    };
    notifyListeners();
    return const Result.ok(null);
  }
}
```

- [ ] **Step 8: Write the screen**

`lib/ui/certificate/widgets/certificate_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../../utils/long_date.dart';
import '../../core/links/link_launcher.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/codey.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../view_models/certificate_viewmodel.dart';

const double _certificateCodeySize = 140;
const double _notYetCodeySize = 80;
const double _maxWidth = 480;

class CertificateScreen extends StatelessWidget {
  const CertificateScreen({required this.viewModel, super.key});

  final CertificateViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Certificate'),
          leading: BackButton(
            onPressed: () =>
                context.canPop() ? context.pop() : context.go(Routes.progress),
          ),
        ),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          builder: (context) => ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: GlassPanel(
                    padding: const EdgeInsets.all(24),
                    child: viewModel.isFinished
                        ? _Certificate(viewModel: viewModel)
                        : _NotYet(viewModel: viewModel),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _Certificate extends StatelessWidget {
  const _Certificate({required this.viewModel});

  final CertificateViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final finishedAt = viewModel.finishedAt;
    final premiumUrl = viewModel.premiumUrl;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Codey(
            mood: CodeyMood.celebrating, size: _certificateCodeySize),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text(
            viewModel.title,
            key: const ValueKey('certificate-title'),
            textAlign: TextAlign.center,
            style:
                textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        if (finishedAt != null) ...[
          const SizedBox(height: 8),
          Text(
            'Finished on ${longDate(finishedAt)}',
            key: const ValueKey('certificate-date'),
            style: textTheme.titleMedium?.copyWith(color: palette.muted),
          ),
        ],
        const SizedBox(height: 12),
        Text(
          'Every lesson passed with 80% or more, and every Extra credit '
          'tour at half its points or more.',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: palette.muted),
        ),
        if (premiumUrl != null) ...[
          const SizedBox(height: 24),
          FilledButton.icon(
            key: const ValueKey('get-codemas-ai'),
            onPressed: () => openLink(context, premiumUrl),
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Get CodeMas AI'),
          ),
        ],
      ],
    );
  }
}

class _NotYet extends StatelessWidget {
  const _NotYet({required this.viewModel});

  final CertificateViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final line = viewModel.finishLine;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Codey(mood: CodeyMood.idle, size: _notYetCodeySize),
        const SizedBox(height: 12),
        Text(
          'Not at the finish line yet',
          key: const ValueKey('certificate-not-yet'),
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (line != null) ...[
          const SizedBox(height: 8),
          Text('${line.stepsDone} of ${line.stepCount} steps to the finish'),
        ],
        const SizedBox(height: 20),
        FilledButton(
          key: const ValueKey('certificate-see-progress'),
          onPressed: () => context.go(Routes.progress),
          child: const Text('See your progress'),
        ),
      ],
    );
  }
}
```

- [ ] **Step 9: Add the route**

`lib/routing/router.dart`: add the imports

```dart
import '../ui/certificate/view_models/certificate_viewmodel.dart';
import '../ui/certificate/widgets/certificate_screen.dart';
```

and after the `Routes.progress` route:

```dart
        GoRoute(
          path: Routes.finished,
          builder: (context, state) => scopedScreen(
            state,
            create: (context) => CertificateViewModel(
              lessonRepository: context.read(),
              progressRepository: context.read(),
              projectRepository: context.read(),
              tourProgressRepository: context.read(),
              appConfigRepository: context.read(),
              language: session.language,
            ),
            builder: (context, viewModel) => CertificateScreen(
              viewModel: viewModel,
            ),
          ),
        ),
```

- [ ] **Step 10: Run the tests and analyze**

Run: `dart format lib/utils/long_date.dart lib/ui/certificate lib/routing/router.dart test/utils/long_date_test.dart test/ui/certificate/certificate_test.dart test/ui/certificate_flow_test.dart && flutter test && flutter analyze`
Expected: every test passes; `No issues found!`

- [ ] **Step 11: Commit**

```bash
git add lib/utils/long_date.dart lib/ui/certificate lib/routing/router.dart test/utils/long_date_test.dart test/ui/certificate/certificate_test.dart test/ui/certificate_flow_test.dart
git commit -m "feat: certificate at /finished with an optional Get CodeMas AI link"
```

---

### Task 11: The Celebrations switch, and the docs

**Files:**
- Modify: `lib/ui/settings/widgets/settings_screen.dart`, `docs/contract.md`, `README.md`
- Test: `test/ui/settings/celebrations_switch_test.dart`

**Interfaces:**
- Consumes: `CelebrationsViewModel` (`isOn`, `setOn`) (Task 6); `FakeRewardsRepository`; `testApp`; the `settings-button` key on the landing page.
- Produces: a `SwitchListTile` keyed `settings-celebrations`, titled `Celebrations`, in the Settings panel between Language and Reset progress. Contract sections "App config" and "Rewards"; README feature text.

- [ ] **Step 1: Write the failing test**

`test/ui/settings/celebrations_switch_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../testing/app.dart';
import '../../testing/reward_fakes.dart';

Finder get _switch => find.byKey(const ValueKey('settings-celebrations'));

Future<void> _openSettings(WidgetTester tester, FakeRewardsRepository rewards) async {
  await tester.pumpWidget(testApp(rewards: rewards));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('settings-button')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Celebrations is on by default and can be switched off',
      (tester) async {
    final rewards = FakeRewardsRepository();
    await _openSettings(tester, rewards);

    expect(find.text('Celebrations'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(_switch).value, isTrue);

    await tester.tap(_switch);
    await tester.pumpAndSettle();

    expect(tester.widget<SwitchListTile>(_switch).value, isFalse);
    expect(rewards.isOn, isFalse);
  });

  testWidgets('shows the saved choice', (tester) async {
    await _openSettings(tester, FakeRewardsRepository(isOn: false));

    expect(tester.widget<SwitchListTile>(_switch).value, isFalse);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/ui/settings/celebrations_switch_test.dart`
Expected: FAIL, no widget with the key `settings-celebrations`.

- [ ] **Step 3: Add the switch**

`lib/ui/settings/widgets/settings_screen.dart`: add the import `import '../../core/view_models/celebrations_viewmodel.dart';`; in `build`, after `final language = ...;`:

```dart
    final celebrations = context.watch<CelebrationsViewModel>();
```

and between the `settings-language` and `settings-reset` tiles:

```dart
                SwitchListTile(
                  key: const ValueKey('settings-celebrations'),
                  secondary: const Icon(Icons.celebration_outlined),
                  title: const Text('Celebrations'),
                  subtitle: const Text(
                    'CODEy cheers when you finish a lesson, a tour or earn '
                    'a badge',
                  ),
                  value: celebrations.isOn,
                  onChanged: celebrations.setOn,
                ),
```

- [ ] **Step 4: Run it to see it pass**

Run: `dart format lib/ui/settings/widgets/settings_screen.dart test/ui/settings/celebrations_switch_test.dart && flutter test test/ui/settings test/ui/app_flow_test.dart`
Expected: PASS, new and existing.

- [ ] **Step 5: Document the new data**

`docs/contract.md`: after the "Projects" section (before `## Progress`), add:

```markdown
## App config

File: `content/app.json`, a single object. It has its own `schemaVersion`,
separate from the content versions in the table above.

| Field | Type | Rules |
|---|---|---|
| `schemaVersion` | int | `1` |
| `premiumUrl` | string? | `null`, or an absolute `https` URL with a host. When set, the certificate shows "Get CodeMas AI", which opens it; `null` or anything else shows no button |

No other keys. `test/content/app_config_contract_test.dart` checks the file.
```

and at the end of the file:

```markdown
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
```

- [ ] **Step 6: Describe the feature in the README**

`README.md`, in "Features", after the "Extra credit: tours of real projects." bullet, add:

```markdown
- **CODEy and the finish line.** CODEy, a small robot drawn in code, sits
  with the teacher and cheers when you finish a lesson, pass a quiz,
  finish a tutor session or a tour, or earn one of five badges. A progress
  bar on the landing and Progress pages counts the steps to the finish line
  in your language: every lesson passed at 80% or more, and every Extra
  credit tour at half its points or more. Reaching it opens a certificate.
  With reduced motion on, CODEy holds still.
```

replace the "Progress." bullet with:

```markdown
- **Progress.** Lessons done, sections read and your quiz average, for your
  language or all of them, plus the tutor sessions you've finished, the
  steps to the finish line and your badges.
```

and the "Settings." bullet with:

```markdown
- **Settings.** Theme, language, celebrations on or off, and progress reset,
  from the landing page or the gear icon.
```

- [ ] **Step 7: Commit**

```bash
git add lib/ui/settings/widgets/settings_screen.dart test/ui/settings/celebrations_switch_test.dart docs/contract.md README.md
git commit -m "feat: Celebrations switch in Settings; document app.json and rewards"
```

---

### Task 12: Final checks

**Files:** none new; fixes only if a check fails.

- [ ] **Step 1: The whole suite**

Run: `flutter test`
Expected: every test passes. Then run `git diff --name-status main -- test/ | grep '^M'`; expected: only `M test/testing/app.dart` (every other test change is a new file, so existing tests are untouched).

- [ ] **Step 2: Analyze and format**

Run: `flutter analyze && dart format --output=none --set-exit-if-changed lib/domain/models/quiz.dart lib/domain/models/finish_line.dart lib/domain/models/badge.dart lib/domain/models/app_config.dart lib/data/services lib/data/repositories/rewards lib/data/repositories/app_config lib/config lib/ui/core lib/ui/teacher lib/ui/quiz lib/ui/extra_credit/view_models/tour_viewmodel.dart lib/ui/progress lib/ui/home lib/ui/certificate lib/ui/settings lib/routing lib/utils/long_date.dart test/testing`
Expected: `No issues found!`; `0 changed`.

- [ ] **Step 3: Check it in the web app**

Run: `flutter run -d chrome` (sandbox disabled). With Chrome's DevTools open, check:

1. Landing page with no language: no progress bar. Pick Dart: `0 of N steps to the finish` shows below the shortcut tiles.
2. Open a lesson section's "Ask the teacher": an idle CODEy in the header; its eyes blink about every 3 s and the cursor blinks once a second.
3. Teacher tab, start a tutor session: CODEy beside the newest message; a right answer makes it happy (arc eyes, `> nice`) for about 1.5 s; a wrong one keeps it idle. At the end, a small `Session finished` toast.
4. Pass a quiz on a lesson whose sections are all read: an overlay with the hopping, waving CODEy and confetti, `Badge: First lesson` (the first time) or `Lesson complete!`; it goes by itself after about 2.5 s, or on a tap. Pass a quiz again: a `Quiz passed` toast.
5. Finish an Extra credit tour for the first time: `Tour complete!` (or a badge). Finish it again: no tour overlay.
6. Progress page: the bar, five badges (earned lit, the rest dimmed with how to earn them), no View certificate until finished.
7. Reach the finish line (every lesson at 80% or more, every tour at half its points): `Badge: Finished` stays until you press View certificate or Close; View certificate opens `/finished` with `You finished CodeMas in Dart` and the date. No "Get CodeMas AI" button while `premiumUrl` is null; set it to an https URL in `content/app.json`, hot restart, and the button opens it in a new tab; set it back to `null`.
8. Settings: switch Celebrations off, pass a quiz: no overlay or toast; the teacher's CODEy still shows. Reload the page: the switch is still off.
9. Settings, Reset progress, then pass a quiz: `Badge: First lesson` celebrates again.
10. Each of the four themes: CODEy's face is readable on its screen and its outline shows against the page.
11. Turn on the OS "reduce motion" setting (macOS: System Settings, Accessibility, Display, Reduce motion) and reload: CODEy holds still everywhere, including the overlay and the certificate; celebrations still appear and go.
12. With VoiceOver on: CODEy reads as "CODEy, idle" (or happy, celebrating), each celebration's title is announced, and every badge reads as earned or not with how to earn it.
13. Resize to a 390 px wide window: overlay, toast, badges and certificate fit with no horizontal scrolling.

- [ ] **Step 4: Commit any fixes**

If a check needed a fix, commit it with a `fix:` message naming what it fixed, e.g.:

```bash
git add <the files you fixed>
git commit -m "fix: keep the celebration toast above the bottom bar on small screens"
```

---

## Decisions this plan takes where the spec leaves room

- **The mascot is CODEy** (owner's change after the spec was approved): semantics labels `CODEy, <mood>`, widget `Codey` in `lib/ui/core/ui/codey.dart`, `enum CodeyMood`, private `_CodeyPainter`. Tests read the painter's pose through `@visibleForTesting codeyPoseOf(CustomPaint)`, so the painter stays private.
- **`RewardBadge`, not `Badge`:** Material already exports a `Badge` widget, and every widget file imports Material. The badge's display name is `title` because an enum's `name` is taken.
- **The certificate date is the latest lesson completion.** The spec says "the latest completion among its steps", but tours save no finish date and their saved format must not change, so only lesson steps carry one.
- **Every project is a tour step, whatever the chosen language**, as the spec's "each project" says; the Extra credit projects are Python, TypeScript and SQL while lessons cover ten languages.
- **A quiz with no known question count has a pass mark of 0**, so an unreadable quiz can't block the finish line forever; a lesson still needs `completedAt`, which only a passed quiz sets.
- **One celebration per event.** A newly earned badge takes the place of the lesson or tour overlay (as the spec says) and of a toast too; if several badges are new at once, the highest one shows and all of them are marked celebrated. Completing a lesson outranks passing its quiz.
- **Badges are marked celebrated even with Celebrations off**, so switching it back on never replays old badges. A failed read of the celebrated set celebrates no badge (rather than every badge, every time).
- **Toast lines are `Quiz passed` and `Session finished`**; the happy CODEy on the toast types `> nice`, which covers the spec's "happy toast, `> nice`".
- **The Finished badge's overlay waits for the learner** with "View certificate" and "Close": a button that vanishes after 2.5 s would fail WCAG 2.2.1 (Timing Adjustable). Every other overlay goes by itself after 2.5 s or on a tap, as the spec says.
- **`SemanticsService.sendAnnouncement`** replaces the spec's `SemanticsService.announce`, deprecated in Flutter 3.35 (analyze treats deprecations as issues).
- **Idle motion uses timers and a short blink, and a celebration plays once (2.4 s) and rests.** A repeating animation keeps frames scheduled, so `pumpAndSettle` in every existing test that opens the help sheet or a tutor session would time out. This also avoids a certificate that animates forever.
- **One CODEy beside the newest teacher line**, outside the live region, rather than one per message: one animation controller, and screen readers don't hear "CODEy, idle" with every message.
- **Celebrations mount on the tab shell** (`CelebrationHost` around `AppShell`): the quiz, tutor sessions and tours all live in tabs, and their view models stay free of UI code through the `CelebrationSink` interface.
- **`testApp` starts with Celebrations off** and new tests turn them on, so the existing flow tests (which pass quizzes and finish tours) run unchanged; no existing test file is edited, and new tests go in new files.
- **The progress bar sits after the Progress summary and after the landing page's shortcut tiles**, so existing tests that tap tiles or read the summary without scrolling still find them.
- **Celebration cards are solid `bgMid`**, not glass: glass over a dark scrim could fail contrast in the light theme. Unearned badges are dimmed with the muted text colour, not opacity, for the same reason.
- **CODEy's colours:** shell is the code background; the outline is dark on a light shell and the muted text colour on a dark one (so the shape reaches 3:1 on every page); the face is the first of accent, the "correct" blue and the top background colour to reach 4.5:1 on the always-dark screen (Sage Studio gets its light top background, the other themes their accent).
- **`content/app.json` has its own `schemaVersion` 1**, independent of the content versions 1 to 6; the contract gets its own section and a separate contract test file.
- **Reset progress keeps the Celebrations switch** (it is a setting, like the theme) and leaves tours alone, as it does today; a tour-derived badge (Tour guide) celebrates again after a reset.
- **A tutor session celebrates once per run of its view model**, the same guard that saves it once; starting over and finishing again in the same visit shows no second toast.
