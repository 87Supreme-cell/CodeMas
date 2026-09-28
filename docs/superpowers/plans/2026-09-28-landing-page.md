# CodeMas Landing Page Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rename the app to CodeMas and give it a branded splash plus a landing page with Continue, Recent, Progress, Resources and Settings shortcuts above the language grid.

**Architecture:** The single stored resume point becomes a capped list of resume points (`session.recent`), with pure domain helpers for list updates, resume placement and progress summaries. Two new top-level routes (`/recent`, `/progress`) sit beside `/settings`, outside the tab shell. The splash is one `SplashView` shown by the loading `MaterialApp` and then overlaid on the router app until a minimum time passes, when it fades out.

**Tech Stack:** Flutter (web), go_router, provider, shared_preferences, flutter_test.

**Spec:** `docs/superpowers/specs/2026-09-28-landing-page-design.md`

## Global Constraints

- User-visible app name: `CodeMas`. Dart package id stays `reading_good_code`; imports are `package:reading_good_code/...`.
- Splash tagline, exactly: `Learn to read code the way reviewers do`.
- `minSplashDuration` = 800 ms; `splashFadeDuration` = 300 ms; tests pass `Duration.zero`.
- `maxRecentLessons` = 5; storage key `session.recent`; legacy key `session.resume`.
- Immutable models and lists (`List.unmodifiable`, `@immutable`); view models are the only mutable state.
- `flutter analyze` treats infos as fatal. In doc comments, put `<placeholders>` in backticks.
- Flutter commands (`flutter test`, `flutter analyze`, `dart format`) must run with the Claude sandbox disabled (it blocks writes to Flutter's cache).
- Commit messages: `<type>: <description>` (feat, fix, refactor, docs, test, chore).

## File map

| File | Responsibility |
|---|---|
| `lib/domain/models/recent_lessons.dart` (new) | `maxRecentLessons`, `recentWith`, `recentWithout` |
| `lib/domain/models/resume_placement.dart` (new) | `ResumePlacement` (sealed), `placeResume`, `placeRecent` |
| `lib/domain/models/progress_report.dart` (new) | `LessonProgressRow`, `ProgressReport`, `buildProgressReport` |
| `lib/utils/relative_day.dart` (new) | `relativeDay` ("Today", "Yesterday", "Sep 25") |
| `lib/data/services/session_service.dart` | recent list storage, legacy fallback |
| `lib/data/repositories/session/*` | `getRecent`, `saveResumePoint`, `removeRecent`, `clearRecent` |
| `lib/ui/core/recent_lessons.dart` (new) | `loadPlacedRecent`: read, place, drop stale |
| `lib/ui/core/lesson_progress.dart` (new) | `loadLessonProgress`: progress for each lesson, tolerant of bad records |
| `lib/ui/core/ui/card_grid.dart` (new) | responsive card grid shared by tiles and language cards |
| `lib/ui/recent/**` (new) | Recent page view model + screen |
| `lib/ui/progress/**` (new) | Progress page view model + screen |
| `lib/ui/home/**` | landing: hero, Continue, tiles, grid |
| `lib/ui/splash/splash_view.dart` (new) | splash visual + durations |
| `lib/main.dart` | splash overlay, rename |
| `lib/routing/*` | new routes, gate |
| `web/index.html`, `web/manifest.json`, `README.md` | rename, static splash |

---

### Task 1: Rename the app to CodeMas

**Files:**
- Modify: `lib/main.dart:81`
- Modify: `lib/ui/home/widgets/home_screen.dart:25`
- Modify: `web/index.html`, `web/manifest.json`, `README.md:1`
- Test: `test/ui/app_flow_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces: app title `CodeMas`.

- [ ] **Step 1: Write the failing test** — append inside `main()` in `test/ui/app_flow_test.dart`:

```dart
  testWidgets('the app is called CodeMas', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).title,
        'CodeMas');
    expect(find.text('CodeMas'), findsOneWidget);
  });
```

- [ ] **Step 2: Run it and see it fail**

Run: `flutter test test/ui/app_flow_test.dart --plain-name 'the app is called CodeMas'`
Expected: FAIL — title is `Reading Good Code`.

- [ ] **Step 3: Rename**

`lib/main.dart:81`: `const _title = 'CodeMas';`

`lib/ui/home/widgets/home_screen.dart:25`: `title: const Text('CodeMas'),`

`web/index.html`: `<meta name="apple-mobile-web-app-title" content="CodeMas">`, `<title>CodeMas</title>`, and `<meta name="description" content="CodeMas: a study app for learning to read good code.">`.

`web/manifest.json`: `"name": "CodeMas"`, `"short_name": "CodeMas"`, `"description": "CodeMas: a study app for learning to read good code."`.

`README.md`: line 1 `# CodeMas`; line 5 starts `CodeMas is a Flutter study app that teaches you to read code by showing one small task` (reflow the paragraph to ~78 columns).

- [ ] **Step 4: Run it and see it pass**

Run: `flutter test test/ui/app_flow_test.dart`
Expected: all PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/main.dart lib/ui/home/widgets/home_screen.dart web/index.html web/manifest.json README.md test/ui/app_flow_test.dart
git commit -m "feat: rename the app to CodeMas"
```

---

### Task 2: Store recent lessons instead of one resume point

**Files:**
- Create: `lib/domain/models/recent_lessons.dart`
- Modify: `lib/data/services/session_service.dart`
- Modify: `lib/data/repositories/session/session_repository.dart`, `session_repository_local.dart`
- Modify: `lib/ui/home/view_models/home_viewmodel.dart` (`_findResume`, `_clearResumePoint`)
- Modify: `lib/ui/settings/view_models/settings_viewmodel.dart`
- Modify: `test/testing/fakes.dart` (`FakeSessionRepository`)
- Test: `test/domain/models/recent_lessons_test.dart` (new), `test/data/services/session_service_test.dart`, `test/data/repositories/session_repository_local_test.dart` (new), `test/ui/home/home_viewmodel_test.dart`, `test/ui/settings/settings_viewmodel_test.dart`

**Interfaces:**
- Consumes: `ResumePoint` (`lessonId`, `sectionId`, `updatedAt`, `toJson`, `fromJson`).
- Produces:
  - `const int maxRecentLessons = 5;`
  - `List<ResumePoint> recentWith(List<ResumePoint> recent, ResumePoint point)`
  - `List<ResumePoint> recentWithout(List<ResumePoint> recent, String lessonId)`
  - `SessionService`: `Result<List<ResumePoint>> readRecent()`, `Future<Result<void>> writeRecent(List<ResumePoint>)`, `Future<Result<void>> clearRecent()` (replacing `readResume`/`writeResume`/`clearResume`)
  - `SessionRepository`: `Future<Result<List<ResumePoint>>> getRecent()`, `Future<Result<void>> saveResumePoint(ResumePoint)`, `Future<Result<void>> removeRecent(String lessonId)`, `Future<Result<void>> clearRecent()` (replacing `getResumePoint`/`clearResumePoint`)
  - `FakeSessionRepository`: `List<ResumePoint> recent`, getter `ResumePoint? resume` (= `recent.firstOrNull`), `bool failRecentRead`; constructor `FakeSessionRepository({CodeLanguage? language, ResumePoint? resume, List<ResumePoint>? recent})`.

- [ ] **Step 1: Write the failing domain test** — `test/domain/models/recent_lessons_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/recent_lessons.dart';
import 'package:reading_good_code/domain/models/resume_point.dart';

ResumePoint _point(String lessonId, {String section = 'intro', int day = 1}) =>
    ResumePoint(
      lessonId: lessonId,
      sectionId: '$lessonId.$section',
      updatedAt: DateTime.utc(2026, 9, day),
    );

void main() {
  test('puts the newest point first', () {
    final recent = recentWith([_point('a')], _point('b'));

    expect(recent.map((p) => p.lessonId), ['b', 'a']);
  });

  test('keeps one entry per lesson, moving it to the front', () {
    final recent = recentWith(
      [_point('a'), _point('b')],
      _point('b', section: 'code', day: 2),
    );

    expect(recent.map((p) => p.lessonId), ['b', 'a']);
    expect(recent.first.sectionId, 'b.code');
  });

  test('keeps at most maxRecentLessons', () {
    var recent = <ResumePoint>[];
    for (var i = 0; i < maxRecentLessons + 2; i++) {
      recent = recentWith(recent, _point('l$i'));
    }

    expect(recent, hasLength(maxRecentLessons));
    expect(recent.first.lessonId, 'l${maxRecentLessons + 1}');
  });

  test('removes the entry for one lesson', () {
    final recent = recentWithout([_point('a'), _point('b')], 'a');

    expect(recent.map((p) => p.lessonId), ['b']);
  });

  test('returns lists that cannot be changed', () {
    expect(() => recentWith(const [], _point('a')).add(_point('b')),
        throwsUnsupportedError);
  });
}
```

- [ ] **Step 2: Run it and see it fail**

Run: `flutter test test/domain/models/recent_lessons_test.dart`
Expected: FAIL — `recent_lessons.dart` not found.

- [ ] **Step 3: Implement** — `lib/domain/models/recent_lessons.dart`:

```dart
import 'resume_point.dart';

/// How many lessons the Recent list keeps.
const int maxRecentLessons = 5;

/// [recent] with [point] first, replacing any earlier entry for the same
/// lesson, trimmed to [maxRecentLessons]. Newest first.
List<ResumePoint> recentWith(List<ResumePoint> recent, ResumePoint point) =>
    List.unmodifiable([
      point,
      ...recent.where((p) => p.lessonId != point.lessonId),
    ].take(maxRecentLessons));

/// [recent] without the entry for [lessonId].
List<ResumePoint> recentWithout(List<ResumePoint> recent, String lessonId) =>
    List.unmodifiable(recent.where((p) => p.lessonId != lessonId));
```

- [ ] **Step 4: Run it and see it pass**

Run: `flutter test test/domain/models/recent_lessons_test.dart` — Expected: PASS.

- [ ] **Step 5: Replace the service tests** — in `test/data/services/session_service_test.dart`, replace the three resume tests ('has no language or resume point at first', 'reads back the resume point it wrote, and clears it', 'returns an error for a corrupt resume point') with:

```dart
  test('has no language or recent lessons at first', () async {
    final service = await _serviceWith({});

    expect(service.readLanguage(), isNull);
    expect((service.readRecent() as Ok<List<ResumePoint>>).value, isEmpty);
  });

  test('reads back the recent lessons it wrote, and clears them', () async {
    final service = await _serviceWith({});
    final other = ResumePoint(
      lessonId: 'errors',
      sectionId: 'errors.intro',
      updatedAt: DateTime.utc(2026, 9, 26),
    );

    await service.writeRecent([point, other]);
    expect((service.readRecent() as Ok<List<ResumePoint>>).value,
        [point, other]);

    await service.clearRecent();
    expect((service.readRecent() as Ok<List<ResumePoint>>).value, isEmpty);
  });

  test('reads a resume point saved by an older build as a one-entry list',
      () async {
    final service = await _serviceWith({
      'session.resume': jsonEncode(point.toJson()),
    });

    expect((service.readRecent() as Ok<List<ResumePoint>>).value, [point]);
  });

  test('drops the older resume point once the list is written', () async {
    final service = await _serviceWith({
      'session.resume': jsonEncode(point.toJson()),
    });

    await service.writeRecent(const []);

    expect((service.readRecent() as Ok<List<ResumePoint>>).value, isEmpty);
  });

  test('returns an error for a corrupt list', () async {
    for (final raw in ['{not json', '{"a": 1}', '[1]', '[{"lessonId": 3}]']) {
      final service = await _serviceWith({'session.recent': raw});

      expect(service.readRecent(), isA<Error<List<ResumePoint>>>(),
          reason: raw);
    }
  });

  test('returns an error for a corrupt older resume point', () async {
    final service = await _serviceWith({'session.resume': '{not json'});

    expect(service.readRecent(), isA<Error<List<ResumePoint>>>());
  });

  test('clearing also removes an older resume point', () async {
    final service = await _serviceWith({'session.resume': '{not json'});

    await service.clearRecent();

    expect((service.readRecent() as Ok<List<ResumePoint>>).value, isEmpty);
  });
```

Add `import 'dart:convert';` at the top.

- [ ] **Step 6: Run them and see them fail**

Run: `flutter test test/data/services/session_service_test.dart`
Expected: FAIL — `readRecent` not defined.

- [ ] **Step 7: Implement the service** — in `lib/data/services/session_service.dart`, replace `_resumeKey` and the three resume methods:

```dart
const String _languageKey = 'session.language';
const String _recentKey = 'session.recent';

/// Where builds before the Recent list kept their one resume point. Read
/// as a one-entry list until the first write, which removes it.
const String _legacyResumeKey = 'session.resume';

/// Stores the chosen language and the recent lessons via shared_preferences.
/// Neither holds personal data, so they're stored unencrypted, like progress.
class SessionService {
```

```dart
  /// The recent lessons, newest first.
  Result<List<ResumePoint>> readRecent() {
    try {
      final raw = _prefs.getString(_recentKey);
      if (raw != null) return Result.ok(_decodeList(raw));
      final legacy = _prefs.getString(_legacyResumeKey);
      if (legacy == null) return const Result.ok([]);
      return Result.ok(List.unmodifiable([_decodePoint(jsonDecode(legacy))]));
    } on FormatException catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<void>> writeRecent(List<ResumePoint> recent) async {
    final saved = await _saved(
      _prefs.setString(
        _recentKey,
        jsonEncode([for (final point in recent) point.toJson()]),
      ),
      'recent lessons',
    );
    if (saved case Error()) return saved;
    return _saved(_prefs.remove(_legacyResumeKey), 'recent lessons');
  }

  Future<Result<void>> clearRecent() async {
    final removed = await _saved(_prefs.remove(_recentKey), 'recent lessons');
    if (removed case Error()) return removed;
    return _saved(_prefs.remove(_legacyResumeKey), 'recent lessons');
  }

  List<ResumePoint> _decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List<Object?>) {
      throw const FormatException('Stored recent lessons are not a JSON list');
    }
    return List.unmodifiable(decoded.map(_decodePoint));
  }

  ResumePoint _decodePoint(Object? decoded) {
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Stored resume point is not a JSON object');
    }
    return ResumePoint.fromJson(decoded);
  }
```

- [ ] **Step 8: Run the service tests and see them pass**

Run: `flutter test test/data/services/session_service_test.dart` — Expected: PASS.

- [ ] **Step 9: Write the repository test** — `test/data/repositories/session_repository_local_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/repositories/session/session_repository_local.dart';
import 'package:reading_good_code/data/services/session_service.dart';
import 'package:reading_good_code/domain/models/resume_point.dart';
import 'package:reading_good_code/utils/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SessionRepositoryLocal> _repositoryWith(
    Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return SessionRepositoryLocal(
    sessionService: SessionService(await SharedPreferences.getInstance()),
  );
}

ResumePoint _point(String lessonId) => ResumePoint(
      lessonId: lessonId,
      sectionId: '$lessonId.intro',
      updatedAt: DateTime.utc(2026, 9, 28),
    );

Future<List<String>> _lessonIds(SessionRepositoryLocal repository) async =>
    [
      for (final p in ((await repository.getRecent()) as Ok<List<ResumePoint>>)
          .value)
        p.lessonId,
    ];

void main() {
  test('saving a resume point puts that lesson first', () async {
    final repository = await _repositoryWith({});

    await repository.saveResumePoint(_point('a'));
    await repository.saveResumePoint(_point('b'));
    await repository.saveResumePoint(_point('a'));

    expect(await _lessonIds(repository), ['a', 'b']);
  });

  test('removes one lesson, and clears them all', () async {
    final repository = await _repositoryWith({});
    await repository.saveResumePoint(_point('a'));
    await repository.saveResumePoint(_point('b'));

    await repository.removeRecent('a');
    expect(await _lessonIds(repository), ['b']);

    await repository.clearRecent();
    expect(await _lessonIds(repository), isEmpty);
  });

  test('saving over an unreadable list starts a fresh one', () async {
    final repository = await _repositoryWith({'session.recent': '{not json'});

    await repository.saveResumePoint(_point('a'));

    expect(await _lessonIds(repository), ['a']);
  });
}
```

- [ ] **Step 10: Change the repository** — `lib/data/repositories/session/session_repository.dart`:

```dart
import '../../../domain/models/lesson.dart';
import '../../../domain/models/resume_point.dart';
import '../../../utils/result.dart';

/// The single source of truth for the chosen language and recent lessons.
abstract class SessionRepository {
  /// The chosen language, or null before the first choice.
  Future<Result<CodeLanguage?>> getLanguage();

  Future<Result<void>> saveLanguage(CodeLanguage language);

  Future<Result<void>> clearLanguage();

  /// Lessons the learner opened, newest first, each with where they
  /// stopped. The first one is where to resume.
  Future<Result<List<ResumePoint>>> getRecent();

  /// Records [point] as the newest entry, replacing any earlier one for
  /// the same lesson.
  Future<Result<void>> saveResumePoint(ResumePoint point);

  /// Drops the entry for [lessonId], e.g. when that lesson no longer exists.
  Future<Result<void>> removeRecent(String lessonId);

  Future<Result<void>> clearRecent();
}
```

`lib/data/repositories/session/session_repository_local.dart` — replace the three resume methods and add the import `import '../../../domain/models/recent_lessons.dart';`:

```dart
  @override
  Future<Result<List<ResumePoint>>> getRecent() async =>
      _sessionService.readRecent();

  @override
  Future<Result<void>> saveResumePoint(ResumePoint point) =>
      _sessionService.writeRecent(recentWith(_readableRecent(), point));

  @override
  Future<Result<void>> removeRecent(String lessonId) =>
      _sessionService.writeRecent(recentWithout(_readableRecent(), lessonId));

  @override
  Future<Result<void>> clearRecent() => _sessionService.clearRecent();

  /// The stored list, or none if it can't be read, so a write replaces an
  /// unreadable value instead of failing on it forever.
  List<ResumePoint> _readableRecent() => switch (_sessionService.readRecent()) {
        Ok(:final value) => value,
        Error() => const [],
      };
```

- [ ] **Step 11: Update the fake** — replace `FakeSessionRepository` in `test/testing/fakes.dart` (add `import 'package:reading_good_code/domain/models/recent_lessons.dart';`):

```dart
class FakeSessionRepository implements SessionRepository {
  FakeSessionRepository({
    this.language,
    ResumePoint? resume,
    List<ResumePoint>? recent,
  }) : recent = recent ?? [if (resume != null) resume];

  CodeLanguage? language;

  /// Newest first, like the real list.
  List<ResumePoint> recent;

  /// Where the learner would resume: the newest entry.
  ResumePoint? get resume => recent.firstOrNull;

  bool failSaves = false;

  /// Makes [getRecent] fail, as if the stored list were unreadable.
  bool failRecentRead = false;

  @override
  Future<Result<CodeLanguage?>> getLanguage() async => Result.ok(language);

  @override
  Future<Result<void>> saveLanguage(CodeLanguage language) async {
    if (failSaves) return Result.error(Exception('save failed'));
    this.language = language;
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> clearLanguage() async {
    language = null;
    return const Result.ok(null);
  }

  @override
  Future<Result<List<ResumePoint>>> getRecent() async => failRecentRead
      ? Result.error(const FormatException('unreadable recent lessons'))
      : Result.ok(List.unmodifiable(recent));

  @override
  Future<Result<void>> saveResumePoint(ResumePoint point) async {
    if (failSaves) return Result.error(Exception('save failed'));
    recent = recentWith(recent, point);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> removeRecent(String lessonId) async {
    recent = recentWithout(recent, lessonId);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> clearRecent() async {
    recent = const [];
    return const Result.ok(null);
  }
}
```

- [ ] **Step 12: Update the callers**

`lib/ui/settings/view_models/settings_viewmodel.dart` — doc comment and last line:

```dart
  /// Clears every lesson's progress and the recent lessons. The theme and
  /// the chosen language stay.
  late final Command0<void> resetProgress;

  Future<Result<void>> _resetProgress() async {
    final result = await _progressRepository.resetAll();
    if (result case Error(:final error)) return Result.error(error);
    return _sessionRepository.clearRecent();
  }
```

`lib/ui/home/view_models/home_viewmodel.dart` — replace `_findResume` and `_clearResumePoint` (Task 3 replaces this again with shared placement; this keeps the build green):

```dart
  /// The newest recent lesson, placed among the sections the learner
  /// focuses on. A section folded away for [focus] (e.g. after switching
  /// language) resumes at the nearest focused section before it, or the
  /// first one, and the stored point is kept for when the focus changes
  /// back. A point whose lesson or section no longer exists is dropped, and
  /// an unreadable list cleared, so the card never leads nowhere.
  Future<ResumeItem?> _findResume(List<Lesson> lessons) async {
    final recentResult = await _sessionRepository.getRecent();
    if (recentResult case Error(:final error)) {
      debugPrint('Unreadable recent lessons, clearing them: $error');
      _logFailure(await _sessionRepository.clearRecent(), 'clear them');
      return null;
    }
    final point = (recentResult as Ok<List<ResumePoint>>).value.firstOrNull;
    if (point == null) return null;

    final lesson = lessons.where((l) => l.id == point.lessonId).firstOrNull;
    final savedIndex =
        lesson?.sections.indexWhere((s) => s.id == point.sectionId) ?? -1;
    if (lesson == null || savedIndex < 0) {
      _logFailure(await _sessionRepository.removeRecent(point.lessonId),
          'drop a stale resume point');
      return null;
    }

    final focused = lesson.sectionsFor(focus);
    if (focused.isEmpty) return null;
    final section = lesson.sections
        .take(savedIndex + 1)
        .lastWhere(focused.contains, orElse: () => focused.first);
    return (
      lesson: lesson,
      sectionId: section.id,
      sectionNumber: focused.indexOf(section) + 1,
      sectionCount: focused.length,
    );
  }

  void _logFailure(Result<void> result, String what) {
    if (result case Error(:final error)) {
      debugPrint('Could not $what: $error');
    }
  }
```

- [ ] **Step 13: Update the tests that used the old API**

In `test/ui/home/home_viewmodel_test.dart`, test 'drops an unreadable resume point': rename to `'clears an unreadable recent list'` and change `..failResumeRead = true;` to `..failRecentRead = true;`.

In `test/ui/settings/settings_viewmodel_test.dart`: rename the test to `'reset clears progress and the recent lessons, nothing else'`.

- [ ] **Step 14: Run the whole suite**

Run: `flutter analyze && flutter test`
Expected: `No issues found!` and all tests pass.

- [ ] **Step 15: Commit**

```bash
git add lib/domain/models/recent_lessons.dart lib/data lib/ui/home/view_models/home_viewmodel.dart lib/ui/settings/view_models/settings_viewmodel.dart test
git commit -m "feat: keep the last five lessons opened instead of one resume point"
```

---

### Task 3: Share resume placement and count recent lessons on home

**Files:**
- Create: `lib/domain/models/resume_placement.dart`
- Create: `lib/ui/core/recent_lessons.dart`
- Modify: `lib/ui/home/view_models/home_viewmodel.dart`, `lib/ui/home/widgets/home_screen.dart` (`_ResumeCard` type)
- Test: `test/domain/models/resume_placement_test.dart` (new), `test/ui/home/home_viewmodel_test.dart`

**Interfaces:**
- Consumes: `SessionRepository.getRecent/removeRecent/clearRecent` (Task 2); `Lesson.sectionsFor(CodeLanguage?)`, `Lesson.sections`.
- Produces:
  - `sealed class ResumePlacement`; `final class PlacedResume extends ResumePlacement { Lesson lesson; String sectionId; int sectionNumber; int sectionCount; }`; `final class ResumeGone`; `final class ResumeHidden`
  - `ResumePlacement placeResume(ResumePoint point, List<Lesson> lessons, CodeLanguage? focus)`
  - `typedef PlacedRecent = ({ResumePoint point, PlacedResume placed});`
  - `({List<PlacedRecent> placed, List<String> goneLessonIds}) placeRecent(List<ResumePoint> recent, List<Lesson> lessons, CodeLanguage? focus)`
  - `Future<List<PlacedRecent>> loadPlacedRecent(SessionRepository session, List<Lesson> lessons, CodeLanguage? focus)`
  - `HomeViewModel.resume` is now `PlacedResume?`; new `int get recentCount`. The `ResumeItem` typedef is deleted.

- [ ] **Step 1: Write the failing domain test** — `test/domain/models/resume_placement_test.dart` (the cases move here from the home tests):

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/resume_placement.dart';
import 'package:reading_good_code/domain/models/resume_point.dart';

import '../../testing/fakes.dart';

ResumePoint _pointAt(String sectionId, {String lessonId = 'sample'}) =>
    ResumePoint(
      lessonId: lessonId,
      sectionId: sectionId,
      updatedAt: DateTime.utc(2026),
    );

void main() {
  const lessons = [sampleLesson];

  test('places a point among the focused sections', () {
    final placed = placeResume(_pointAt('sample.code'), lessons,
        CodeLanguage.dart) as PlacedResume;

    expect(placed.lesson.id, 'sample');
    expect(placed.sectionId, 'sample.code');
    expect(placed.sectionNumber, 2);
    expect(placed.sectionCount, 2);
  });

  test('moves a folded section back to the nearest focused one', () {
    final placed = placeResume(_pointAt('sample.python'), lessons,
        CodeLanguage.dart) as PlacedResume;

    expect(placed.sectionId, 'sample.code');
    expect(placed.sectionNumber, 2);
  });

  test('moves a folded first section to the first focused one', () {
    final lesson = Lesson(
      id: 'sample',
      order: 1,
      title: 'Sample lesson',
      summary: 'Python first.',
      quizId: 'sample',
      sections: [sampleLesson.sections[2], ...sampleLesson.sections.take(2)],
    );

    final placed = placeResume(_pointAt('sample.python'), [lesson],
        CodeLanguage.dart) as PlacedResume;

    expect(placed.sectionId, 'sample.intro');
    expect(placed.sectionNumber, 1);
  });

  test('reports a point whose lesson or section is gone', () {
    expect(placeResume(_pointAt('x.intro', lessonId: 'x'), lessons, null),
        isA<ResumeGone>());
    expect(placeResume(_pointAt('sample.gone'), lessons, null),
        isA<ResumeGone>());
  });

  test('hides a lesson with no sections for the focus', () {
    const lesson = Lesson(
      id: 'py',
      order: 1,
      title: 'Python only',
      summary: 'Only a good Python version.',
      quizId: 'py',
      sections: [
        Section(
          id: 'py.good',
          kind: SectionKind.code,
          title: 'Python',
          body: 'Good.',
          code: CodeExample(
            language: CodeLanguage.python,
            variant: CodeVariant.good,
            source: "print('hi')",
            expectedOutput: 'hi\n',
            explanation: 'Prints hi.',
          ),
        ),
      ],
    );

    expect(
      placeResume(_pointAt('py.good', lessonId: 'py'), [lesson],
          CodeLanguage.dart),
      isA<ResumeHidden>(),
    );
  });

  test('places a list in order and names the lessons that are gone', () {
    final result = placeRecent(
      [_pointAt('sample.intro'), _pointAt('x.intro', lessonId: 'x')],
      lessons,
      CodeLanguage.dart,
    );

    expect(result.placed.map((r) => r.placed.sectionId), ['sample.intro']);
    expect(result.goneLessonIds, ['x']);
  });
}
```

- [ ] **Step 2: Run it and see it fail**

Run: `flutter test test/domain/models/resume_placement_test.dart` — Expected: FAIL, file not found.

- [ ] **Step 3: Implement** — `lib/domain/models/resume_placement.dart`:

```dart
import 'package:flutter/foundation.dart';

import 'lesson.dart';
import 'resume_point.dart';

/// Where a saved [ResumePoint] lands among the sections a learner
/// focused on a language works through.
sealed class ResumePlacement {
  const ResumePlacement();
}

/// The point's lesson and section exist: resume at [sectionId], section
/// [sectionNumber] of [sectionCount] focused ones.
@immutable
final class PlacedResume extends ResumePlacement {
  const PlacedResume({
    required this.lesson,
    required this.sectionId,
    required this.sectionNumber,
    required this.sectionCount,
  });

  final Lesson lesson;
  final String sectionId;
  final int sectionNumber;
  final int sectionCount;
}

/// The point's lesson or section no longer exists; drop the point.
final class ResumeGone extends ResumePlacement {
  const ResumeGone();
}

/// The lesson has no sections for this focus; keep the point for when the
/// focus changes back, but show nothing.
final class ResumeHidden extends ResumePlacement {
  const ResumeHidden();
}

/// Places [point] for [focus]. A section folded away for [focus] (e.g.
/// after switching language) resumes at the nearest focused section
/// before it, or the first focused section.
ResumePlacement placeResume(
  ResumePoint point,
  List<Lesson> lessons,
  CodeLanguage? focus,
) {
  final lesson = lessons.where((l) => l.id == point.lessonId).firstOrNull;
  final savedIndex =
      lesson?.sections.indexWhere((s) => s.id == point.sectionId) ?? -1;
  if (lesson == null || savedIndex < 0) return const ResumeGone();

  final focused = lesson.sectionsFor(focus);
  if (focused.isEmpty) return const ResumeHidden();
  final section = lesson.sections
      .take(savedIndex + 1)
      .lastWhere(focused.contains, orElse: () => focused.first);
  return PlacedResume(
    lesson: lesson,
    sectionId: section.id,
    sectionNumber: focused.indexOf(section) + 1,
    sectionCount: focused.length,
  );
}

/// A recent-lessons entry with where it resumes.
typedef PlacedRecent = ({ResumePoint point, PlacedResume placed});

/// [recent] placed for [focus], in order, and the lessons that are gone so
/// the caller can drop them. Hidden entries are in neither list.
({List<PlacedRecent> placed, List<String> goneLessonIds}) placeRecent(
  List<ResumePoint> recent,
  List<Lesson> lessons,
  CodeLanguage? focus,
) {
  final placed = <PlacedRecent>[];
  final gone = <String>[];
  for (final point in recent) {
    switch (placeResume(point, lessons, focus)) {
      case final PlacedResume resume:
        placed.add((point: point, placed: resume));
      case ResumeGone():
        gone.add(point.lessonId);
      case ResumeHidden():
        continue;
    }
  }
  return (
    placed: List.unmodifiable(placed),
    goneLessonIds: List.unmodifiable(gone),
  );
}
```

- [ ] **Step 4: Run it and see it pass**

Run: `flutter test test/domain/models/resume_placement_test.dart` — Expected: PASS.

- [ ] **Step 5: Add the shared loader** — `lib/ui/core/recent_lessons.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../data/repositories/session/session_repository.dart';
import '../../domain/models/lesson.dart';
import '../../domain/models/resume_placement.dart';
import '../../domain/models/resume_point.dart';
import '../../utils/result.dart';

/// The learner's recent lessons placed for [focus], newest first. Drops
/// entries whose lesson or section no longer exists, and clears a list
/// that can't be read (logging either way), so nothing on screen leads
/// nowhere.
Future<List<PlacedRecent>> loadPlacedRecent(
  SessionRepository session,
  List<Lesson> lessons,
  CodeLanguage? focus,
) async {
  final recentResult = await session.getRecent();
  if (recentResult case Error(:final error)) {
    debugPrint('Unreadable recent lessons, clearing them: $error');
    _logFailure(await session.clearRecent(), 'clear the recent lessons');
    return const [];
  }
  final (:placed, :goneLessonIds) = placeRecent(
    (recentResult as Ok<List<ResumePoint>>).value,
    lessons,
    focus,
  );
  for (final lessonId in goneLessonIds) {
    _logFailure(
        await session.removeRecent(lessonId), 'drop recent lesson $lessonId');
  }
  return placed;
}

void _logFailure(Result<void> result, String what) {
  if (result case Error(:final error)) debugPrint('Could not $what: $error');
}
```

- [ ] **Step 6: Write the failing home test** — add to `test/ui/home/home_viewmodel_test.dart`:

```dart
  test('counts the recent lessons it can place', () async {
    final session = FakeSessionRepository(recent: [
      _pointAt('sample.intro'),
      ResumePoint(
        lessonId: 'gone',
        sectionId: 'gone.intro',
        updatedAt: DateTime.utc(2026),
      ),
    ]);

    final viewModel = await _loaded(session);

    expect(viewModel.recentCount, 1);
    expect(session.recent.map((p) => p.lessonId), ['sample']);
  });
```

Run: `flutter test test/ui/home/home_viewmodel_test.dart` — Expected: FAIL, `recentCount` not defined.

- [ ] **Step 7: Use it in the home view model** — in `lib/ui/home/view_models/home_viewmodel.dart`: delete the `ResumeItem` typedef, `_findResume` and `_logFailure`; remove the now-unused `resume_point.dart` import; add imports `../../../domain/models/resume_placement.dart` and `../../core/recent_lessons.dart`. Then:

```dart
  PlacedResume? _resume;

  /// Where to pick up again: the newest recent lesson that still places.
  PlacedResume? get resume => _resume;

  int _recentCount = 0;

  /// How many recent lessons the Recent page will list.
  int get recentCount => _recentCount;
```

and in `_load`, replace `_resume = await _findResume(lessons);` with:

```dart
    final recent = await loadPlacedRecent(_sessionRepository, lessons, focus);
    _resume = recent.firstOrNull?.placed;
    _recentCount = recent.length;
```

In `lib/ui/home/widgets/home_screen.dart`: add `import '../../../domain/models/resume_placement.dart';` and change `final ResumeItem resume;` in `_ResumeCard` to `final PlacedResume resume;`.

- [ ] **Step 8: Trim the home tests** — the placement cases now live in `resume_placement_test.dart`. In `test/ui/home/home_viewmodel_test.dart` keep 'shows where to resume, counting only the focused sections', 'has nothing to resume at first', 'drops a resume point whose lesson no longer exists', 'clears an unreadable recent list', the new count test and the two error tests. Delete 'resumes a folded section at the nearest focused one before it', 'resumes a folded first section at the first focused one' and 'drops a resume point whose section no longer exists'.

- [ ] **Step 9: Run the suite**

Run: `flutter analyze && flutter test` — Expected: no issues, all pass.

- [ ] **Step 10: Commit**

```bash
git add lib/domain/models/resume_placement.dart lib/ui/core/recent_lessons.dart lib/ui/home test
git commit -m "refactor: share resume placement and count recent lessons on home"
```

---

### Task 4: Progress report and relative days

**Files:**
- Create: `lib/domain/models/progress_report.dart`, `lib/utils/relative_day.dart`
- Create: `lib/ui/core/lesson_progress.dart`
- Modify: `test/testing/fakes.dart` (`FakeProgressRepository.failReads`)
- Test: `test/domain/models/progress_report_test.dart`, `test/utils/relative_day_test.dart`, `test/ui/core/lesson_progress_test.dart` (all new)

**Interfaces:**
- Consumes: `Progress` (`sectionsViewed`, `quizBestScore`, `quizAttempts`, `completedAt`, `isCompleted`, `Progress.empty`), `Lesson.languages`, `Lesson.sectionsFor`, `ProgressRepository.getProgress`.
- Produces:
  - `LessonProgressRow { Lesson lesson; int sectionsRead; int sectionCount; int? bestScore; int questionCount; int attempts; DateTime? completedAt; bool isCompleted; bool isStarted; }`
  - `ProgressReport { List<LessonProgressRow> rows; int lessonsDone; int sectionsRead; int sectionCount; bool hasAnyProgress; double? averageQuizPercent; }`
  - `ProgressReport buildProgressReport({required List<Lesson> lessons, required Map<String, Progress> progress, required Map<String, int> questionCounts, required CodeLanguage? focus})` — maps are keyed by lesson id.
  - `String relativeDay(DateTime when, DateTime now)`
  - `Future<Map<String, Progress>> loadLessonProgress(ProgressRepository repository, List<Lesson> lessons)`
  - `FakeProgressRepository.failReads` (bool): `getProgress` returns an error.

- [ ] **Step 1: Write the failing tests**

`test/domain/models/progress_report_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/progress_report.dart';

import '../../testing/fakes.dart';

void main() {
  final read = Progress(
    lessonId: 'sample',
    sectionsViewed: const {'sample.intro', 'sample.python'},
    quizBestScore: 1,
    quizAttempts: 2,
    completedAt: DateTime.utc(2026, 9, 27),
  );

  test('counts only the focused sections for a language', () {
    final report = buildProgressReport(
      lessons: const [sampleLesson],
      progress: {'sample': read},
      questionCounts: const {'sample': 2},
      focus: CodeLanguage.dart,
    );

    final row = report.rows.single;
    expect(row.sectionsRead, 1);
    expect(row.sectionCount, 2);
    expect(row.bestScore, 1);
    expect(row.attempts, 2);
    expect(row.isCompleted, isTrue);
    expect(report.lessonsDone, 1);
    expect(report.averageQuizPercent, 50);
  });

  test('counts every section with no focus', () {
    final report = buildProgressReport(
      lessons: const [sampleLesson],
      progress: {'sample': read},
      questionCounts: const {'sample': 2},
      focus: null,
    );

    expect(report.sectionsRead, 2);
    expect(report.sectionCount, 3);
  });

  test('leaves out lessons without the focused language', () {
    final report = buildProgressReport(
      lessons: const [sampleLesson],
      progress: const {},
      questionCounts: const {},
      focus: CodeLanguage.csharp,
    );

    expect(report.rows, isEmpty);
    expect(report.hasAnyProgress, isFalse);
  });

  test('has no quiz average before any attempt', () {
    final report = buildProgressReport(
      lessons: const [sampleLesson],
      progress: const {},
      questionCounts: const {'sample': 2},
      focus: null,
    );

    expect(report.rows.single.isStarted, isFalse);
    expect(report.averageQuizPercent, isNull);
  });
}
```

`test/utils/relative_day_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/utils/relative_day.dart';

void main() {
  final now = DateTime(2026, 9, 28, 9);

  test('names today and yesterday', () {
    expect(relativeDay(DateTime(2026, 9, 28, 0, 5), now), 'Today');
    expect(relativeDay(DateTime(2026, 9, 27, 23, 55), now), 'Yesterday');
  });

  test('shows a short date for older days', () {
    expect(relativeDay(DateTime(2026, 9, 25), now), 'Sep 25');
  });

  test('adds the year for another year', () {
    expect(relativeDay(DateTime(2025, 12, 31), now), 'Dec 31, 2025');
  });
}
```

`test/ui/core/lesson_progress_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/ui/core/lesson_progress.dart';

import '../../testing/fakes.dart';

void main() {
  test("loads each lesson's progress", () async {
    final repository = FakeProgressRepository()
      ..saved['sample'] = const Progress.empty('sample')
          .withSectionViewed('sample.intro');

    final progress = await loadLessonProgress(repository, const [sampleLesson]);

    expect(progress['sample']?.sectionsViewed, {'sample.intro'});
  });

  test('treats unreadable progress as none', () async {
    final repository = FakeProgressRepository()..failReads = true;

    final progress = await loadLessonProgress(repository, const [sampleLesson]);

    expect(progress, isEmpty);
  });
}
```

- [ ] **Step 2: Run them and see them fail**

Run: `flutter test test/domain/models/progress_report_test.dart test/utils/relative_day_test.dart test/ui/core/lesson_progress_test.dart`
Expected: FAIL, files not found.

- [ ] **Step 3: Implement**

`lib/domain/models/progress_report.dart`:

```dart
import 'package:flutter/foundation.dart';

import 'lesson.dart';
import 'progress.dart';

/// One lesson's progress, counted over the sections a learner focused on
/// the report's language works through.
@immutable
class LessonProgressRow {
  const LessonProgressRow({
    required this.lesson,
    required this.sectionsRead,
    required this.sectionCount,
    required this.bestScore,
    required this.questionCount,
    required this.attempts,
    required this.completedAt,
  });

  final Lesson lesson;
  final int sectionsRead;
  final int sectionCount;

  /// Best number of correct answers, or null before any attempt.
  final int? bestScore;

  /// Questions in the lesson's quiz; 0 when unknown.
  final int questionCount;
  final int attempts;
  final DateTime? completedAt;

  bool get isCompleted => completedAt != null;
  bool get isStarted => sectionsRead > 0 || attempts > 0;
}

@immutable
class ProgressReport {
  const ProgressReport(this.rows);

  final List<LessonProgressRow> rows;

  int get lessonsDone => rows.where((r) => r.isCompleted).length;
  int get sectionsRead => rows.fold(0, (sum, r) => sum + r.sectionsRead);
  int get sectionCount => rows.fold(0, (sum, r) => sum + r.sectionCount);
  bool get hasAnyProgress => rows.any((r) => r.isStarted);

  /// The mean best quiz score as a percentage (0 to 100), over lessons
  /// with an attempt and a known question count; null when there are none.
  double? get averageQuizPercent {
    final scores = [
      for (final r in rows)
        if (r.bestScore case final best? when r.questionCount > 0)
          best / r.questionCount,
    ];
    if (scores.isEmpty) return null;
    return scores.reduce((a, b) => a + b) / scores.length * 100;
  }
}

/// One row per lesson that includes [focus] (every lesson when null),
/// counting the sections a learner focused on [focus] works through.
/// [progress] and [questionCounts] are keyed by lesson id; a missing entry
/// means no progress, or an unknown question count.
ProgressReport buildProgressReport({
  required List<Lesson> lessons,
  required Map<String, Progress> progress,
  required Map<String, int> questionCounts,
  required CodeLanguage? focus,
}) =>
    ProgressReport(List.unmodifiable([
      for (final lesson in lessons)
        if (focus == null || lesson.languages.contains(focus))
          _row(
            lesson,
            progress[lesson.id] ?? Progress.empty(lesson.id),
            questionCounts[lesson.id] ?? 0,
            focus,
          ),
    ]));

LessonProgressRow _row(
  Lesson lesson,
  Progress progress,
  int questionCount,
  CodeLanguage? focus,
) {
  final sections = lesson.sectionsFor(focus);
  return LessonProgressRow(
    lesson: lesson,
    sectionsRead:
        sections.where((s) => progress.sectionsViewed.contains(s.id)).length,
    sectionCount: sections.length,
    bestScore: progress.quizBestScore,
    questionCount: questionCount,
    attempts: progress.quizAttempts,
    completedAt: progress.completedAt,
  );
}
```

`lib/utils/relative_day.dart`:

```dart
const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "Today", "Yesterday", or a short date such as "Sep 25" ("Dec 31, 2025"
/// in another year), by the local calendar.
String relativeDay(DateTime when, DateTime now) {
  final day = _calendarDay(when.toLocal());
  final today = _calendarDay(now.toLocal());
  final days = today.difference(day).inDays;
  if (days == 0) return 'Today';
  if (days == 1) return 'Yesterday';
  final short = '${_months[day.month - 1]} ${day.day}';
  return day.year == today.year ? short : '$short, ${day.year}';
}

/// Midnight UTC on [local]'s calendar date, so daylight-saving changes
/// can't make two dates 23 hours apart.
DateTime _calendarDay(DateTime local) =>
    DateTime.utc(local.year, local.month, local.day);
```

(`dart format` will put the month names one per line; that's fine.)

`lib/ui/core/lesson_progress.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../data/repositories/progress/progress_repository.dart';
import '../../domain/models/lesson.dart';
import '../../domain/models/progress.dart';
import '../../utils/result.dart';

/// Each lesson's progress, keyed by lesson id. A record that can't be read
/// is logged and left out (shown as no progress) so one bad record doesn't
/// hide the rest.
Future<Map<String, Progress>> loadLessonProgress(
  ProgressRepository repository,
  List<Lesson> lessons,
) async {
  final progress = <String, Progress>{};
  for (final lesson in lessons) {
    switch (await repository.getProgress(lesson.id)) {
      case Ok(:final value):
        progress[lesson.id] = value;
      case Error(:final error):
        debugPrint('Unreadable progress for ${lesson.id}: $error');
    }
  }
  return Map.unmodifiable(progress);
}
```

In `test/testing/fakes.dart`, `FakeProgressRepository`: add the field and change `getProgress`:

```dart
  /// Makes [getProgress] fail, as if the stored record were unreadable.
  bool failReads = false;

  @override
  Future<Result<Progress>> getProgress(String lessonId) async => failReads
      ? Result.error(const FormatException('unreadable progress'))
      : Result.ok(saved[lessonId] ?? Progress.empty(lessonId));
```

- [ ] **Step 4: Run them and see them pass**

Run: `flutter test test/domain/models/progress_report_test.dart test/utils/relative_day_test.dart test/ui/core/lesson_progress_test.dart` — Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/domain/models/progress_report.dart lib/utils/relative_day.dart lib/ui/core/lesson_progress.dart test
git commit -m "feat: progress report, relative days and tolerant progress loading"
```

---

### Task 5: Recent page

**Files:**
- Create: `lib/ui/recent/view_models/recent_viewmodel.dart`, `lib/ui/recent/widgets/recent_screen.dart`
- Modify: `lib/routing/routes.dart`, `lib/routing/router.dart`
- Test: `test/ui/recent/recent_viewmodel_test.dart` (new), `test/routing/language_gate_test.dart`, `test/ui/app_flow_test.dart`

**Interfaces:**
- Consumes: `loadPlacedRecent`, `PlacedRecent`, `PlacedResume` (Task 3); `relativeDay` (Task 4); `Routes.lesson`.
- Produces:
  - `Routes.recent = '/recent'`, `Routes.progress = '/progress'` (the progress route is registered in Task 6; the gate opens both now)
  - `typedef RecentItem = ({PlacedResume placed, DateTime openedAt, bool isDone});`
  - `RecentViewModel({required LessonRepository lessonRepository, required ProgressRepository progressRepository, required SessionRepository sessionRepository, CodeLanguage? focus})` with `Command0<void> load`, `List<RecentItem> items`
  - `RecentScreen({required RecentViewModel viewModel})`; row keys `ValueKey('recent-<lessonId>')`; empty-state button key `ValueKey('recent-choose-language')`

- [ ] **Step 1: Write the failing tests**

`test/ui/recent/recent_viewmodel_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/resume_point.dart';
import 'package:reading_good_code/ui/recent/view_models/recent_viewmodel.dart';

import '../../testing/fakes.dart';

final _opened = DateTime.utc(2026, 9, 27);

ResumePoint _point(String lessonId, String sectionId) =>
    ResumePoint(lessonId: lessonId, sectionId: sectionId, updatedAt: _opened);

Future<RecentViewModel> _loaded({
  required FakeSessionRepository session,
  FakeProgressRepository? progress,
  FakeLessonRepository? lessons,
}) async {
  final viewModel = RecentViewModel(
    lessonRepository: lessons ?? FakeLessonRepository(),
    progressRepository: progress ?? FakeProgressRepository(),
    sessionRepository: session,
    focus: CodeLanguage.dart,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  test('lists recent lessons where they resume, with when and if done',
      () async {
    final progress = FakeProgressRepository()
      ..saved['sample'] =
          const Progress.empty('sample').markCompleted(DateTime.utc(2026));

    final viewModel = await _loaded(
      session: FakeSessionRepository(
          recent: [_point('sample', 'sample.python')]),
      progress: progress,
    );

    final item = viewModel.items.single;
    expect(item.placed.sectionId, 'sample.code');
    expect(item.openedAt, _opened);
    expect(item.isDone, isTrue);
  });

  test('drops lessons that no longer exist', () async {
    final session = FakeSessionRepository(recent: [
      _point('gone', 'gone.intro'),
      _point('sample', 'sample.intro'),
    ]);

    final viewModel = await _loaded(session: session);

    expect(viewModel.items.map((i) => i.placed.lesson.id), ['sample']);
    expect(session.recent.map((p) => p.lessonId), ['sample']);
  });

  test('is empty, and clears the list, when it cannot be read', () async {
    final session = FakeSessionRepository(
        recent: [_point('sample', 'sample.intro')])
      ..failRecentRead = true;

    final viewModel = await _loaded(session: session);

    expect(viewModel.items, isEmpty);
    expect(session.recent, isEmpty);
  });

  test('reports an error when lessons fail to load', () async {
    final viewModel = await _loaded(
      session: FakeSessionRepository(),
      lessons: FakeLessonRepository(fail: true),
    );

    expect(viewModel.load.error, isTrue);
  });
}
```

In `test/routing/language_gate_test.dart`, change the second test's list and name:

```dart
  test('never redirects the home, language, settings, recent or progress pages',
      () {
    for (final location in [
      '/',
      '/language/dart',
      '/settings',
      '/recent',
      '/progress',
    ]) {
```

Add to `test/ui/app_flow_test.dart`:

```dart
  testWidgets('the Recent page reopens a lesson where it left off',
      (tester) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue = '/recent';
    addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    final session = FakeSessionRepository(
      language: CodeLanguage.dart,
      resume: ResumePoint(
        lessonId: 'sample',
        sectionId: 'sample.code',
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    await tester.pumpWidget(testApp(session: session));
    await tester.pumpAndSettle();

    expect(find.text('Section 2 of 2 · Today'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('recent-sample')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('reveal-sample.code')), findsOneWidget);
  });

  testWidgets('the Recent page says so when there is nothing yet',
      (tester) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue = '/recent';
    addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    expect(find.text('No recent lessons yet'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('recent-choose-language')));
    await tester.pumpAndSettle();

    expect(find.text('What do you want to learn?'), findsOneWidget);
  });
```

- [ ] **Step 2: Run them and see them fail**

Run: `flutter test test/ui/recent test/routing/language_gate_test.dart test/ui/app_flow_test.dart`
Expected: FAIL (missing view model, gate redirects `/recent`).

- [ ] **Step 3: Routes and gate**

`lib/routing/routes.dart`, after `settings`:

```dart
  static const String recent = '/recent';
  static const String progress = '/progress';
```

`lib/routing/router.dart`, in `languageGate`:

```dart
  final isOpen = location == Routes.home ||
      location.startsWith(Routes.languagePrefix) ||
      location == Routes.settings ||
      location == Routes.recent ||
      location == Routes.progress;
```

- [ ] **Step 4: View model** — `lib/ui/recent/view_models/recent_viewmodel.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/progress/progress_repository.dart';
import '../../../data/repositories/session/session_repository.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/resume_placement.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../core/recent_lessons.dart';

/// A recent lesson: where it resumes, when it was last open, and whether
/// the learner has finished it.
typedef RecentItem = ({PlacedResume placed, DateTime openedAt, bool isDone});

class RecentViewModel extends ChangeNotifier {
  RecentViewModel({
    required LessonRepository lessonRepository,
    required ProgressRepository progressRepository,
    required SessionRepository sessionRepository,
    this.focus,
  })  : _lessonRepository = lessonRepository,
        _progressRepository = progressRepository,
        _sessionRepository = sessionRepository {
    load = Command0(_load)..execute();
  }

  final LessonRepository _lessonRepository;
  final ProgressRepository _progressRepository;
  final SessionRepository _sessionRepository;

  /// The chosen language, if any; it decides which sections count.
  final CodeLanguage? focus;

  late final Command0<void> load;

  List<RecentItem> _items = const [];

  /// Newest first.
  List<RecentItem> get items => _items;

  Future<Result<void>> _load() async {
    final lessonsResult = await _lessonRepository.getLessons();
    if (lessonsResult case Error(:final error)) return Result.error(error);
    final lessons = (lessonsResult as Ok<List<Lesson>>).value;

    final recent = await loadPlacedRecent(_sessionRepository, lessons, focus);
    final items = <RecentItem>[];
    for (final (:point, :placed) in recent) {
      final isDone = switch (await _progressRepository.getProgress(
          point.lessonId)) {
        Ok(:final value) => value.isCompleted,
        Error() => false,
      };
      items.add((placed: placed, openedAt: point.updatedAt, isDone: isDone));
    }
    _items = List.unmodifiable(items);
    notifyListeners();
    return const Result.ok(null);
  }
}
```

- [ ] **Step 5: Screen** — `lib/ui/recent/widgets/recent_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../../utils/relative_day.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../view_models/recent_viewmodel.dart';

class RecentScreen extends StatelessWidget {
  const RecentScreen({required this.viewModel, super.key});

  final RecentViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Recent lessons')),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          builder: (context) => ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => viewModel.items.isEmpty
                ? const _NoRecent()
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    itemCount: viewModel.items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) =>
                        _RecentRow(item: viewModel.items[index]),
                  ),
          ),
        ),
      );
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.item});

  final RecentItem item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final (:placed, :openedAt, :isDone) = item;
    final where = isDone
        ? 'Done'
        : 'Section ${placed.sectionNumber} of ${placed.sectionCount}';
    return GlassPanel(
      inkKey: ValueKey('recent-${placed.lesson.id}'),
      onTap: () => context.go(
        Routes.lesson(placed.lesson.id, sectionId: placed.sectionId),
      ),
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  placed.lesson.title,
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '$where · ${relativeDay(openedAt, DateTime.now())}',
                  style: textTheme.bodyMedium?.copyWith(color: palette.muted),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: palette.muted),
        ],
      ),
    );
  }
}

class _NoRecent extends StatelessWidget {
  const _NoRecent();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('No recent lessons yet', style: textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Open a lesson and it will show up here.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('recent-choose-language'),
              onPressed: () => context.go(Routes.home),
              child: const Text('Choose a language'),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 6: Route** — in `lib/routing/router.dart`, add imports for the Recent view model and screen, and after the Settings `GoRoute`:

```dart
        GoRoute(
          path: Routes.recent,
          builder: (context, state) => RecentScreen(
            viewModel: RecentViewModel(
              lessonRepository: context.read(),
              progressRepository: context.read(),
              sessionRepository: context.read(),
              focus: session.language,
            ),
          ),
        ),
```

- [ ] **Step 7: Run the tests and see them pass**

Run: `flutter analyze && flutter test` — Expected: no issues, all pass.

- [ ] **Step 8: Commit**

```bash
git add lib/routing lib/ui/recent test
git commit -m "feat: Recent lessons page"
```

---

### Task 6: Progress page

**Files:**
- Create: `lib/ui/progress/view_models/progress_viewmodel.dart`, `lib/ui/progress/widgets/progress_screen.dart`
- Modify: `lib/routing/router.dart`
- Test: `test/ui/progress/progress_viewmodel_test.dart` (new), `test/ui/app_flow_test.dart`

**Interfaces:**
- Consumes: `buildProgressReport`, `ProgressReport`, `LessonProgressRow`, `loadLessonProgress`, `relativeDay` (Task 4); `Routes.progress` (Task 5); `LessonRepository.getQuiz`; `CodeLanguage.label`.
- Produces:
  - `ProgressViewModel({required LessonRepository lessonRepository, required ProgressRepository progressRepository, CodeLanguage? language})` with `Command0<void> load`, `bool showAll`, `void setShowAll(bool)`, `ProgressReport report`, `CodeLanguage? language`
  - `ProgressScreen({required ProgressViewModel viewModel})`; keys `ValueKey('progress-filter')`, `ValueKey('progress-<lessonId>')`

- [ ] **Step 1: Write the failing tests**

`test/ui/progress/progress_viewmodel_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/ui/progress/view_models/progress_viewmodel.dart';

import '../../testing/fakes.dart';

Future<ProgressViewModel> _loaded({
  CodeLanguage? language = CodeLanguage.dart,
  FakeProgressRepository? progress,
  FakeLessonRepository? lessons,
}) async {
  final viewModel = ProgressViewModel(
    lessonRepository: lessons ?? FakeLessonRepository(),
    progressRepository: progress ?? FakeProgressRepository(),
    language: language,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  final progress = FakeProgressRepository()
    ..saved['sample'] = const Progress.empty('sample')
        .withSectionViewed('sample.intro')
        .withSectionViewed('sample.python')
        .withQuizAttempt(2);

  test('counts the chosen language by default', () async {
    final viewModel = await _loaded(progress: progress);

    expect(viewModel.showAll, isFalse);
    final row = viewModel.report.rows.single;
    expect(row.sectionsRead, 1);
    expect(row.sectionCount, 2);
    expect(row.questionCount, 2);
    expect(viewModel.report.averageQuizPercent, 100);
  });

  test('can count every language instead', () async {
    final viewModel = await _loaded(progress: progress);
    var notified = 0;
    viewModel.addListener(() => notified++);

    viewModel.setShowAll(true);

    expect(viewModel.showAll, isTrue);
    expect(viewModel.report.sectionsRead, 2);
    expect(viewModel.report.sectionCount, 3);
    expect(notified, 1);
  });

  test('shows every language, only, when none is chosen', () async {
    final viewModel = await _loaded(language: null, progress: progress);

    viewModel.setShowAll(false);

    expect(viewModel.showAll, isTrue);
    expect(viewModel.report.sectionCount, 3);
  });

  test('shows unreadable progress as none', () async {
    final viewModel =
        await _loaded(progress: FakeProgressRepository()..failReads = true);

    expect(viewModel.load.completed, isTrue);
    expect(viewModel.report.hasAnyProgress, isFalse);
  });

  test('reports an error when lessons fail to load', () async {
    final viewModel =
        await _loaded(lessons: FakeLessonRepository(fail: true));

    expect(viewModel.load.error, isTrue);
  });
}
```

Add to `test/ui/app_flow_test.dart`:

```dart
  testWidgets('the Progress page sums up and filters by language',
      (tester) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue = '/progress';
    addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    final progress = FakeProgressRepository()
      ..saved['sample'] = const Progress.empty('sample')
          .withSectionViewed('sample.intro')
          .withQuizAttempt(1);
    await tester.pumpWidget(testApp(
      session: FakeSessionRepository(language: CodeLanguage.dart),
      progress: progress,
    ));
    await tester.pumpAndSettle();

    expect(find.text('0 of 1'), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);

    await tester.tap(find.text('All languages'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 3'), findsOneWidget);
  });
```

- [ ] **Step 2: Run them and see them fail**

Run: `flutter test test/ui/progress test/ui/app_flow_test.dart` — Expected: FAIL.

- [ ] **Step 3: View model** — `lib/ui/progress/view_models/progress_viewmodel.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/progress/progress_repository.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/progress.dart';
import '../../../domain/models/progress_report.dart';
import '../../../domain/models/quiz.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../core/lesson_progress.dart';

class ProgressViewModel extends ChangeNotifier {
  ProgressViewModel({
    required LessonRepository lessonRepository,
    required ProgressRepository progressRepository,
    this.language,
  })  : _lessonRepository = lessonRepository,
        _progressRepository = progressRepository {
    load = Command0(_load)..execute();
  }

  final LessonRepository _lessonRepository;
  final ProgressRepository _progressRepository;

  /// The chosen language, if any. Without one, only "All languages" shows.
  final CodeLanguage? language;

  late final Command0<void> load;

  List<Lesson> _lessons = const [];
  Map<String, Progress> _progress = const {};
  Map<String, int> _questionCounts = const {};

  bool _showAll = false;

  /// Whether the report counts every language rather than [language].
  bool get showAll => _showAll || language == null;

  void setShowAll(bool value) {
    if (language == null || value == _showAll) return;
    _showAll = value;
    notifyListeners();
  }

  ProgressReport get report => buildProgressReport(
        lessons: _lessons,
        progress: _progress,
        questionCounts: _questionCounts,
        focus: showAll ? null : language,
      );

  Future<Result<void>> _load() async {
    final lessonsResult = await _lessonRepository.getLessons();
    if (lessonsResult case Error(:final error)) return Result.error(error);
    final lessons = (lessonsResult as Ok<List<Lesson>>).value;

    final questionCounts = <String, int>{};
    for (final lesson in lessons) {
      switch (await _lessonRepository.getQuiz(lesson.quizId)) {
        case Ok<Quiz>(:final value):
          questionCounts[lesson.id] = value.questions.length;
        case Error(:final error):
          debugPrint('No quiz for ${lesson.id}: $error');
      }
    }

    _lessons = lessons;
    _progress = await loadLessonProgress(_progressRepository, lessons);
    _questionCounts = Map.unmodifiable(questionCounts);
    notifyListeners();
    return const Result.ok(null);
  }
}
```

- [ ] **Step 4: Screen** — `lib/ui/progress/widgets/progress_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/progress_report.dart';
import '../../../routing/routes.dart';
import '../../../utils/relative_day.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../view_models/progress_viewmodel.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({required this.viewModel, super.key});

  final ProgressViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Progress')),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          builder: (context) => ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => _ProgressBody(viewModel: viewModel),
          ),
        ),
      );
}

class _ProgressBody extends StatelessWidget {
  const _ProgressBody({required this.viewModel});

  final ProgressViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final report = viewModel.report;
    final language = viewModel.language;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        if (language != null) ...[
          SegmentedButton<bool>(
            key: const ValueKey('progress-filter'),
            segments: [
              ButtonSegment(value: false, label: Text(language.label)),
              const ButtonSegment(value: true, label: Text('All languages')),
            ],
            selected: {viewModel.showAll},
            onSelectionChanged: (selected) =>
                viewModel.setShowAll(selected.first),
          ),
          const SizedBox(height: 16),
        ],
        _Summary(report: report),
        const SizedBox(height: 16),
        if (report.rows.isEmpty)
          const Text('No lessons for this language yet.')
        else
          for (final row in report.rows) ...[
            _LessonRow(row: row),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.report});

  final ProgressReport report;

  @override
  Widget build(BuildContext context) {
    final average = report.averageQuizPercent;
    return GlassPanel(
      padding: const EdgeInsets.all(18),
      child: Wrap(
        spacing: 32,
        runSpacing: 16,
        children: [
          _Stat(
            value: '${report.lessonsDone} of ${report.rows.length}',
            label: 'lessons done',
          ),
          _Stat(
            value: '${report.sectionsRead} of ${report.sectionCount}',
            label: 'sections read',
          ),
          _Stat(
            value: average == null ? 'No quizzes yet' : '${average.round()}%',
            label: 'quiz average',
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value,
            style:
                textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        Text(label,
            style: textTheme.bodyMedium
                ?.copyWith(color: AppPalette.of(context).muted)),
      ],
    );
  }
}

class _LessonRow extends StatelessWidget {
  const _LessonRow({required this.row});

  final LessonProgressRow row;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final quiz = row.bestScore == null
        ? 'Quiz –'
        : 'Quiz ${row.bestScore}/${row.questionCount}';
    final attempts =
        row.attempts == 1 ? '1 attempt' : '${row.attempts} attempts';
    final completedAt = row.completedAt;
    return GlassPanel(
      inkKey: ValueKey('progress-${row.lesson.id}'),
      onTap: () => context.go(Routes.lesson(row.lesson.id)),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(row.lesson.title,
              style: textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            'Sections ${row.sectionsRead}/${row.sectionCount} · $quiz · '
            '$attempts',
            style: textTheme.bodyMedium?.copyWith(color: palette.muted),
          ),
          if (completedAt != null) ...[
            const SizedBox(height: 4),
            Text('Completed ${relativeDay(completedAt, DateTime.now())}',
                style: textTheme.labelLarge),
          ],
        ],
      ),
    );
  }
}
```

- [ ] **Step 5: Route** — in `lib/routing/router.dart`, add imports, and after the Recent route:

```dart
        GoRoute(
          path: Routes.progress,
          builder: (context, state) => ProgressScreen(
            viewModel: ProgressViewModel(
              lessonRepository: context.read(),
              progressRepository: context.read(),
              language: session.language,
            ),
          ),
        ),
```

- [ ] **Step 6: Run the tests and see them pass**

Run: `flutter analyze && flutter test` — Expected: no issues, all pass.

- [ ] **Step 7: Commit**

```bash
git add lib/routing/router.dart lib/ui/progress test
git commit -m "feat: Progress page with a per-language filter"
```

---

### Task 7: Landing page

**Files:**
- Create: `lib/ui/core/ui/card_grid.dart`, `lib/ui/home/widgets/shortcut_tiles.dart`
- Modify: `lib/ui/home/view_models/home_viewmodel.dart`, `lib/ui/home/widgets/home_screen.dart`, `lib/routing/router.dart` (home route passes `progressRepository`)
- Test: `test/ui/home/home_viewmodel_test.dart`, `test/ui/app_flow_test.dart`

**Interfaces:**
- Consumes: `loadLessonProgress`, `buildProgressReport`, `ProgressReport` (Task 4); `HomeViewModel.recentCount`, `.resume` (Task 3); `Routes.recent`, `Routes.progress` (Task 5).
- Produces:
  - `HomeViewModel` gains the required parameter `ProgressRepository progressRepository` and `ProgressReport get progress`
  - `CardGrid({required List<Widget> children, double minCardWidth = 260, double spacing = 14})`
  - `ShortcutTiles({required int recentCount, required ProgressReport progress, required bool hasLanguage, required VoidCallback onShowLanguages, required VoidCallback onReturn})`; tile keys `ValueKey('tile-recent')`, `'tile-progress'`, `'tile-resources'`, `'tile-settings'`

- [ ] **Step 1: Write the failing tests**

In `test/ui/home/home_viewmodel_test.dart`, give `_loaded` a `progress` parameter and pass it through (every `HomeViewModel(...)` in the file gets `progressRepository: FakeProgressRepository(),` or the parameter):

```dart
Future<HomeViewModel> _loaded(FakeSessionRepository session,
    {CodeLanguage? focus = CodeLanguage.dart,
    Lesson? lesson,
    FakeProgressRepository? progress}) async {
  final viewModel = HomeViewModel(
    languageRepository: FakeLanguageRepository(),
    lessonRepository: FakeLessonRepository(lesson: lesson),
    progressRepository: progress ?? FakeProgressRepository(),
    sessionRepository: session,
    focus: focus,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}
```

and add (with `import 'package:reading_good_code/domain/models/progress.dart';`):

```dart
  test('sums up progress for the chosen language', () async {
    final progress = FakeProgressRepository()
      ..saved['sample'] = const Progress.empty('sample')
          .withSectionViewed('sample.intro')
          .markCompleted(DateTime.utc(2026));

    final viewModel =
        await _loaded(FakeSessionRepository(), progress: progress);

    expect(viewModel.progress.lessonsDone, 1);
    expect(viewModel.progress.rows, hasLength(1));
    expect(viewModel.progress.hasAnyProgress, isTrue);
  });

  test('has no progress at first', () async {
    final viewModel = await _loaded(FakeSessionRepository());

    expect(viewModel.progress.hasAnyProgress, isFalse);
  });
```

Add to `test/ui/app_flow_test.dart`:

```dart
  testWidgets('the landing page explains the app and offers shortcuts',
      (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    expect(find.text('Learn to read code the way reviewers do.'),
        findsOneWidget);
    expect(find.byKey(const ValueKey('tile-resources')), findsOneWidget);
    expect(find.byKey(const ValueKey('tile-settings')), findsOneWidget);
    expect(find.byKey(const ValueKey('tile-recent')), findsNothing);
    expect(find.byKey(const ValueKey('tile-progress')), findsNothing);
    expect(find.text('What do you want to learn?'), findsOneWidget);
  });

  testWidgets('landing tiles open Recent and Progress once there is history',
      (tester) async {
    final session = FakeSessionRepository(
      language: CodeLanguage.dart,
      resume: ResumePoint(
        lessonId: 'sample',
        sectionId: 'sample.intro',
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    final progress = FakeProgressRepository()
      ..saved['sample'] =
          const Progress.empty('sample').withSectionViewed('sample.intro');
    await tester.pumpWidget(testApp(session: session, progress: progress));
    await tester.pumpAndSettle();

    expect(find.text('1 recent lesson'), findsOneWidget);
    expect(find.text('0 of 1 lessons done'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tile-recent')));
    await tester.pumpAndSettle();
    expect(find.text('Recent lessons'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('tile-progress')));
    await tester.pumpAndSettle();
    expect(find.text('Progress'), findsOneWidget);
  });

  testWidgets('the Resources tile shows the languages until one is chosen',
      (tester) async {
    setScreenSize(tester, const Size(390, 700));
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('tile-resources')));
    await tester.pumpAndSettle();

    expect(find.text('What do you want to learn?'), findsOneWidget);
    expect(find.byKey(const ValueKey('language-card-dart')), findsOneWidget);
  });
```

- [ ] **Step 2: Run them and see them fail**

Run: `flutter test test/ui/home test/ui/app_flow_test.dart` — Expected: FAIL.

- [ ] **Step 3: Home view model** — in `lib/ui/home/view_models/home_viewmodel.dart` add imports for `progress_repository.dart`, `progress_report.dart` and `../../core/lesson_progress.dart`; add the constructor parameter and field:

```dart
  HomeViewModel({
    required LanguageRepository languageRepository,
    required LessonRepository lessonRepository,
    required ProgressRepository progressRepository,
    required SessionRepository sessionRepository,
    this.focus,
  })  : _languageRepository = languageRepository,
        _lessonRepository = lessonRepository,
        _progressRepository = progressRepository,
        _sessionRepository = sessionRepository {
    load = Command0(_load)..execute();
  }

  final ProgressRepository _progressRepository;
```

```dart
  ProgressReport _progress = const ProgressReport([]);

  /// Progress over the lessons for [focus] (every lesson without one).
  /// Quiz averages aren't needed here, so question counts are left out.
  ProgressReport get progress => _progress;
```

and in `_load`, before `notifyListeners()`:

```dart
    _progress = buildProgressReport(
      lessons: lessons,
      progress: await loadLessonProgress(_progressRepository, lessons),
      questionCounts: const {},
      focus: focus,
    );
```

In `lib/routing/router.dart`, the home route's `HomeViewModel(...)` gains `progressRepository: context.read(),`. Update the two error tests in `home_viewmodel_test.dart` to pass `progressRepository: FakeProgressRepository(),`.

- [ ] **Step 4: Card grid** — `lib/ui/core/ui/card_grid.dart`:

```dart
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Lays [children] out in as many equal columns as fit at [minCardWidth].
class CardGrid extends StatelessWidget {
  const CardGrid({
    required this.children,
    this.minCardWidth = 260,
    this.spacing = 14,
    super.key,
  });

  final List<Widget> children;
  final double minCardWidth;
  final double spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final columns =
              math.max(1, (constraints.maxWidth / minCardWidth).floor());
          final width =
              (constraints.maxWidth - spacing * (columns - 1)) / columns;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final child in children)
                SizedBox(width: width, child: child),
            ],
          );
        },
      );
}
```

- [ ] **Step 5: Shortcut tiles** — `lib/ui/home/widgets/shortcut_tiles.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/progress_report.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/card_grid.dart';
import '../../core/ui/glass_panel.dart';

/// Shortcuts on the landing page. Recent and Progress appear once there is
/// something to show.
class ShortcutTiles extends StatelessWidget {
  const ShortcutTiles({
    required this.recentCount,
    required this.progress,
    required this.hasLanguage,
    required this.onShowLanguages,
    required this.onReturn,
    super.key,
  });

  final int recentCount;
  final ProgressReport progress;

  /// Resources needs a chosen language; without one its tile shows the
  /// language grid via [onShowLanguages] instead.
  final bool hasLanguage;
  final VoidCallback onShowLanguages;

  /// Runs when a pushed page (Settings, Recent, Progress) closes, so the
  /// landing can reload what that page may have changed.
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    Future<void> open(String location) async {
      await context.push(location);
      onReturn();
    }

    return CardGrid(
      minCardWidth: 200,
      children: [
        if (recentCount > 0)
          _Tile(
            tileKey: const ValueKey('tile-recent'),
            icon: Icons.history,
            title: 'Recent',
            subtitle: recentCount == 1
                ? '1 recent lesson'
                : '$recentCount recent lessons',
            onTap: () => open(Routes.recent),
          ),
        if (progress.hasAnyProgress)
          _Tile(
            tileKey: const ValueKey('tile-progress'),
            icon: Icons.insights,
            title: 'Progress',
            subtitle:
                '${progress.lessonsDone} of ${progress.rows.length} lessons done',
            onTap: () => open(Routes.progress),
          ),
        _Tile(
          tileKey: const ValueKey('tile-resources'),
          icon: Icons.public,
          title: 'Resources',
          subtitle:
              hasLanguage ? 'Official sites and docs' : 'Pick a language first',
          onTap: hasLanguage
              ? () => context.go(Routes.resources)
              : onShowLanguages,
        ),
        _Tile(
          tileKey: const ValueKey('tile-settings'),
          icon: Icons.settings_outlined,
          title: 'Settings',
          subtitle: 'Theme, language, reset',
          onTap: () => open(Routes.settings),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.tileKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Key tileKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return GlassPanel(
      inkKey: tileKey,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(icon, color: palette.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                Text(subtitle,
                    style:
                        textTheme.bodySmall?.copyWith(color: palette.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 6: Landing layout** — in `lib/ui/home/widgets/home_screen.dart`:
  - remove `dart:math`, `_minCardWidth`, `_gridSpacing`; import `../../core/ui/card_grid.dart` and `shortcut_tiles.dart`;
  - turn `_HomeBody` into a `StatefulWidget` whose state holds `final _languagesKey = GlobalKey();`;
  - replace its `ListView` children with:

```dart
      children: [
        _Hero(languageCount: widget.viewModel.languages.length),
        const SizedBox(height: 20),
        if (widget.viewModel.resume case final resume?) ...[
          _ResumeCard(resume: resume, focusLabel: widget.viewModel.focus?.label),
          const SizedBox(height: 14),
        ],
        ShortcutTiles(
          recentCount: widget.viewModel.recentCount,
          progress: widget.viewModel.progress,
          hasLanguage: widget.viewModel.focus != null,
          onShowLanguages: _showLanguages,
          onReturn: widget.viewModel.load.execute,
        ),
        const SizedBox(height: 32),
        Semantics(
          key: _languagesKey,
          header: true,
          child: Text(
            'What do you want to learn?',
            style:
                textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Pick a language. You can change it any time.',
          style: textTheme.bodyMedium?.copyWith(color: palette.muted),
        ),
        const SizedBox(height: 16),
        CardGrid(
          children: [
            for (final item in widget.viewModel.languages)
              _LanguageCard(
                item: item,
                isChosen: item.profile.language == widget.viewModel.focus,
              ),
          ],
        ),
      ],
```

with, in the state class:

```dart
  void _showLanguages() {
    final target = _languagesKey.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }
```

and add:

```dart
class _Hero extends StatelessWidget {
  const _Hero({required this.languageCount});

  final int languageCount;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Learn to read code the way reviewers do.',
            style:
                textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Each lesson shows a bad and a good version of the same task. '
          'Predict what the code prints, reveal the answer, then check '
          'yourself with a short quiz, in $languageCount languages.',
          style: textTheme.bodyLarge?.copyWith(color: palette.muted),
        ),
      ],
    );
  }
}
```

The app bar's `SettingsButton` keeps `onReturn: viewModel.load.execute`.

- [ ] **Step 7: Run the suite**

Run: `flutter analyze && flutter test` — Expected: no issues, all pass. If an existing flow test can no longer reach a language card, add `await tester.ensureVisible(...)` before the tap (the helper `startLearning` already does).

- [ ] **Step 8: Commit**

```bash
git add lib/ui/core/ui/card_grid.dart lib/ui/home lib/routing/router.dart test
git commit -m "feat: landing page with hero and shortcut tiles above the language grid"
```

---

### Task 8: Splash

**Files:**
- Create: `lib/ui/splash/splash_view.dart`
- Modify: `lib/main.dart`, `test/testing/app.dart`, `web/index.html`
- Test: `test/ui/splash_test.dart` (new)

**Interfaces:**
- Consumes: `ThemedBackground`, `AppPalette`.
- Produces:
  - `const Duration minSplashDuration = Duration(milliseconds: 800);`, `const Duration splashFadeDuration = Duration(milliseconds: 300);`
  - `SplashView({Key? key})`
  - `ReadingGoodCodeApp({Duration minSplash = minSplashDuration})`
  - `testApp(..., Duration minSplash = Duration.zero)`

- [ ] **Step 1: Write the failing test** — `test/ui/splash_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/ui/splash/splash_view.dart';

import '../testing/app.dart';
import '../testing/fakes.dart';

const _splash = ValueKey('splash');

void main() {
  testWidgets('the splash stays up for its minimum, then fades out',
      (tester) async {
    await tester.pumpWidget(testApp(minSplash: minSplashDuration));
    await tester.pump();
    expect(find.byKey(_splash), findsOneWidget);
    expect(find.text('CodeMas'), findsWidgets);

    await tester.pump(minSplashDuration - const Duration(milliseconds: 100));
    expect(find.byKey(_splash), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(splashFadeDuration);
    await tester.pumpAndSettle();

    expect(find.byKey(_splash), findsNothing);
    expect(find.text('What do you want to learn?'), findsOneWidget);
  });

  testWidgets('a deep link still lands on its page after the splash',
      (tester) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue =
        '/learn/lesson/sample';
    addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(testApp(
      minSplash: minSplashDuration,
      session: FakeSessionRepository(language: CodeLanguage.dart),
    ));
    await tester.pump(minSplashDuration);
    await tester.pump(splashFadeDuration);
    await tester.pumpAndSettle();

    expect(find.byKey(_splash), findsNothing);
    expect(find.byKey(const ValueKey('reveal-sample.code')), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run it and see it fail**

Run: `flutter test test/ui/splash_test.dart` — Expected: FAIL (no `splash_view.dart`, no `minSplash`).

- [ ] **Step 3: Splash view** — `lib/ui/splash/splash_view.dart`:

```dart
import 'package:flutter/material.dart';

import '../core/themes/app_palette.dart';
import '../core/ui/themed_background.dart';

/// The shortest time the splash stays up on launch.
const Duration minSplashDuration = Duration(milliseconds: 800);

/// How long the splash takes to fade into the app.
const Duration splashFadeDuration = Duration(milliseconds: 300);

/// The launch screen: the app's mark, name and tagline.
class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    // Shown from `MaterialApp.builder`, above any Material, so it supplies
    // its own for text styling.
    return Material(
      type: MaterialType.transparency,
      child: ThemedBackground(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: Text(
                    '‹/›',
                    style: textTheme.displayMedium?.copyWith(
                      color: palette.accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'CodeMas',
                  style: textTheme.headlineLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  'Learn to read code the way reviewers do',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge?.copyWith(color: palette.muted),
                ),
                const SizedBox(height: 24),
                const SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Overlay in the app** — `lib/main.dart`: add `import 'dart:async';` and `import 'ui/splash/splash_view.dart';`, then:

```dart
class ReadingGoodCodeApp extends StatefulWidget {
  const ReadingGoodCodeApp({this.minSplash = minSplashDuration, super.key});

  /// The shortest time the splash stays up; tests pass zero to skip it.
  final Duration minSplash;

  @override
  State<ReadingGoodCodeApp> createState() => _ReadingGoodCodeAppState();
}

class _ReadingGoodCodeAppState extends State<ReadingGoodCodeApp> {
  // (keep the existing `_router` comment and field)
  GoRouter? _router;

  /// The splash has been up for [ReadingGoodCodeApp.minSplash] and may fade.
  late bool _splashTimeUp = widget.minSplash == Duration.zero;

  /// The fade has finished; the splash leaves the tree (its spinner would
  /// otherwise keep animating under the app).
  late bool _splashGone = _splashTimeUp;

  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    if (!_splashTimeUp) {
      _splashTimer = Timer(
        widget.minSplash,
        () => setState(() => _splashTimeUp = true),
      );
    }
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    _router?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionViewModel>();
    final theme = AppTheme.build(context.watch<ThemeViewModel>().choice);
    if (!session.isLoaded) {
      return MaterialApp(
        title: _title,
        theme: theme,
        debugShowCheckedModeBanner: false,
        // `builder` only, no `home`: a Navigator here would consume (and
        // reject) the deep-linked initial route before the router exists.
        builder: (context, _) => const SplashView(key: ValueKey('splash')),
      );
    }
    return MaterialApp.router(
      title: _title,
      theme: theme,
      routerConfig: _router ??= buildRouter(session: session),
      debugShowCheckedModeBanner: false,
      // The splash stays on top of the app until its time is up, then
      // fades. The app is always the Stack's first child, so removing the
      // splash never rebuilds the router's screens.
      builder: (context, child) => Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              excluding: !_splashTimeUp,
              child: ThemedBackground(child: child ?? const SizedBox.shrink()),
            ),
          ),
          if (!_splashGone)
            Positioned.fill(
              child: IgnorePointer(
                ignoring: _splashTimeUp,
                child: AnimatedOpacity(
                  opacity: _splashTimeUp ? 0 : 1,
                  duration: splashFadeDuration,
                  onEnd: () => setState(() => _splashGone = true),
                  child: const SplashView(key: ValueKey('splash')),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 5: Test harness** — `test/testing/app.dart`: add `Duration minSplash = Duration.zero,` to `testApp`'s parameters and change the child to `child: ReadingGoodCodeApp(minSplash: minSplash),`.

- [ ] **Step 6: Run the tests and see them pass**

Run: `flutter test test/ui/splash_test.dart && flutter test` — Expected: all PASS.

- [ ] **Step 7: Static web splash** — in `web/index.html`, make the body:

```html
<body style="margin:0;background:#23432F;">
  <!-- Shown until Flutter paints its first frame, so the page never flashes
       white while the engine loads. Matches lib/ui/splash/splash_view.dart. -->
  <div id="splash" style="position:fixed;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;background:#23432F;color:#F4F1E8;font-family:system-ui,-apple-system,'Segoe UI',Roboto,sans-serif;text-align:center;padding:24px;">
    <div aria-hidden="true" style="font-size:48px;font-weight:800;">&lsaquo;/&rsaquo;</div>
    <div style="margin-top:16px;font-size:32px;font-weight:800;">CodeMas</div>
    <div style="margin-top:8px;font-size:16px;opacity:.75;">Learn to read code the way reviewers do</div>
  </div>
  <script>
    window.addEventListener('flutter-first-frame', function () {
      var splash = document.getElementById('splash');
      if (splash) splash.remove();
    });
  </script>
  <script src="flutter_bootstrap.js" async></script>
</body>
```

The Flutter bootstrap script stays last.

- [ ] **Step 8: Commit**

```bash
git add lib/main.dart lib/ui/splash test/testing/app.dart test/ui/splash_test.dart web/index.html
git commit -m "feat: branded splash that fades into the landing page"
```

---

### Task 9: Tidy and verify

**Files:**
- Modify: any Dart file this branch touched that `dart format` changes
- Modify: `docs/superpowers/specs/2026-09-28-landing-page-design.md` (repository table)

- [ ] **Step 1: Format the files this branch touched**

Run: `dart format $(git diff --name-only main... -- '*.dart')`

- [ ] **Step 2: Align the spec with the API** — in the spec's `SessionRepository` table, delete the `getResumePoint()` row and add under the table: "`getResumePoint()` is removed: its only caller, the home page, now reads `getRecent()`."

- [ ] **Step 3: Full checks**

Run: `flutter analyze && flutter test`
Expected: `No issues found!`; all tests pass.

- [ ] **Step 4: Build and look**

Run (sandbox disabled): `flutter build web --release && cd build/web && python3 -m http.server 8080`
Check at 390 px and 1280 px, in all four themes: the static splash, then the Flutter splash, then the landing page with no white flash; the tiles; Recent; Progress; a deep link to a lesson after a reload; no console errors.

- [ ] **Step 5: Commit**

```bash
git add -A lib test docs
git commit -m "chore: format and align the spec with the recent-lessons API"
```
