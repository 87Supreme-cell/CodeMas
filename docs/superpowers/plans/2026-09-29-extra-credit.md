# Extra Credit (D1) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the Extra credit tab's "coming next" page with guided tours of three small, real open-source projects (Python, TypeScript, SQL): read the code stop by stop, predict, see the recorded run, get help from the offline notes and the AI teacher, with a score and a limited help budget.

**Architecture:** Projects are bundled JSON (`content/projects/<id>.json`, schemaVersion 6) parsed by a pure `Project` model and checked by a pure `checkProject`. Source files are fetched on demand from jsDelivr at a pinned commit by `ProjectFileService` (through `createHttpClient()`), behind `ProjectRepository`, which caches them for the session and never throws. Tour position, answers, best score and the help budget live in `shared_preferences` behind `TourProgressRepository`. `TourViewModel` drives the tour screen; the existing help sheet and `AskViewModel` are reused, with a new optional `HelpGate` for the budget and spoiler rule and a new `buildTourGrounding` beside the lesson grounding. CI verifies every project against its pinned commit with `tool/verify_projects.dart`, reusing the snippet runners.

**Tech Stack:** Flutter 3.47 (web), go_router 14, provider, shared_preferences, `http` 1.x (`MockClient` in tests), flutter_test.

**Spec:** `docs/superpowers/specs/2026-09-29-extra-credit-design.md` (Section 1 "Driver file" and "Chosen projects" bullets are binding). Project facts: `.superpowers/project-shortlist.md`.

## Global Constraints

- User-visible app name: `CodeMas`. Imports are `package:reading_good_code/...`. Dart language version is 3.5 (`sdk: ^3.5.0`): no null-aware collection elements (`?x`), no wildcard `_` parameters used twice, no dot shorthands.
- Schema version 6 is for project files only; `docs/contract.md` gets a "Projects" section. Lessons, quizzes, guides, languages and teacher notes keep their versions.
- Licences: `MIT`, `ISC`, `BSD-2-Clause`, `BSD-3-Clause` only. No Apache-2.0, no copyleft.
- File URL: `https://cdn.jsdelivr.net/gh/<owner>/<repo>@<commit-sha>/<path>`; commit is a 40-character lowercase hex SHA. "View the original" opens `https://github.com/<owner>/<repo>/tree/<commit-sha>`.
- Nothing downloads until a learner opens that project. Fetch failure text, exactly: `Couldn't load this project. Check your connection.` with a Retry button.
- Project size: under 8 files counting the driver (at most 7 paths) and at most 400 lines in all (driver included); Python standard library only; TypeScript relative imports only; SQL is schema + seed data + queries.
- Driver file: at most one per project, at most 20 lines, inside the project JSON (never fetched), labelled `Written for this tour` in the app, covered by this repo's licence, not the project's.
- Tours: 6–10 stops; stop ids `<projectId>.<slug>`; kinds `read`, `predict`, `run`; every stop carries `help` in the lesson SectionHelp shape.
- Runs in D1 are recorded output labelled `Recorded run`, verified in CI with `tool/snippets/output_runners.dart` (`python3`, Node 22 via `npx --yes tsx`, `sqlite3 -batch -bail :memory:`).
- Points: predict right first time = 3 minus 1 per help use on that stop, minimum 1; wrong = 0. Run: after Reveal, "I got it" scores like a right answer, "Not quite" = 0. Read stops don't score. Skipped (unanswered) stops score 0. Running score text: `Score 11 / 18`.
- Help budget, before answering only: 3 uses per tour, shared across unanswered stops; one use = one hint revealed or one question sent to the AI teacher; locked text `Help refills in 7:42`; refills 1 use per 10 minutes up to 3, in real time; stored on the device per tour. After a stop is answered or revealed, help on it is free and unlimited.
- Spoiler rule: before a predict stop is answered or a run stop revealed, the AI gets no choice explanations and no output, plus a hint-only rule; the sheet shows only hints and the AI box.
- Best score per project on the device; a retake starts a fresh score and full budget; only a higher score replaces the best. Finishing a tour marks the project done.
- Routes: `/extra-credit`, `/extra-credit/project/:projectId`, `/extra-credit/project/:projectId/tour`. The Extra credit "coming next" page is removed.
- Layering (`test/architecture/layering_test.dart`): widgets never import repositories; nothing under `lib/ui` imports `lib/data/services`; `lib/domain` imports nothing from `data` or `ui`. Repositories and services return `Result` (`Ok` / `Error`); they never throw.
- No test touches the network. HTTP tests use `MockClient` from `package:http/testing.dart`; `verify_projects` tests use a fake fetcher and `FakeProcess`. Code, UI and CI tasks use the fixture project in `test/testing/project_fixture.dart`, never the real projects; the contract test passes with no real project files present.
- Flutter 3.47: no deprecated APIs (`Radio.groupValue`, `DropdownButtonFormField.value`, `withOpacity`); `flutter analyze` treats infos as fatal.
- Flutter commands (`flutter test`, `flutter analyze`, `dart format`, `dart run`, `flutter build`) run with the Claude Bash sandbox disabled. `dart run tool/verify_projects.dart` also needs network access to `cdn.jsdelivr.net`.
- `dart format` only the files you change. Source files under 800 lines; functions under ~50 lines.
- Immutable models and lists (`List.unmodifiable`, `Map.unmodifiable`, `const`); view models are the only mutable state. Test fakes may hold mutable fields.
- Commit messages: `<type>: <description>` (feat, fix, refactor, docs, test, chore, ci).
- Widget tests: before tapping something found by scrolling, `await tester.ensureVisible(finder); await tester.pumpAndSettle();`.

## File map

| File | Responsibility |
|---|---|
| `lib/domain/models/schema_version.dart` | `newestSchemaVersion = 6`, `projectsSinceVersion` |
| `lib/domain/models/teacher_notes.dart` | public `SectionHelp.fromFields` so stops reuse the shape |
| `lib/domain/models/project.dart` (new) | `Project`, `ProjectDriver`, `StopKind`, `TourStop`, `TourQuestion`, `TourChoice`, `RecordedRun`, `allowedLicences`, `projectLanguages` |
| `lib/domain/project_check.dart` (new) | `checkProject` (offline rules), `checkProjectFiles` (rules that need the fetched text) |
| `lib/domain/models/tour_score.dart` (new) | `maxStopPoints`, `pointsFor`, `maxScoreFor`, `StopAnswer` |
| `lib/domain/models/help_budget.dart` (new) | `HelpBudget` (3 uses, 1 per 10 minutes, from a saved timestamp) |
| `lib/domain/models/tour_record.dart` (new) | `TourAttempt`, `TourRecord` with JSON |
| `lib/domain/ai_teacher/grounding.dart` | `CitationTarget.projectId` |
| `lib/domain/ai_teacher/tour_grounding.dart` (new) | `TourAskContext`, `buildTourGrounding` |
| `lib/data/services/content_service.dart` | `projectsDirectory`, `loadProjects()` |
| `lib/data/services/project_file_service.dart` (new) | `ProjectFileUnavailable`, `ProjectFileService.fetch` (jsDelivr) |
| `lib/data/repositories/project/project_repository.dart` (+ `_local`) (new) | bundled projects; files fetched once per session |
| `lib/data/services/tour_progress_service.dart` (new) | `tour.<projectId>` records in `shared_preferences` |
| `lib/data/repositories/tour_progress/tour_progress_repository.dart` (+ `_local`) (new) | records, finished project ids |
| `lib/data/repositories/ai_teacher/ai_teacher_repository.dart` (+ `_local`) | `groundTour` |
| `lib/config/dependencies.dart` | provides the new services and repositories |
| `lib/ui/teacher/view_models/help_gate.dart` (new) | `HelpGate` interface, `countdownText` |
| `lib/ui/teacher/view_models/help_sheet_viewmodel.dart`, `ask_viewmodel.dart` | optional gate; `AskViewModel.forTour` |
| `lib/ui/teacher/widgets/help_sheet.dart`, `ask_panel.dart` | gate banner and lock; optional `onCite` |
| `lib/ui/extra_credit/view_models/extra_credit_viewmodel.dart` (new) | project cards, chosen language first |
| `lib/ui/extra_credit/view_models/project_viewmodel.dart` (new) | project page, files, tour button state |
| `lib/ui/extra_credit/view_models/tour_viewmodel.dart` (new) | stepping, answers, score, budget, resume, best score |
| `lib/ui/extra_credit/view_models/tour_help_gate.dart` (new) | `TourHelpGate` (a `HelpGate` over the tour view model) |
| `lib/ui/extra_credit/widgets/extra_credit_screen.dart` (new) | the tab's project cards |
| `lib/ui/extra_credit/widgets/project_screen.dart` (new) | header, attribution, file list, tour button |
| `lib/ui/extra_credit/widgets/file_viewer.dart` (new) | read-only viewer, `WrittenForTourLabel` |
| `lib/ui/extra_credit/widgets/tour_screen.dart` (new) | one stop at a time, Back / Next, end view |
| `lib/ui/extra_credit/widgets/tour_stop_question.dart` (new) | predict choices, run prediction / Reveal / Recorded run |
| `lib/ui/coming_next/` (deleted) | the old page |
| `lib/routing/routes.dart`, `lib/routing/router.dart` | the three Extra credit routes |
| `lib/ui/progress/view_models/progress_viewmodel.dart`, `widgets/progress_screen.dart` | "projects toured" |
| `content/projects/.gitkeep` (new), `pubspec.yaml` | the asset folder |
| `docs/contract.md` | Versions row 6 and a "Projects" section |
| `test/testing/project_fixture.dart` (new) | the fixture project (JSON, parsed, file texts, licence) |
| `test/testing/tour_fakes.dart` (new) | `FakeProjectRepository`, `FakeTourProgressRepository`, `FakeHelpGate` |
| `test/testing/fakes.dart`, `test/testing/app.dart` | `FakeAiTeacherRepository.groundTour`; `testApp(projects:, tours:)` |
| `test/content/contract_test.dart` | a `projects` group |
| `tool/projects/project_verifier.dart` (new), `tool/verify_projects.dart` (new) | fetch, licence, sizes, line ranges, runs |
| `.github/workflows/ci.yml` | runs `verify_projects` |
| `content/projects/norvig-lis.json`, `developit-mitt.json`, `sql-mini-challenges.json` (new, last) | the three tours |

---

### Task 1: Project model and the fixture project

**Files:**
- Modify: `lib/domain/models/schema_version.dart`, `lib/domain/models/teacher_notes.dart` (add one factory to `SectionHelp`)
- Create: `lib/domain/models/project.dart`, `test/testing/project_fixture.dart`
- Test: `test/domain/models/project_test.dart`

**Interfaces:**
- Consumes: `JsonFields` (`json_fields.dart`), `CodeLanguage` (`lesson.dart`), `SectionHelp`, `LineRange` (`teacher_notes.dart`).
- Produces:
  - `const int newestSchemaVersion = 6; const int projectsSinceVersion = 6;`
  - `factory SectionHelp.fromFields(JsonFields fields)`
  - `const Set<String> allowedLicences`, `const Set<CodeLanguage> projectLanguages`, `enum StopKind { read, predict, run }`
  - `class Project { id, title, summary, CodeLanguage language, repo, commit, licence, licenceFile, copyright, String? excerpt, List<String> files, ProjectDriver? driver, List<TourStop> tour; factory Project.fromJson(Map<String, Object?>); List<String> get allPaths; bool isDriver(String path); Uri fileUrl(String path); String get originalUrl; TourStop? stopById(String id); int indexOfStop(String id); }`
  - `class ProjectDriver { String path; String source; }`
  - `class TourStop { id, StopKind kind, title, file, LineRange lines, explanation, SectionHelp help, TourQuestion? question, RecordedRun? run; bool get isScored; }`
  - `class TourQuestion { prompt, List<TourChoice> choices, correctChoiceId; bool isCorrect(String choiceId); TourChoice get correctChoice; TourChoice? choice(String id); }`
  - `class TourChoice { id, text, why }`
  - `class RecordedRun { const RecordedRun({required prompt, required files, required expectedOutput}); String get entry; String get folder; String relativePath(String path); }`
  - Fixture (`test/testing/project_fixture.dart`): `sampleCommit`, `sampleGreetPy`, `sampleMainPy`, `sampleDriverPy`, `sampleLicence`, `sampleProjectFiles` (fetched files), `sampleProjectTexts` (with the driver), `Map<String, Object?> sampleProjectJson()`, `final Project sampleProject`.

- [ ] **Step 1: Write the fixture project**

`test/testing/project_fixture.dart`:

```dart
import 'package:reading_good_code/domain/models/project.dart';

/// A made-up project for code, UI and CI tests; the real projects in
/// `content/projects/` are never used by tests.
const String sampleCommit = '0123456789abcdef0123456789abcdef01234567';

const String sampleGreetPy = 'def greet(name):\n'
    '    """Return a friendly greeting."""\n'
    '    return f"Hello, {name}!"\n';

const String sampleMainPy = 'from greet import greet\n'
    '\n'
    'for name in ["Ada", "Grace"]:\n'
    '    print(greet(name))\n';

const String sampleDriverPy = '# Written for this tour.\n'
    'from greet import greet\n'
    'print(greet("tour"))\n';

const String sampleLicence = 'MIT License\n'
    '\n'
    'Copyright (c) 2026 Sample Author\n'
    '\n'
    'Permission is hereby granted, free of charge, to any person obtaining '
    'a copy of this software.\n';

/// The fetched files of [sampleProject], by path (no driver).
const Map<String, String> sampleProjectFiles = {
  'src/greet.py': sampleGreetPy,
  'src/main.py': sampleMainPy,
};

/// What `ProjectRepository.getFiles` returns for [sampleProject]: the
/// fetched files plus the driver.
const Map<String, String> sampleProjectTexts = {
  ...sampleProjectFiles,
  'src/tour_run.py': sampleDriverPy,
};

Map<String, Object?> _help(String stopId, {bool withHints = true}) =>
    <String, Object?>{
      'sectionId': stopId,
      'hints': withHints
          ? <Object?>[
              'Look at the last line of the function.',
              'It returns a string built with an f-string.',
            ]
          : <Object?>[],
      'walkthrough': <Object?>[],
      'mistakes': <Object?>[],
      'questions': <Object?>[
        <String, Object?>{
          'question': 'Why read before running?',
          'answer': 'Reading tells you what to expect.',
        },
        <String, Object?>{
          'question': 'What is an f-string?',
          'answer': 'A string with values filled in between braces.',
        },
      ],
    };

Map<String, Object?> _choice(String id, String text, String why) =>
    <String, Object?>{'id': id, 'text': text, 'why': why};

/// A small, valid project file as decoded JSON: six stops (read, predict,
/// read, run, read on the driver, predict). Every call returns a fresh
/// copy, so a test can break one field.
Map<String, Object?> sampleProjectJson() => <String, Object?>{
      'schemaVersion': 6,
      'id': 'sample-project',
      'title': 'Sample greeter',
      'summary': 'Two tiny Python files that greet people.',
      'language': 'python',
      'repo': 'sample-owner/sample-repo',
      'commit': sampleCommit,
      'licence': 'MIT',
      'licenceFile': 'LICENSE',
      'copyright': 'Copyright (c) 2026 Sample Author',
      'files': <Object?>['src/greet.py', 'src/main.py'],
      'driver': <String, Object?>{
        'path': 'src/tour_run.py',
        'source': sampleDriverPy,
      },
      'tour': <Object?>[
        <String, Object?>{
          'id': 'sample-project.intro',
          'kind': 'read',
          'title': 'Meet greet',
          'file': 'src/greet.py',
          'lines': <Object?>[1, 1],
          'explanation': 'greet takes one name.',
          'help': _help('sample-project.intro', withHints: false),
        },
        <String, Object?>{
          'id': 'sample-project.greet',
          'kind': 'predict',
          'title': 'What greet returns',
          'file': 'src/greet.py',
          'lines': <Object?>[1, 3],
          'explanation': 'The last line builds the greeting.',
          'question': <String, Object?>{
            'prompt': 'What does greet("Ada") return?',
            'choices': <Object?>[
              _choice('a', '"Ada"', 'That is only the name.'),
              _choice('b', '"Hello, Ada!"',
                  'The f-string puts the name between Hello and the !.'),
              _choice('c', 'Nothing', 'The return line hands back a value.'),
            ],
            'correctChoiceId': 'b',
          },
          'help': _help('sample-project.greet'),
        },
        <String, Object?>{
          'id': 'sample-project.loop',
          'kind': 'read',
          'title': 'The loop',
          'file': 'src/main.py',
          'lines': <Object?>[3, 4],
          'explanation': 'The loop greets each name in turn.',
          'help': _help('sample-project.loop', withHints: false),
        },
        <String, Object?>{
          'id': 'sample-project.output',
          'kind': 'run',
          'title': 'Run main.py',
          'file': 'src/main.py',
          'lines': <Object?>[1, 4],
          'explanation': 'main.py imports greet and prints two greetings.',
          'run': <String, Object?>{
            'prompt': 'What will main.py print?',
            'files': <Object?>['src/greet.py', 'src/main.py'],
            'expectedOutput': 'Hello, Ada!\nHello, Grace!\n',
          },
          'help': _help('sample-project.output'),
        },
        <String, Object?>{
          'id': 'sample-project.driver',
          'kind': 'read',
          'title': 'The tour driver',
          'file': 'src/tour_run.py',
          'lines': <Object?>[1, 3],
          'explanation': 'A file written for this tour.',
          'help': _help('sample-project.driver', withHints: false),
        },
        <String, Object?>{
          'id': 'sample-project.wrap',
          'kind': 'predict',
          'title': 'How many lines',
          'file': 'src/main.py',
          'lines': <Object?>[3, 4],
          'explanation': 'Count the names.',
          'question': <String, Object?>{
            'prompt': 'How many lines does main.py print?',
            'choices': <Object?>[
              _choice('a', 'One', 'There are two names.'),
              _choice('b', 'Two', 'One line per name.'),
            ],
            'correctChoiceId': 'b',
          },
          'help': _help('sample-project.wrap'),
        },
      ],
    };

final Project sampleProject = Project.fromJson(sampleProjectJson());
```

- [ ] **Step 2: Write the failing test**

`test/domain/models/project_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/project.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';

import '../../testing/project_fixture.dart';

Map<String, Object?> _stop(Map<String, Object?> json, int index) =>
    (json['tour']! as List<Object?>)[index]! as Map<String, Object?>;

void main() {
  test('parses the fixture project', () {
    final project = Project.fromJson(sampleProjectJson());

    expect(project.id, 'sample-project');
    expect(project.language, CodeLanguage.python);
    expect(project.files, ['src/greet.py', 'src/main.py']);
    expect(project.driver!.path, 'src/tour_run.py');
    expect(project.allPaths, ['src/greet.py', 'src/main.py', 'src/tour_run.py']);
    expect(project.isDriver('src/tour_run.py'), isTrue);
    expect(project.tour.map((s) => s.kind), [
      StopKind.read,
      StopKind.predict,
      StopKind.read,
      StopKind.run,
      StopKind.read,
      StopKind.predict,
    ]);
    final predict = project.tour[1];
    expect(predict.lines, const LineRange(1, 3));
    expect(predict.question!.correctChoice.text, '"Hello, Ada!"');
    expect(predict.question!.isCorrect('a'), isFalse);
    expect(predict.help.sectionId, 'sample-project.greet');
    expect(predict.isScored, isTrue);
    expect(project.tour.first.isScored, isFalse);
    final run = project.tour[3].run!;
    expect(run.entry, 'src/main.py');
    expect(run.folder, 'src/');
    expect(run.relativePath('src/greet.py'), 'greet.py');
    expect(project.indexOfStop('sample-project.loop'), 2);
    expect(project.stopById('sample-project.nope'), isNull);
  });

  test('builds the jsDelivr and GitHub links from the pinned commit', () {
    expect(
      sampleProject.fileUrl('src/greet.py').toString(),
      'https://cdn.jsdelivr.net/gh/sample-owner/sample-repo@$sampleCommit/src/greet.py',
    );
    expect(sampleProject.originalUrl,
        'https://github.com/sample-owner/sample-repo/tree/$sampleCommit');
  });

  test('a run entry at the top level has an empty folder', () {
    const run = RecordedRun(
      prompt: 'p',
      files: ['src/index.ts', 'tour.ts'],
      expectedOutput: 'x\n',
    );
    expect(run.entry, 'tour.ts');
    expect(run.folder, '');
    expect(run.relativePath('src/index.ts'), 'src/index.ts');
  });

  group('rejects', () {
    void expectRejected(void Function(Map<String, Object?> json) breakIt) {
      final json = sampleProjectJson();
      breakIt(json);
      expect(() => Project.fromJson(json), throwsFormatException);
    }

    test('schemaVersion 5', () => expectRejected((j) => j['schemaVersion'] = 5));
    test('an unknown key', () => expectRejected((j) => j['tuor'] = <Object?>[]));
    test('a language projects cannot use',
        () => expectRejected((j) => j['language'] = 'java'));
    test('a predict stop without a question',
        () => expectRejected((j) => _stop(j, 1).remove('question')));
    test('a read stop with a run', () {
      expectRejected((j) => _stop(j, 0)['run'] = _stop(j, 3)['run']);
    });
    test('a stop id without the project prefix',
        () => expectRejected((j) => _stop(j, 0)['id'] = 'other.intro'));
    test('lines that end before they start',
        () => expectRejected((j) => _stop(j, 0)['lines'] = <Object?>[3, 1]));
    test('a correctChoiceId that names no choice', () {
      expectRejected((j) {
        (_stop(j, 1)['question']! as Map<String, Object?>)['correctChoiceId'] =
            'z';
      });
    });
    test('more than four choices', () {
      expectRejected((j) {
        final question = _stop(j, 1)['question']! as Map<String, Object?>;
        final choices = question['choices']! as List<Object?>;
        question['choices'] = <Object?>[
          ...choices,
          <String, Object?>{'id': 'd', 'text': 'd', 'why': 'd'},
          <String, Object?>{'id': 'e', 'text': 'e', 'why': 'e'},
        ];
      });
    });
    test('a choice without a why', () {
      expectRejected((j) {
        final question = _stop(j, 1)['question']! as Map<String, Object?>;
        ((question['choices']! as List<Object?>).first!
                as Map<String, Object?>)
            .remove('why');
      });
    });
  });
}
```

- [ ] **Step 3: Run it to see it fail**

Run: `flutter test test/domain/models/project_test.dart`
Expected: FAIL, `project.dart` doesn't exist.

- [ ] **Step 4: Bump the schema version and expose the help parser**

`lib/domain/models/schema_version.dart`: add the line `/// 6: adds projects (Extra credit tours); only project files use it.` to the doc comment, change `newestSchemaVersion` to `6`, and add at the end:

```dart
/// The version project files are written in.
const int projectsSinceVersion = 6;
```

`lib/domain/models/teacher_notes.dart`, in `class SectionHelp`, right after `factory SectionHelp._fromFields(...) { ... }`:

```dart
  /// Reads help in this shape from another file: a tour stop's `help` in a
  /// project file.
  factory SectionHelp.fromFields(JsonFields fields) =>
      SectionHelp._fromFields(fields);
```

- [ ] **Step 5: Write the model**

`lib/domain/models/project.dart`:

```dart
import 'json_fields.dart';
import 'lesson.dart';
import 'schema_version.dart';
import 'teacher_notes.dart';

/// The only licences a project may carry, as SPDX identifiers.
const Set<String> allowedLicences = {
  'MIT',
  'ISC',
  'BSD-2-Clause',
  'BSD-3-Clause',
};

/// The languages a project may be written in.
const Set<CodeLanguage> projectLanguages = {
  CodeLanguage.python,
  CodeLanguage.typescript,
  CodeLanguage.sql,
};

const int _lineRangeLength = 2;
const int _minChoices = 2;
const int _maxChoices = 4;

// The keys each object in a project file may have; any other key is
// rejected, so a typo fails instead of being ignored.
const Set<String> _projectKeys = {
  'schemaVersion',
  'id',
  'title',
  'summary',
  'language',
  'repo',
  'commit',
  'licence',
  'licenceFile',
  'copyright',
  'excerpt',
  'files',
  'driver',
  'tour',
};
const Set<String> _driverKeys = {'path', 'source'};
const Set<String> _stopKeys = {
  'id',
  'kind',
  'title',
  'file',
  'lines',
  'explanation',
  'question',
  'run',
  'help',
};
const Set<String> _questionKeys = {'prompt', 'choices', 'correctChoiceId'};
const Set<String> _choiceKeys = {'id', 'text', 'why'};
const Set<String> _runKeys = {'prompt', 'files', 'expectedOutput'};

enum StopKind { read, predict, run }

/// A small open-source project and its guided tour, as described in the
/// "Projects" section of `docs/contract.md`. Its files are fetched from
/// jsDelivr at [commit]; only the [driver] ships inside the app.
class Project {
  const Project({
    required this.id,
    required this.title,
    required this.summary,
    required this.language,
    required this.repo,
    required this.commit,
    required this.licence,
    required this.licenceFile,
    required this.copyright,
    required this.files,
    required this.tour,
    this.excerpt,
    this.driver,
  });

  factory Project.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json)..onlyKeys(_projectKeys);
    fields.schemaVersion(
      oldest: projectsSinceVersion,
      newest: newestSchemaVersion,
    );
    final id = fields.string('id');
    final language = fields.oneOf('language', CodeLanguage.values);
    if (!projectLanguages.contains(language)) {
      throw FormatException(
        '"language" must be one of '
        '${projectLanguages.map((l) => l.name).join(', ')}',
        language.name,
      );
    }
    final driver = fields.optionalObject('driver');
    return Project(
      id: id,
      title: fields.string('title'),
      summary: fields.string('summary'),
      language: language,
      repo: fields.string('repo'),
      commit: fields.string('commit'),
      licence: fields.string('licence'),
      licenceFile: fields.string('licenceFile'),
      copyright: fields.string('copyright'),
      excerpt: fields.optionalString('excerpt'),
      files: fields.strings('files'),
      driver: driver == null ? null : ProjectDriver._fromFields(driver),
      tour: List.unmodifiable(
        fields.objects('tour').map((s) => TourStop._fromFields(s, id)),
      ),
    );
  }

  final String id;
  final String title;
  final String summary;
  final CodeLanguage language;

  /// `<owner>/<repo>` on GitHub.
  final String repo;

  /// The pinned 40-character commit SHA every file is fetched at.
  final String commit;

  /// An SPDX identifier from [allowedLicences].
  final String licence;

  /// The licence file's path in the repo, checked in CI.
  final String licenceFile;

  /// The copyright line, exactly as the licence file has it.
  final String copyright;

  /// Set when the files are an excerpt of a larger project: says so.
  final String? excerpt;

  /// Paths in the repo, fetched when the project opens.
  final List<String> files;

  /// A small file written for this tour, bundled rather than fetched.
  final ProjectDriver? driver;
  final List<TourStop> tour;

  /// Every path a stop or run may name: the fetched files, then the driver.
  List<String> get allPaths => List.unmodifiable([
        ...files,
        if (driver case final driver?) driver.path,
      ]);

  bool isDriver(String path) => driver?.path == path;

  Uri fileUrl(String path) =>
      Uri.parse('https://cdn.jsdelivr.net/gh/$repo@$commit/$path');

  String get originalUrl => 'https://github.com/$repo/tree/$commit';

  TourStop? stopById(String id) {
    for (final stop in tour) {
      if (stop.id == id) return stop;
    }
    return null;
  }

  /// The stop's index in [tour], or -1.
  int indexOfStop(String id) => tour.indexWhere((stop) => stop.id == id);
}

/// A file written for the tour, covered by this repo's licence.
class ProjectDriver {
  const ProjectDriver({required this.path, required this.source});

  factory ProjectDriver._fromFields(JsonFields fields) {
    fields.onlyKeys(_driverKeys);
    return ProjectDriver(
      path: fields.string('path'),
      source: fields.string('source'),
    );
  }

  final String path;
  final String source;
}

/// One stop of a tour: some lines of one file and what they do.
class TourStop {
  const TourStop({
    required this.id,
    required this.kind,
    required this.title,
    required this.file,
    required this.lines,
    required this.explanation,
    required this.help,
    this.question,
    this.run,
  });

  factory TourStop._fromFields(JsonFields fields, String projectId) {
    fields.onlyKeys(_stopKeys);
    final id = fields.string('id');
    if (!id.startsWith('$projectId.')) {
      throw FormatException('Stop id must start with "$projectId."', id);
    }
    final kind = fields.oneOf('kind', StopKind.values);
    final question = fields.optionalObject('question');
    final run = fields.optionalObject('run');
    if ((kind == StopKind.predict) != (question != null)) {
      throw FormatException(
        '"question" must be present for predict stops and absent otherwise',
        id,
      );
    }
    if ((kind == StopKind.run) != (run != null)) {
      throw FormatException(
        '"run" must be present for run stops and absent otherwise',
        id,
      );
    }
    return TourStop(
      id: id,
      kind: kind,
      title: fields.string('title'),
      file: fields.string('file'),
      lines: _lineRange(fields, 'lines'),
      explanation: fields.string('explanation'),
      help: SectionHelp.fromFields(fields.object('help')),
      question: question == null ? null : TourQuestion._fromFields(question),
      run: run == null ? null : RecordedRun._fromFields(run),
    );
  }

  final String id;
  final StopKind kind;
  final String title;

  /// A path from the project's files or its driver.
  final String file;
  final LineRange lines;
  final String explanation;

  /// Offline notes: hints, learner questions, common mistakes.
  final SectionHelp help;

  /// Present exactly on predict stops.
  final TourQuestion? question;

  /// Present exactly on run stops.
  final RecordedRun? run;

  /// Predict and run stops score; read stops don't.
  bool get isScored => kind != StopKind.read;
}

LineRange _lineRange(JsonFields fields, String key) {
  final [start, end] = fields.integers(key, length: _lineRangeLength, min: 1);
  if (end < start) {
    throw FormatException('"$key" must not end before it starts', [start, end]);
  }
  return LineRange(start, end);
}

/// A predict stop's multiple-choice question, with a "why" for every choice.
class TourQuestion {
  const TourQuestion({
    required this.prompt,
    required this.choices,
    required this.correctChoiceId,
  });

  factory TourQuestion._fromFields(JsonFields fields) {
    fields.onlyKeys(_questionKeys);
    final choices = fields
        .objects('choices', minLength: _minChoices)
        .map(TourChoice._fromFields)
        .toList(growable: false);
    if (choices.length > _maxChoices) {
      throw const FormatException('At most $_maxChoices choices allowed');
    }
    final ids = {for (final choice in choices) choice.id};
    if (ids.length != choices.length) {
      throw const FormatException('Choice ids must be unique');
    }
    final correctChoiceId = fields.string('correctChoiceId');
    if (!ids.contains(correctChoiceId)) {
      throw FormatException('correctChoiceId matches no choice', correctChoiceId);
    }
    return TourQuestion(
      prompt: fields.string('prompt'),
      choices: List.unmodifiable(choices),
      correctChoiceId: correctChoiceId,
    );
  }

  final String prompt;
  final List<TourChoice> choices;
  final String correctChoiceId;

  bool isCorrect(String choiceId) => choiceId == correctChoiceId;

  TourChoice get correctChoice =>
      choices.firstWhere((choice) => choice.id == correctChoiceId);

  TourChoice? choice(String id) {
    for (final choice in choices) {
      if (choice.id == id) return choice;
    }
    return null;
  }
}

class TourChoice {
  const TourChoice({required this.id, required this.text, required this.why});

  factory TourChoice._fromFields(JsonFields fields) {
    fields.onlyKeys(_choiceKeys);
    return TourChoice(
      id: fields.string('id'),
      text: fields.string('text'),
      why: fields.string('why'),
    );
  }

  final String id;
  final String text;

  /// Why this choice is right, or why it is tempting but wrong.
  final String why;
}

/// A run stop's program and its recorded output, verified in CI. [files]
/// are in run order and the last one is the entry point; D2's live Run
/// button needs exactly this.
class RecordedRun {
  const RecordedRun({
    required this.prompt,
    required this.files,
    required this.expectedOutput,
  });

  factory RecordedRun._fromFields(JsonFields fields) {
    fields.onlyKeys(_runKeys);
    return RecordedRun(
      prompt: fields.string('prompt'),
      files: fields.strings('files'),
      expectedOutput: fields.string('expectedOutput'),
    );
  }

  /// What the learner is asked to predict.
  final String prompt;
  final List<String> files;

  /// Exact stdout of the entry point.
  final String expectedOutput;

  String get entry => files.last;

  /// The entry's folder with a trailing `/`, or '' at the top level.
  String get folder {
    final slash = entry.lastIndexOf('/');
    return slash == -1 ? '' : entry.substring(0, slash + 1);
  }

  /// [path] relative to [folder]; [path] must be inside it.
  String relativePath(String path) => path.substring(folder.length);
}
```

- [ ] **Step 6: Run the tests and analyze**

Run: `dart format lib/domain/models/project.dart lib/domain/models/schema_version.dart lib/domain/models/teacher_notes.dart test/domain/models/project_test.dart test/testing/project_fixture.dart && flutter test test/domain test/content && flutter analyze`
Expected: all pass (the existing `schemaVersion = newestSchemaVersion + 1` tests now use 7 and still fail to parse, as they should); `No issues found!`

- [ ] **Step 7: Commit**

```bash
git add lib/domain/models/project.dart lib/domain/models/schema_version.dart lib/domain/models/teacher_notes.dart test/domain/models/project_test.dart test/testing/project_fixture.dart
git commit -m "feat: project and tour stop model, schema version 6"
```

---

### Task 2: Project rules, the contract and the asset folder

**Files:**
- Create: `lib/domain/project_check.dart`, `content/projects/.gitkeep` (empty)
- Modify: `pubspec.yaml` (assets), `docs/contract.md`, `test/content/contract_test.dart`
- Test: `test/domain/project_check_test.dart`

**Interfaces:**
- Consumes: `Project`, `TourStop`, `RecordedRun`, `StopKind`, `allowedLicences` (Task 1); `codeLines` (exported by `teacher_notes.dart`).
- Produces:
  - `const int minStops = 6, maxStops = 10, maxProjectPaths = 7, maxProjectLines = 400, maxDriverLines = 20;`
  - `List<String> checkProject(Project project)`: every offline rule broken, in words an author can act on; empty when good.
  - `List<String> checkProjectFiles(Project project, Map<String, String> texts)`: the rules that need the fetched text (`texts` holds every path in `allPaths`).
  - `List<String> importSpecifiers(String source)`: the module names a TypeScript file imports.

- [ ] **Step 1: Write the failing test**

`test/domain/project_check_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/project.dart';
import 'package:reading_good_code/domain/project_check.dart';

import '../testing/project_fixture.dart';

List<Object?> _tour(Map<String, Object?> json) =>
    json['tour']! as List<Object?>;

Map<String, Object?> _stop(Map<String, Object?> json, int index) =>
    _tour(json)[index]! as Map<String, Object?>;

Map<String, Object?> _help(Map<String, Object?> json, int index) =>
    _stop(json, index)['help']! as Map<String, Object?>;

List<String> _problems(void Function(Map<String, Object?> json) breakIt) {
  final json = sampleProjectJson();
  breakIt(json);
  return checkProject(Project.fromJson(json));
}

Matcher _mentions(String text) => contains(contains(text));

void main() {
  test('the fixture project passes', () {
    expect(checkProject(sampleProject), isEmpty);
    expect(checkProjectFiles(sampleProject, sampleProjectTexts), isEmpty);
  });

  group('checkProject', () {
    test('a licence outside the allowed four', () {
      expect(_problems((j) => j['licence'] = 'Apache-2.0'),
          _mentions('licence "Apache-2.0"'));
    });

    test('a commit that is not a full SHA', () {
      expect(_problems((j) => j['commit'] = 'abc123'),
          _mentions('40-character'));
    });

    test('a repo that is not owner/name', () {
      expect(_problems((j) => j['repo'] = 'nope'), _mentions('repo "nope"'));
    });

    test('a file with the wrong extension', () {
      expect(
        _problems((j) =>
            j['files'] = <Object?>['src/greet.py', 'src/main.py', 'a.txt']),
        _mentions('a.txt: files in a Python project end in .py'),
      );
    });

    test('eight paths counting the driver', () {
      expect(
        _problems((j) => j['files'] = <Object?>[
              for (var i = 0; i < 5; i++) 'src/f$i.py',
              'src/greet.py',
              'src/main.py',
            ]),
        _mentions('at most 7'),
      );
    });

    test('a driver that is also a listed file', () {
      expect(
        _problems((j) => j['files'] =
            <Object?>['src/greet.py', 'src/main.py', 'src/tour_run.py']),
        _mentions('listed once'),
      );
    });

    test('a driver over 20 lines', () {
      expect(
        _problems((j) => (j['driver']! as Map<String, Object?>)['source'] =
            List.filled(21, 'print(1)').join('\n')),
        _mentions('at most 20'),
      );
    });

    test('too few stops', () {
      expect(_problems((j) => _tour(j).removeLast()), _mentions('6 to 10'));
    });

    test('no run stop', () {
      expect(
        _problems((j) {
          _tour(j).removeAt(3);
          _tour(j).add(<String, Object?>{
            ..._stop(j, 0),
            'id': 'sample-project.extra',
            'help': <String, Object?>{
              ..._help(j, 0),
              'sectionId': 'sample-project.extra',
            },
          });
        }),
        _mentions('at least one run stop'),
      );
    });

    test('a slug that is not kebab-case', () {
      expect(
        _problems((j) {
          _stop(j, 0)['id'] = 'sample-project.Intro_1';
          _help(j, 0)['sectionId'] = 'sample-project.Intro_1';
        }),
        _mentions('kebab-case'),
      );
    });

    test('a stop on a file the project does not list', () {
      expect(_problems((j) => _stop(j, 0)['file'] = 'src/other.py'),
          _mentions('is not one of the project'));
    });

    test('driver lines past its end', () {
      expect(_problems((j) => _stop(j, 4)['lines'] = <Object?>[1, 9]),
          _mentions('go past line 3'));
    });

    test('help for another stop', () {
      expect(_problems((j) => _help(j, 1)['sectionId'] = 'sample-project.x'),
          _mentions('help.sectionId'));
    });

    test('a predict stop with one hint', () {
      expect(
        _problems((j) => _help(j, 1)['hints'] = <Object?>['Only one.']),
        _mentions('2 to 3 hints'),
      );
    });

    test('a walkthrough in a stop', () {
      expect(
        _problems((j) => _help(j, 1)['walkthrough'] = <Object?>[
              <String, Object?>{'lines': <Object?>[1, 1], 'text': 'x'},
            ]),
        _mentions('walkthrough must be empty'),
      );
    });

    test('one learner question', () {
      expect(
        _problems((j) => (_help(j, 1)['questions']! as List<Object?>)
            .removeLast()),
        _mentions('2 to 4 learner questions'),
      );
    });

    test('a run file outside the entry folder', () {
      expect(
        _problems((j) {
          j['files'] = <Object?>['src/greet.py', 'src/main.py', 'lib/x.py'];
          (_stop(j, 3)['run']! as Map<String, Object?>)['files'] =
              <Object?>['lib/x.py', 'src/main.py'];
        }),
        _mentions('must be in "src/"'),
      );
    });
  });

  group('checkProjectFiles', () {
    test('a file with no text', () {
      final texts = {...sampleProjectTexts}..remove('src/main.py');
      expect(checkProjectFiles(sampleProject, texts),
          _mentions('src/main.py: no text'));
    });

    test('stop lines past the end of the fetched file', () {
      final texts = {...sampleProjectTexts, 'src/main.py': 'a\nb\n'};
      expect(checkProjectFiles(sampleProject, texts),
          _mentions('go past line 2, the last line of src/main.py'));
    });

    test('more than 400 lines in all', () {
      final texts = {
        ...sampleProjectTexts,
        'src/main.py': List.filled(400, 'pass').join('\n'),
      };
      expect(checkProjectFiles(sampleProject, texts), _mentions('at most 400'));
    });
  });

  test('importSpecifiers finds import, export-from and require', () {
    const source = "import mitt from './src/index';\n"
        "import type { Emitter } from \"mitt\";\n"
        "export { x } from '../x';\n"
        "import './side-effect';\n"
        "const fs = require('fs');\n";
    expect(importSpecifiers(source),
        ['./src/index', 'mitt', '../x', './side-effect', 'fs']);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/domain/project_check_test.dart`
Expected: FAIL, `project_check.dart` doesn't exist.

- [ ] **Step 3: Write the checks**

`lib/domain/project_check.dart`:

```dart
import 'models/lesson.dart';
import 'models/project.dart';
import 'models/teacher_notes.dart';

const int minStops = 6;
const int maxStops = 10;

/// Under 8 files, counting the driver.
const int maxProjectPaths = 7;

/// "About 400 lines", as a hard limit on every file plus the driver.
const int maxProjectLines = 400;
const int maxDriverLines = 20;
const int _minHints = 2;
const int _maxHints = 3;
const int _maxMistakes = 3;
const int _minQuestions = 2;
const int _maxQuestions = 4;

final RegExp _kebab = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');
final RegExp _commit = RegExp(r'^[0-9a-f]{40}$');
final RegExp _repo = RegExp(r'^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$');
final RegExp _moduleName = RegExp(
  r'''\bfrom\s+['"]([^'"]+)['"]|\bimport\s+['"]([^'"]+)['"]|\brequire\(\s*['"]([^'"]+)['"]''',
);

const Map<CodeLanguage, String> _extensions = {
  CodeLanguage.python: '.py',
  CodeLanguage.typescript: '.ts',
  CodeLanguage.sql: '.sql',
};

/// Every rule in the "Projects" section of `docs/contract.md` that can be
/// checked without the fetched files, each in words a content author can
/// act on. Empty when the project is good. The contract test runs this;
/// the app does not.
List<String> checkProject(Project project) => List.unmodifiable([
      ..._checkHeader(project),
      ..._checkPaths(project),
      ..._checkTour(project),
    ]);

/// The rules that need the fetched text of every file ([texts] by path,
/// driver included). `tool/verify_projects.dart` runs this.
List<String> checkProjectFiles(Project project, Map<String, String> texts) {
  final lineCounts = {
    for (final entry in texts.entries) entry.key: codeLines(entry.value).length,
  };
  final total = lineCounts.values.fold(0, (sum, count) => sum + count);
  return List.unmodifiable([
    for (final path in project.allPaths)
      if (!texts.containsKey(path)) '$path: no text for this file',
    if (total > maxProjectLines)
      'the project has $total lines; at most $maxProjectLines',
    for (final stop in project.tour)
      if (lineCounts[stop.file] case final count? when stop.lines.end > count)
        '${stop.id}: lines ${stop.lines} go past line $count, the last line '
            'of ${stop.file}',
    if (project.language == CodeLanguage.typescript)
      for (final entry in texts.entries)
        for (final name in importSpecifiers(entry.value))
          if (!name.startsWith('.'))
            '${entry.key}: imports "$name"; only relative imports are allowed',
  ]);
}

/// The module names [source] imports, exports from or requires, in order.
List<String> importSpecifiers(String source) => List.unmodifiable([
      for (final match in _moduleName.allMatches(source))
        match.group(1) ?? match.group(2) ?? match.group(3)!,
    ]);

List<String> _checkHeader(Project project) => [
      if (!_kebab.hasMatch(project.id)) 'id "${project.id}" must be kebab-case',
      if (!_repo.hasMatch(project.repo))
        'repo "${project.repo}" must be <owner>/<repo>',
      if (!_commit.hasMatch(project.commit))
        'commit "${project.commit}" must be a 40-character lowercase SHA',
      if (!allowedLicences.contains(project.licence))
        'licence "${project.licence}" must be one of '
            '${allowedLicences.join(', ')}',
    ];

List<String> _checkPaths(Project project) {
  final paths = project.allPaths;
  final extension = _extensions[project.language]!;
  final driver = project.driver;
  final driverLines = driver == null ? 0 : codeLines(driver.source).length;
  return [
    if (paths.toSet().length != paths.length)
      'files: every path must be listed once, and the driver must not be '
          'one of them',
    if (paths.length > maxProjectPaths)
      'the project has ${paths.length} files counting the driver; at most '
          '$maxProjectPaths',
    for (final path in paths)
      if (!path.endsWith(extension))
        '$path: files in a ${project.language.label} project end in '
            '$extension',
    if (driver != null && driverLines > maxDriverLines)
      'driver: ${driver.path} has $driverLines lines; at most '
          '$maxDriverLines',
  ];
}

List<String> _checkTour(Project project) {
  final tour = project.tour;
  final ids = [for (final stop in tour) stop.id];
  return [
    if (tour.length < minStops || tour.length > maxStops)
      'tour: has ${tour.length} stops; it needs $minStops to $maxStops',
    if (ids.toSet().length != ids.length) 'tour: stop ids must be unique',
    if (!tour.any((stop) => stop.kind == StopKind.predict))
      'tour: needs at least one predict stop',
    if (!tour.any((stop) => stop.kind == StopKind.run))
      'tour: needs at least one run stop',
    for (final stop in tour) ..._checkStop(project, stop),
  ];
}

List<String> _checkStop(Project project, TourStop stop) {
  final id = stop.id;
  final slug = id.substring(project.id.length + 1);
  final driver = project.driver;
  final driverLines = driver == null ? 0 : codeLines(driver.source).length;
  return [
    if (!_kebab.hasMatch(slug))
      '$id: the part after "${project.id}." must be kebab-case',
    if (!project.allPaths.contains(stop.file))
      '$id: file "${stop.file}" is not one of the project\'s files',
    if (driver != null &&
        stop.file == driver.path &&
        stop.lines.end > driverLines)
      '$id: lines ${stop.lines} go past line $driverLines, the last line of '
          '${driver.path}',
    ..._checkHelp(stop),
    if (stop.run case final run?) ..._checkRun(project, id, run),
  ];
}

List<String> _checkHelp(TourStop stop) {
  final id = stop.id;
  final help = stop.help;
  final hints = help.hints.length;
  final questions = help.questions.length;
  return [
    if (help.sectionId != id) '$id: help.sectionId must be "$id"',
    if (help.walkthrough.isNotEmpty)
      '$id: help.walkthrough must be empty; the tour is the walkthrough',
    if (stop.isScored && (hints < _minHints || hints > _maxHints))
      '$id: a predict or run stop needs $_minHints to $_maxHints hints',
    if (!stop.isScored && hints > _maxHints) '$id: at most $_maxHints hints',
    if (help.mistakes.length > _maxMistakes)
      '$id: at most $_maxMistakes common mistakes',
    if (questions < _minQuestions || questions > _maxQuestions)
      '$id: needs $_minQuestions to $_maxQuestions learner questions',
  ];
}

List<String> _checkRun(Project project, String id, RecordedRun run) {
  final folder = run.folder;
  final where = folder.isEmpty ? '(the top level)' : folder;
  return [
    if (run.files.toSet().length != run.files.length)
      '$id: run.files must list each file once',
    for (final path in run.files) ...[
      if (!project.allPaths.contains(path))
        '$id: run file "$path" is not one of the project\'s files',
      if (project.language != CodeLanguage.sql && !path.startsWith(folder))
        '$id: run file "$path" must be in "$where", the entry\'s folder, or '
            'below it',
    ],
  ];
}
```

The run-folder message for the fixture reads `must be in "src/", the entry's folder, or below it`, which the test matches.

- [ ] **Step 4: Run the tests**

Run: `dart format lib/domain/project_check.dart test/domain/project_check_test.dart && flutter test test/domain/project_check_test.dart test/architecture`
Expected: all pass.

- [ ] **Step 5: Add the asset folder**

Create the empty file `content/projects/.gitkeep`. In `pubspec.yaml`, under `flutter: assets:`, add `- content/projects/` right after `- content/teacher/`.

- [ ] **Step 6: Write the failing contract test**

`test/content/contract_test.dart`: add these imports:

```dart
import 'package:reading_good_code/domain/models/project.dart';
import 'package:reading_good_code/domain/project_check.dart';
```

and, as the last group inside `main()`:

```dart
  group('projects', () {
    // Optional: the folder may hold no JSON files (tests use the fixture
    // project, never these). Read as text, so a file that isn't valid JSON
    // fails its own check by path.
    final projectFiles = Directory('content/projects').existsSync()
        ? [
            for (final file in Directory('content/projects')
                .listSync()
                .whereType<File>()
                .where((f) => f.path.endsWith('.json')))
              file,
          ]
        : const <File>[];

    test('each file is named after its id and passes checkProject', () {
      for (final file in projectFiles) {
        final fileName = file.uri.pathSegments.last.replaceAll('.json', '');
        final path = 'content/projects/$fileName.json';
        try {
          final project = Project.fromJson(
              jsonDecode(file.readAsStringSync()) as Map<String, Object?>);
          expect(project.id, fileName, reason: path);
          expect(checkProject(project), isEmpty, reason: path);
        } on TestFailure {
          rethrow;
        } on Object catch (error) {
          fail('$path: $error');
        }
      }
    });

    test('the projects folder exists and is listed in pubspec.yaml', () {
      expect(Directory('content/projects').existsSync(), isTrue);
      expect(File('pubspec.yaml').readAsStringSync(),
          contains('- content/projects/'));
    });

    test('only project files use schemaVersion $projectsSinceVersion', () {
      final others = [
        ...lessonJson.values,
        ...quizJson.values,
        ..._readDirectory('content/languages').values,
        ..._readGuides().values,
        ..._readDirectory('content/teacher').values,
      ];
      for (final json in others) {
        expect(json['schemaVersion'], lessThan(projectsSinceVersion));
      }
    });
  });
```

Run: `flutter test test/content/contract_test.dart`
Expected: PASS if Step 5 is done (there are no project JSON files yet, so the first test checks nothing). To see the pubspec test fail first, run it before Step 5.

- [ ] **Step 7: Document the contract**

`docs/contract.md`:

1. In "Versions", change "The app reads `schemaVersion` 1 to 5." to "The app reads `schemaVersion` 1 to 6." and add the row:

```markdown
| 6 | Adds projects for Extra credit tours; only project files use it (approved 2026-09-29) |
```

2. Insert this section right before `## Progress`:

````markdown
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
| `files` | string[] | paths in the repo, fetched from `https://cdn.jsdelivr.net/gh/<repo>@<commit>/<path>` when a learner opens the project; each ends in `.py`, `.ts` or `.sql` to match `language` |
| `driver` | Driver? | a file written for the tour |
| `tour` | Stop[] | 6–10 stops, at least one `predict` and one `run` |

Size: at most 7 paths counting the driver (under 8 files) and at most 400
lines in all, driver included (CI). Python uses the standard library only
(CI runs plain `python3`); TypeScript imports only relative paths (CI);
SQL is schema, seed data and queries.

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
````

3. At the end of the file, add:

```markdown
## Tour progress

Stored on the device only, one record per project under `tour.<projectId>`:
`attempt` (the tour in progress, or `null`: `stopIndex`, `answers` by stop
id as `{isRight, points, choiceId?}`, `revealed` run stop ids, `helpUsed`
by stop id), `bestScore` (int?), `finished` (bool: finished at least once)
and `budget` (`{uses, since}` with `since` ISO-8601 UTC, or `null` for a
full budget).
```

- [ ] **Step 8: Run everything and analyze**

Run: `dart format test/content/contract_test.dart && flutter test && flutter analyze`
Expected: all pass; `No issues found!`

- [ ] **Step 9: Commit**

```bash
git add lib/domain/project_check.dart test/domain/project_check_test.dart content/projects/.gitkeep pubspec.yaml docs/contract.md test/content/contract_test.dart
git commit -m "feat: project contract rules, checked offline by the contract test"
```

---

### Task 3: Scores, the help budget and the tour record

**Files:**
- Create: `lib/domain/models/tour_score.dart`, `lib/domain/models/help_budget.dart`, `lib/domain/models/tour_record.dart`
- Test: `test/domain/models/tour_score_test.dart`, `test/domain/models/help_budget_test.dart`, `test/domain/models/tour_record_test.dart`

**Interfaces:**
- Consumes: `Project`, `TourStop.isScored` (Task 1); `JsonFields`.
- Produces:
  - `const int maxStopPoints = 3; int pointsFor({required bool isRight, required int helpUsed}); int maxScoreFor(Project project);`
  - `class StopAnswer { const StopAnswer({required bool isRight, required int points, String? choiceId}); factory StopAnswer.scored({required bool isRight, required int helpUsed, String? choiceId}); factory StopAnswer.fromJson(Map<String, Object?>); Map<String, Object?> toJson(); }`
  - `class HelpBudget { const HelpBudget({required int uses, required DateTime since}); factory HelpBudget.full(DateTime now); factory HelpBudget.fromJson(Map<String, Object?>); static const int maxUses = 3; static const Duration refillEvery = Duration(minutes: 10); HelpBudget at(DateTime now); int usesAt(DateTime now); Duration? refillIn(DateTime now); HelpBudget? spend(DateTime now); Map<String, Object?> toJson(); }`
  - `class TourAttempt { const TourAttempt({int stopIndex = 0, Map<String, StopAnswer> answers = const {}, Set<String> revealed = const {}, Map<String, int> helpUsed = const {}}); int get score; bool isOpen(String stopId); int helpUsedOn(String stopId); TourAttempt atStop(int); TourAttempt withAnswer(String, StopAnswer); TourAttempt withRevealed(String); TourAttempt withHelpUsed(String); factory TourAttempt.fromJson(...); toJson(); }`
  - `class TourRecord { const TourRecord({required String projectId, TourAttempt? attempt, int? bestScore, bool isFinished = false, HelpBudget? budget}); factory TourRecord.empty(String projectId); factory TourRecord.fromJson(...); TourRecord started(DateTime now); TourRecord withAttempt(TourAttempt); TourRecord withBudget(HelpBudget?); TourRecord finished(int score); toJson(); }` (`budget == null` means full.)

- [ ] **Step 1: Write the failing tests**

`test/domain/models/tour_score_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/tour_score.dart';

import '../../testing/project_fixture.dart';

void main() {
  test('a right answer earns 3 minus 1 per help use, never below 1', () {
    expect(pointsFor(isRight: true, helpUsed: 0), 3);
    expect(pointsFor(isRight: true, helpUsed: 1), 2);
    expect(pointsFor(isRight: true, helpUsed: 2), 1);
    expect(pointsFor(isRight: true, helpUsed: 3), 1);
  });

  test('a wrong answer earns 0 however little help was used', () {
    expect(pointsFor(isRight: false, helpUsed: 0), 0);
  });

  test('the most a tour scores is 3 per predict and run stop', () {
    expect(maxScoreFor(sampleProject), 9);
  });

  test('StopAnswer.scored applies the points rule and round-trips', () {
    final answer =
        StopAnswer.scored(isRight: true, helpUsed: 1, choiceId: 'b');
    expect(answer.points, 2);
    final back = StopAnswer.fromJson(answer.toJson());
    expect((back.isRight, back.points, back.choiceId), (true, 2, 'b'));
  });
}
```

`test/domain/models/help_budget_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/help_budget.dart';

final _t0 = DateTime.utc(2026, 9, 29, 12);

DateTime _after(int minutes, [int seconds = 0]) =>
    _t0.add(Duration(minutes: minutes, seconds: seconds));

HelpBudget _spent(int times) {
  var budget = HelpBudget.full(_t0);
  for (var i = 0; i < times; i++) {
    budget = budget.spend(_t0)!;
  }
  return budget;
}

void main() {
  test('a full budget has 3 uses and nothing to wait for', () {
    final budget = HelpBudget.full(_t0);
    expect(budget.usesAt(_after(60)), 3);
    expect(budget.refillIn(_t0), isNull);
  });

  test('the first use starts the 10-minute refill clock', () {
    final budget = HelpBudget.full(_t0).spend(_t0)!;
    expect(budget.usesAt(_t0), 2);
    expect(budget.refillIn(_after(2, 18)), const Duration(minutes: 7, seconds: 42));
  });

  test('refills one use per 10 minutes, up to 3', () {
    final empty = _spent(3);
    expect(empty.usesAt(_t0), 0);
    expect(empty.usesAt(_after(9, 59)), 0);
    expect(empty.usesAt(_after(10)), 1);
    expect(empty.usesAt(_after(25)), 2);
    expect(empty.refillIn(_after(25)), const Duration(minutes: 5));
    expect(empty.usesAt(_after(30)), 3);
    expect(empty.usesAt(_after(120)), 3);
    expect(empty.refillIn(_after(120)), isNull);
  });

  test('spending keeps the time already waited for the next refill', () {
    final later = _spent(3).at(_after(15)).spend(_after(15))!;
    expect(later.uses, 0);
    expect(later.refillIn(_after(15)), const Duration(minutes: 5));
  });

  test('nothing to spend when the budget is empty', () {
    expect(_spent(3).spend(_t0), isNull);
  });

  test('a clock set back never makes the wait longer than one refill', () {
    final budget = HelpBudget(uses: 0, since: _after(600));
    expect(budget.refillIn(_t0), HelpBudget.refillEvery);
  });

  test('round-trips through JSON and rejects bad values', () {
    final budget = _spent(2);
    final back = HelpBudget.fromJson(budget.toJson());
    expect((back.uses, back.since), (1, _t0));
    expect(() => HelpBudget.fromJson({'uses': 4, 'since': '$_t0'}),
        throwsFormatException);
    expect(() => HelpBudget.fromJson({'uses': 1, 'since': 'soon'}),
        throwsFormatException);
  });
}
```

`test/domain/models/tour_record_test.dart`:

```dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/help_budget.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/domain/models/tour_score.dart';

final _t0 = DateTime.utc(2026, 9, 29, 12);

const _right = StopAnswer(isRight: true, points: 3, choiceId: 'b');

void main() {
  group('TourAttempt', () {
    test('adds up points and knows which stops are open', () {
      final attempt = const TourAttempt()
          .withAnswer('p.a', _right)
          .withAnswer('p.b', const StopAnswer(isRight: false, points: 0))
          .withRevealed('p.run')
          .withHelpUsed('p.c')
          .withHelpUsed('p.c')
          .atStop(4);
      expect(attempt.score, 3);
      expect(attempt.isOpen('p.a'), isTrue);
      expect(attempt.isOpen('p.run'), isTrue);
      expect(attempt.isOpen('p.c'), isFalse);
      expect(attempt.helpUsedOn('p.c'), 2);
      expect(attempt.helpUsedOn('p.a'), 0);
      expect(attempt.stopIndex, 4);
    });
  });

  group('TourRecord', () {
    test('starting gives a fresh attempt and a full budget, keeping the best',
        () {
      final record =
          const TourRecord(projectId: 'p', bestScore: 6, isFinished: true)
              .started(_t0);
      expect(record.attempt!.score, 0);
      expect(record.budget!.usesAt(_t0), HelpBudget.maxUses);
      expect(record.bestScore, 6);
    });

    test('finishing marks the project done and keeps only a higher best', () {
      const base = TourRecord(projectId: 'p', attempt: TourAttempt());
      expect(base.finished(5).bestScore, 5);
      expect(base.finished(5).isFinished, isTrue);
      expect(base.finished(5).attempt, isNull);
      const withBest = TourRecord(projectId: 'p', bestScore: 8);
      expect(withBest.finished(3).bestScore, 8);
      expect(withBest.finished(9).bestScore, 9);
    });

    test('round-trips through JSON', () {
      final record = TourRecord(
        projectId: 'p',
        bestScore: 4,
        isFinished: true,
        attempt: const TourAttempt()
            .withAnswer('p.a', _right)
            .withRevealed('p.run')
            .withHelpUsed('p.b')
            .atStop(2),
        budget: HelpBudget(uses: 1, since: _t0),
      );
      final json = jsonDecode(jsonEncode(record.toJson()))
          as Map<String, Object?>;
      expect(TourRecord.fromJson(json).toJson(), record.toJson());
    });

    test('rejects an unknown key and a negative help count', () {
      expect(
        () => TourRecord.fromJson({
          'projectId': 'p',
          'finished': false,
          'score': 3,
        }),
        throwsFormatException,
      );
      expect(
        () => TourAttempt.fromJson({
          'stopIndex': 0,
          'answers': <String, Object?>{},
          'revealed': <Object?>[],
          'helpUsed': {'p.a': -1},
        }),
        throwsFormatException,
      );
    });
  });
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/domain/models/tour_score_test.dart test/domain/models/help_budget_test.dart test/domain/models/tour_record_test.dart`
Expected: FAIL, the three files don't exist.

- [ ] **Step 3: Write the score rules**

`lib/domain/models/tour_score.dart`:

```dart
import 'dart:math' as math;

import 'json_fields.dart';
import 'project.dart';

/// Points for a predict stop answered right first time, or a run stop
/// marked "I got it", with no help used on it.
const int maxStopPoints = 3;
const int _minRightPoints = 1;
const Set<String> _answerKeys = {'isRight', 'points', 'choiceId'};

/// Right: 3, minus 1 per help use on that stop, minimum 1. Wrong: 0.
int pointsFor({required bool isRight, required int helpUsed}) =>
    isRight ? math.max(_minRightPoints, maxStopPoints - helpUsed) : 0;

/// The most [project]'s tour can score. Read stops don't score.
int maxScoreFor(Project project) =>
    project.tour.where((stop) => stop.isScored).length * maxStopPoints;

/// How the learner answered one scored stop.
class StopAnswer {
  const StopAnswer({
    required this.isRight,
    required this.points,
    this.choiceId,
  });

  factory StopAnswer.scored({
    required bool isRight,
    required int helpUsed,
    String? choiceId,
  }) =>
      StopAnswer(
        isRight: isRight,
        points: pointsFor(isRight: isRight, helpUsed: helpUsed),
        choiceId: choiceId,
      );

  factory StopAnswer.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json)..onlyKeys(_answerKeys);
    return StopAnswer(
      isRight: fields.boolean('isRight'),
      points: fields.integer('points'),
      choiceId: fields.optionalString('choiceId'),
    );
  }

  final bool isRight;
  final int points;

  /// The choice picked, for a predict stop.
  final String? choiceId;

  Map<String, Object?> toJson() => {
        'isRight': isRight,
        'points': points,
        if (choiceId != null) 'choiceId': choiceId,
      };
}
```

- [ ] **Step 4: Write the help budget**

`lib/domain/models/help_budget.dart`:

```dart
import 'json_fields.dart';

const Set<String> _budgetKeys = {'uses', 'since'};

/// A tour's shared help budget: [maxUses] uses, with one coming back every
/// [refillEvery] up to [maxUses]. It is counted from a saved time, so it
/// refills in real time, even while the app is closed.
class HelpBudget {
  const HelpBudget({required this.uses, required this.since});

  factory HelpBudget.full(DateTime now) =>
      HelpBudget(uses: maxUses, since: now);

  factory HelpBudget.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json)..onlyKeys(_budgetKeys);
    final uses = fields.integer('uses');
    if (uses > maxUses) {
      throw FormatException('"uses" must be at most $maxUses', uses);
    }
    final since = DateTime.tryParse(fields.string('since'));
    if (since == null) {
      throw const FormatException('"since" must be an ISO-8601 time');
    }
    return HelpBudget(uses: uses, since: since);
  }

  static const int maxUses = 3;
  static const Duration refillEvery = Duration(minutes: 10);

  /// Uses left at [since].
  final int uses;

  /// When [uses] was counted; the next use comes back [refillEvery] later.
  final DateTime since;

  /// This budget at [now], with every refill that has come due.
  HelpBudget at(DateTime now) {
    if (uses >= maxUses) return this;
    // A clock set back never makes the learner wait more than one refill.
    if (now.isBefore(since)) return HelpBudget(uses: uses, since: now);
    final refills =
        now.difference(since).inMicroseconds ~/ refillEvery.inMicroseconds;
    if (refills == 0) return this;
    if (uses + refills >= maxUses) return HelpBudget(uses: maxUses, since: now);
    return HelpBudget(
      uses: uses + refills,
      since: since.add(refillEvery * refills),
    );
  }

  int usesAt(DateTime now) => at(now).uses;

  /// Until the next use comes back; null when the budget is full.
  Duration? refillIn(DateTime now) {
    final current = at(now);
    if (current.uses >= maxUses) return null;
    return refillEvery - now.difference(current.since);
  }

  /// The budget after one use at [now]; null when none are left. Spending
  /// from full starts the refill clock; otherwise the time already waited
  /// still counts.
  HelpBudget? spend(DateTime now) {
    final current = at(now);
    if (current.uses == 0) return null;
    return HelpBudget(
      uses: current.uses - 1,
      since: current.uses >= maxUses ? now : current.since,
    );
  }

  Map<String, Object?> toJson() =>
      {'uses': uses, 'since': since.toUtc().toIso8601String()};
}
```

- [ ] **Step 5: Write the tour record**

`lib/domain/models/tour_record.dart`:

```dart
import 'dart:math' as math;

import 'help_budget.dart';
import 'json_fields.dart';
import 'tour_score.dart';

const Set<String> _attemptKeys = {
  'stopIndex',
  'answers',
  'revealed',
  'helpUsed',
};
const Set<String> _recordKeys = {
  'projectId',
  'attempt',
  'bestScore',
  'finished',
  'budget',
};

/// One run through a tour, saved as it goes so "Continue tour" resumes it.
class TourAttempt {
  const TourAttempt({
    this.stopIndex = 0,
    this.answers = const {},
    this.revealed = const {},
    this.helpUsed = const {},
  });

  factory TourAttempt.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json)..onlyKeys(_attemptKeys);
    return TourAttempt(
      stopIndex: fields.integer('stopIndex'),
      answers: Map.unmodifiable({
        for (final entry in _map(json, 'answers').entries)
          entry.key:
              StopAnswer.fromJson(_asMap(entry.value, 'answers.${entry.key}')),
      }),
      revealed: Set.unmodifiable(fields.strings('revealed', minLength: 0)),
      helpUsed: Map.unmodifiable({
        for (final entry in _map(json, 'helpUsed').entries)
          entry.key: _count(entry.value, 'helpUsed.${entry.key}'),
      }),
    );
  }

  final int stopIndex;

  /// Scored stops answered, by stop id.
  final Map<String, StopAnswer> answers;

  /// Run stops whose recorded output has been revealed.
  final Set<String> revealed;

  /// Help uses spent on each stop before it was answered.
  final Map<String, int> helpUsed;

  int get score => answers.values.fold(0, (sum, answer) => sum + answer.points);

  /// Answered or revealed: help on it is free and may show the answer.
  bool isOpen(String stopId) =>
      answers.containsKey(stopId) || revealed.contains(stopId);

  int helpUsedOn(String stopId) => helpUsed[stopId] ?? 0;

  TourAttempt atStop(int index) => _copy(stopIndex: index);

  TourAttempt withAnswer(String stopId, StopAnswer answer) =>
      _copy(answers: Map.unmodifiable({...answers, stopId: answer}));

  TourAttempt withRevealed(String stopId) =>
      _copy(revealed: Set.unmodifiable({...revealed, stopId}));

  TourAttempt withHelpUsed(String stopId) => _copy(
        helpUsed:
            Map.unmodifiable({...helpUsed, stopId: helpUsedOn(stopId) + 1}),
      );

  TourAttempt _copy({
    int? stopIndex,
    Map<String, StopAnswer>? answers,
    Set<String>? revealed,
    Map<String, int>? helpUsed,
  }) =>
      TourAttempt(
        stopIndex: stopIndex ?? this.stopIndex,
        answers: answers ?? this.answers,
        revealed: revealed ?? this.revealed,
        helpUsed: helpUsed ?? this.helpUsed,
      );

  Map<String, Object?> toJson() => {
        'stopIndex': stopIndex,
        'answers': {
          for (final entry in answers.entries) entry.key: entry.value.toJson(),
        },
        'revealed': [...revealed],
        'helpUsed': {...helpUsed},
      };
}

/// Everything saved on the device about one project's tour.
class TourRecord {
  const TourRecord({
    required this.projectId,
    this.attempt,
    this.bestScore,
    this.isFinished = false,
    this.budget,
  });

  factory TourRecord.empty(String projectId) =>
      TourRecord(projectId: projectId);

  factory TourRecord.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json)..onlyKeys(_recordKeys);
    final attempt = _optionalMap(json, 'attempt');
    final budget = _optionalMap(json, 'budget');
    return TourRecord(
      projectId: fields.string('projectId'),
      attempt: attempt == null ? null : TourAttempt.fromJson(attempt),
      bestScore: fields.optionalInteger('bestScore'),
      isFinished: fields.boolean('finished'),
      budget: budget == null ? null : HelpBudget.fromJson(budget),
    );
  }

  final String projectId;

  /// The tour in progress; null before the first start and after a finish.
  final TourAttempt? attempt;
  final int? bestScore;

  /// The tour has been finished at least once.
  final bool isFinished;

  /// Null means full.
  final HelpBudget? budget;

  /// A fresh attempt with a full budget: a first start or a retake.
  TourRecord started(DateTime now) => TourRecord(
        projectId: projectId,
        attempt: const TourAttempt(),
        bestScore: bestScore,
        isFinished: isFinished,
        budget: HelpBudget.full(now),
      );

  TourRecord withAttempt(TourAttempt attempt) => TourRecord(
        projectId: projectId,
        attempt: attempt,
        bestScore: bestScore,
        isFinished: isFinished,
        budget: budget,
      );

  TourRecord withBudget(HelpBudget? budget) => TourRecord(
        projectId: projectId,
        attempt: attempt,
        bestScore: bestScore,
        isFinished: isFinished,
        budget: budget,
      );

  /// Ends the attempt with [score]: the project is done, and [score]
  /// replaces the best only when it is higher.
  TourRecord finished(int score) => TourRecord(
        projectId: projectId,
        bestScore: math.max(bestScore ?? score, score),
        isFinished: true,
        budget: budget,
      );

  Map<String, Object?> toJson() => {
        'projectId': projectId,
        'attempt': attempt?.toJson(),
        'bestScore': bestScore,
        'finished': isFinished,
        'budget': budget?.toJson(),
      };
}

Map<String, Object?>? _optionalMap(Map<String, Object?> json, String key) =>
    json[key] == null ? null : _map(json, key);

Map<String, Object?> _map(Map<String, Object?> json, String key) =>
    _asMap(json[key], key);

Map<String, Object?> _asMap(Object? value, String key) {
  if (value is! Map<String, Object?>) {
    throw FormatException('"$key" must be an object', value);
  }
  return value;
}

int _count(Object? value, String key) {
  if (value is! int || value < 0) {
    throw FormatException('"$key" must be an integer >= 0', value);
  }
  return value;
}
```

- [ ] **Step 6: Run the tests and analyze**

Run: `dart format lib/domain/models/tour_score.dart lib/domain/models/help_budget.dart lib/domain/models/tour_record.dart test/domain/models/tour_score_test.dart test/domain/models/help_budget_test.dart test/domain/models/tour_record_test.dart && flutter test test/domain && flutter analyze`
Expected: all pass; `No issues found!`

- [ ] **Step 7: Commit**

```bash
git add lib/domain/models/tour_score.dart lib/domain/models/help_budget.dart lib/domain/models/tour_record.dart test/domain/models/tour_score_test.dart test/domain/models/help_budget_test.dart test/domain/models/tour_record_test.dart
git commit -m "feat: tour scores, the help budget and the saved tour record"
```

---

### Task 4: Project repository and the jsDelivr fetch

**Files:**
- Modify: `lib/data/services/content_service.dart`, `lib/config/dependencies.dart`
- Create: `lib/data/services/project_file_service.dart`, `lib/data/repositories/project/project_repository.dart`, `lib/data/repositories/project/project_repository_local.dart`, `test/testing/tour_fakes.dart`
- Test: `test/data/repositories/project_repository_test.dart`

**Interfaces:**
- Consumes: `Project.fromJson`, `Project.fileUrl`, `Project.files`, `Project.driver` (Task 1); `createHttpClient()` (`lib/data/services/ai/http_client.dart`); `MapBundle` (`test/testing/map_bundle.dart`).
- Produces:
  - `const String projectsDirectory = 'content/projects/';` and `Future<Result<List<Project>>> ContentService.loadProjects()` (sorted by title)
  - `class ProjectFileUnavailable implements Exception { final Uri url; final String reason; }`; `class ProjectFileService { ProjectFileService(http.Client client); Future<Result<String>> fetch(Uri url); }`
  - `abstract class ProjectRepository { Future<Result<List<Project>>> getProjects(); Future<Result<Project>> getProject(String projectId); Future<Result<Map<String, String>>> getFiles(Project project); }`; `class ProjectNotFound implements Exception { final String projectId; }`
  - `class ProjectRepositoryLocal implements ProjectRepository { ProjectRepositoryLocal({required ContentService contentService, required ProjectFileService fileService}); }`
  - `test/testing/tour_fakes.dart`: `class FakeProjectRepository implements ProjectRepository { FakeProjectRepository({List<Project>? projects, Map<String, String> files = sampleProjectTexts}); bool failProjects; bool failFiles; int fileLoads; }`

- [ ] **Step 1: Write the failing test**

`test/data/repositories/project_repository_test.dart`:

```dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reading_good_code/data/repositories/project/project_repository.dart';
import 'package:reading_good_code/data/repositories/project/project_repository_local.dart';
import 'package:reading_good_code/data/services/content_service.dart';
import 'package:reading_good_code/data/services/project_file_service.dart';
import 'package:reading_good_code/domain/models/project.dart';
import 'package:reading_good_code/utils/result.dart';

import '../../testing/map_bundle.dart';
import '../../testing/project_fixture.dart';

/// A repository over the fixture project, with jsDelivr played by
/// [respond]; every URL asked for lands in the returned list.
(ProjectRepositoryLocal, List<Uri>) _repository(
  Future<http.Response> Function(String path) respond,
) {
  final requested = <Uri>[];
  final client = MockClient((request) {
    requested.add(request.url);
    return respond(request.url.path.split('@$sampleCommit/').last);
  });
  final repository = ProjectRepositoryLocal(
    contentService: ContentService(MapBundle({
      'content/projects/sample-project.json': jsonEncode(sampleProjectJson()),
    })),
    fileService: ProjectFileService(client),
  );
  return (repository, requested);
}

Future<http.Response> _serveFixture(String path) async {
  final text = sampleProjectFiles[path];
  return text == null
      ? http.Response('not found', 404)
      : http.Response.bytes(utf8.encode(text), 200);
}

void main() {
  test('lists the bundled projects and finds one by id', () async {
    final (repository, requested) = _repository(_serveFixture);

    final all = await repository.getProjects();
    final one = await repository.getProject('sample-project');
    final missing = await repository.getProject('nope');

    expect((all as Ok<List<Project>>).value.single.id, 'sample-project');
    expect((one as Ok<Project>).value.title, 'Sample greeter');
    expect((missing as Error<Project>).error, isA<ProjectNotFound>());
    expect(requested, isEmpty, reason: 'nothing downloads until opened');
  });

  test('fetches each file at the pinned commit and adds the driver', () async {
    final (repository, requested) = _repository(_serveFixture);

    final result = await repository.getFiles(sampleProject);

    expect((result as Ok<Map<String, String>>).value, sampleProjectTexts);
    expect(requested, [
      sampleProject.fileUrl('src/greet.py'),
      sampleProject.fileUrl('src/main.py'),
    ]);
  });

  test('keeps the files for the session', () async {
    final (repository, requested) = _repository(_serveFixture);

    await repository.getFiles(sampleProject);
    await repository.getFiles(sampleProject);

    expect(requested, hasLength(2));
  });

  test('a failed fetch is an error and is tried again next time', () async {
    final (repository, requested) =
        _repository((_) async => http.Response('down', 503));

    final first = await repository.getFiles(sampleProject);
    await repository.getFiles(sampleProject);

    final error = (first as Error<Map<String, String>>).error;
    expect(error, isA<ProjectFileUnavailable>());
    expect('$error', contains('HTTP 503'));
    expect(requested, hasLength(4));
  });

  test('a network exception is an error, not a throw', () async {
    final (repository, _) =
        _repository((_) async => throw http.ClientException('offline'));

    final result = await repository.getFiles(sampleProject);

    expect((result as Error<Map<String, String>>).error,
        isA<ProjectFileUnavailable>());
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/data/repositories/project_repository_test.dart`
Expected: FAIL, the repository and service don't exist.

- [ ] **Step 3: Load bundled projects**

`lib/data/services/content_service.dart`: add `import '../../domain/models/project.dart';`, the constant `const String projectsDirectory = 'content/projects/';` after `teacherDirectory`, and this method after `loadGuides()`:

```dart
  /// Every bundled project, sorted by title.
  Future<Result<List<Project>>> loadProjects() => _loadAll(
        projectsDirectory,
        Project.fromJson,
        (a, b) => a.title.compareTo(b.title),
      );
```

- [ ] **Step 4: Write the file service**

`lib/data/services/project_file_service.dart`:

```dart
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../utils/result.dart';

/// Long enough for a slow connection, short enough for Retry to be useful.
const Duration projectFetchTimeout = Duration(seconds: 20);

/// A project file could not be fetched.
class ProjectFileUnavailable implements Exception {
  const ProjectFileUnavailable(this.url, this.reason);

  final Uri url;
  final String reason;

  @override
  String toString() => 'Could not fetch $url: $reason';
}

/// Fetches project source files from jsDelivr's GitHub mirror, pinned to a
/// commit by the URL. Never throws: every failure is a
/// [ProjectFileUnavailable] error.
class ProjectFileService {
  ProjectFileService(this._client);

  final http.Client _client;

  Future<Result<String>> fetch(Uri url) async {
    try {
      final response = await _client.get(url).timeout(projectFetchTimeout);
      if (response.statusCode != 200) {
        return Result.error(
          ProjectFileUnavailable(url, 'HTTP ${response.statusCode}'),
        );
      }
      return Result.ok(utf8.decode(response.bodyBytes));
    } on TimeoutException {
      return Result.error(ProjectFileUnavailable(url, 'timed out'));
    } on FormatException {
      return Result.error(ProjectFileUnavailable(url, 'not UTF-8 text'));
    } on Exception catch (error) {
      return Result.error(ProjectFileUnavailable(url, '$error'));
    }
  }
}
```

- [ ] **Step 5: Write the repository**

`lib/data/repositories/project/project_repository.dart`:

```dart
import '../../../domain/models/project.dart';
import '../../../utils/result.dart';

/// The single source of truth for Extra credit projects and their files.
abstract class ProjectRepository {
  /// Every bundled project, sorted by title.
  Future<Result<List<Project>>> getProjects();

  Future<Result<Project>> getProject(String projectId);

  /// The text of every file of [project] by path, driver included. Fetched
  /// the first time it is asked for and kept for the session; a failed
  /// fetch is an error and is tried again on the next call.
  Future<Result<Map<String, String>>> getFiles(Project project);
}

class ProjectNotFound implements Exception {
  const ProjectNotFound(this.projectId);

  final String projectId;

  @override
  String toString() => 'No project with id "$projectId"';
}
```

`lib/data/repositories/project/project_repository_local.dart`:

```dart
import '../../../domain/models/project.dart';
import '../../../utils/result.dart';
import '../../services/content_service.dart';
import '../../services/project_file_service.dart';
import 'project_repository.dart';

/// Serves bundled projects and fetches their files from jsDelivr, caching
/// both for the session.
class ProjectRepositoryLocal implements ProjectRepository {
  ProjectRepositoryLocal({
    required ContentService contentService,
    required ProjectFileService fileService,
  })  : _contentService = contentService,
        _fileService = fileService;

  final ContentService _contentService;
  final ProjectFileService _fileService;
  List<Project>? _projects;
  final Map<String, Map<String, String>> _files = {};

  @override
  Future<Result<List<Project>>> getProjects() async {
    final cached = _projects;
    if (cached != null) return Result.ok(cached);
    final result = await _contentService.loadProjects();
    if (result case Ok(:final value)) _projects = value;
    return result;
  }

  @override
  Future<Result<Project>> getProject(String projectId) async {
    switch (await getProjects()) {
      case Error(:final error):
        return Result.error(error);
      case Ok(:final value):
        for (final project in value) {
          if (project.id == projectId) return Result.ok(project);
        }
        return Result.error(ProjectNotFound(projectId));
    }
  }

  @override
  Future<Result<Map<String, String>>> getFiles(Project project) async {
    final cached = _files[project.id];
    if (cached != null) return Result.ok(cached);
    final results = await Future.wait([
      for (final path in project.files)
        _fileService.fetch(project.fileUrl(path)),
    ]);
    final texts = <String, String>{};
    for (final (index, result) in results.indexed) {
      switch (result) {
        case Error(:final error):
          return Result.error(error);
        case Ok(:final value):
          texts[project.files[index]] = value;
      }
    }
    if (project.driver case final driver?) texts[driver.path] = driver.source;
    final files = Map<String, String>.unmodifiable(texts);
    _files[project.id] = files;
    return Result.ok(files);
  }
}
```

- [ ] **Step 6: Provide it**

`lib/config/dependencies.dart`: add the imports

```dart
import '../data/repositories/project/project_repository.dart';
import '../data/repositories/project/project_repository_local.dart';
import '../data/services/project_file_service.dart';
```

and, in `providersLocal`, after `Provider(create: (_) => HuggingFaceGgufService(createHttpClient())),`:

```dart
      Provider(create: (_) => ProjectFileService(createHttpClient())),
```

and after the `LibraryRepository` provider:

```dart
      Provider<ProjectRepository>(
        create: (context) => ProjectRepositoryLocal(
          contentService: context.read(),
          fileService: context.read(),
        ),
      ),
```

- [ ] **Step 7: Add the fake for later tasks**

`test/testing/tour_fakes.dart`:

```dart
import 'package:reading_good_code/data/repositories/project/project_repository.dart';
import 'package:reading_good_code/domain/models/project.dart';
import 'package:reading_good_code/utils/result.dart';

import 'project_fixture.dart';

/// Serves [projects], and [files] for any of them. Set [failFiles] to act
/// offline, as when jsDelivr can't be reached.
class FakeProjectRepository implements ProjectRepository {
  FakeProjectRepository({
    List<Project>? projects,
    this.files = sampleProjectTexts,
  }) : projects = projects ?? [sampleProject];

  List<Project> projects;
  Map<String, String> files;
  bool failProjects = false;
  bool failFiles = false;

  /// How many times [getFiles] was called.
  int fileLoads = 0;

  @override
  Future<Result<List<Project>>> getProjects() async => failProjects
      ? Result.error(Exception('load failed'))
      : Result.ok(List.unmodifiable(projects));

  @override
  Future<Result<Project>> getProject(String projectId) async {
    if (failProjects) return Result.error(Exception('load failed'));
    for (final project in projects) {
      if (project.id == projectId) return Result.ok(project);
    }
    return Result.error(ProjectNotFound(projectId));
  }

  @override
  Future<Result<Map<String, String>>> getFiles(Project project) async {
    fileLoads++;
    return failFiles
        ? Result.error(Exception('offline'))
        : Result.ok(Map.unmodifiable(files));
  }
}
```

- [ ] **Step 8: Run the tests and analyze**

Run: `dart format lib/data/services/content_service.dart lib/data/services/project_file_service.dart lib/data/repositories/project lib/config/dependencies.dart test/data/repositories/project_repository_test.dart test/testing/tour_fakes.dart && flutter test test/data test/architecture && flutter analyze`
Expected: all pass; `No issues found!`

- [ ] **Step 9: Commit**

```bash
git add lib/data/services/content_service.dart lib/data/services/project_file_service.dart lib/data/repositories/project lib/config/dependencies.dart test/data/repositories/project_repository_test.dart test/testing/tour_fakes.dart
git commit -m "feat: project repository fetching pinned files from jsDelivr"
```

---

### Task 5: Tour progress on the device

**Files:**
- Create: `lib/data/services/tour_progress_service.dart`, `lib/data/repositories/tour_progress/tour_progress_repository.dart`, `lib/data/repositories/tour_progress/tour_progress_repository_local.dart`
- Modify: `lib/config/dependencies.dart`, `test/testing/tour_fakes.dart`
- Test: `test/data/repositories/tour_progress_repository_test.dart`

**Interfaces:**
- Consumes: `TourRecord` (`fromJson`, `toJson`, `empty`, `isFinished`, `projectId`) from Task 3.
- Produces:
  - `class TourProgressService { TourProgressService(SharedPreferences prefs); Result<TourRecord> read(String projectId); Future<Result<void>> write(TourRecord record); List<TourRecord> readAll(); }` (key `tour.<projectId>`)
  - `abstract class TourProgressRepository { Future<Result<TourRecord>> getRecord(String projectId); Future<Result<void>> saveRecord(TourRecord record); Future<Result<Set<String>>> finishedProjectIds(); }`
  - `class TourProgressRepositoryLocal implements TourProgressRepository { TourProgressRepositoryLocal({required TourProgressService service}); }`
  - `test/testing/tour_fakes.dart`: `class FakeTourProgressRepository implements TourProgressRepository { FakeTourProgressRepository({Map<String, TourRecord>? records}); final Map<String, TourRecord> records; bool failSaves; int saves; }`

- [ ] **Step 1: Write the failing test**

`test/data/repositories/tour_progress_repository_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/repositories/tour_progress/tour_progress_repository_local.dart';
import 'package:reading_good_code/data/services/tour_progress_service.dart';
import 'package:reading_good_code/domain/models/help_budget.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/domain/models/tour_score.dart';
import 'package:reading_good_code/utils/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<TourProgressRepositoryLocal> _repositoryWith(
  Map<String, Object> values,
) async {
  SharedPreferences.setMockInitialValues(values);
  return TourProgressRepositoryLocal(
    service: TourProgressService(await SharedPreferences.getInstance()),
  );
}

TourRecord _read(Result<TourRecord> result) => (result as Ok<TourRecord>).value;

void main() {
  test('a tour never started has an empty record', () async {
    final repository = await _repositoryWith({});

    final record = _read(await repository.getRecord('p'));

    expect(record.toJson(), TourRecord.empty('p').toJson());
  });

  test('reads back what it saved', () async {
    final repository = await _repositoryWith({});
    final record = TourRecord(
      projectId: 'p',
      bestScore: 6,
      attempt: const TourAttempt(stopIndex: 2).withAnswer(
        'p.a',
        const StopAnswer(isRight: true, points: 3, choiceId: 'b'),
      ),
      budget: HelpBudget(uses: 1, since: DateTime.utc(2026, 9, 29)),
    );

    await repository.saveRecord(record);

    expect(_read(await repository.getRecord('p')).toJson(), record.toJson());
  });

  test('an unreadable record reads as a fresh one', () async {
    final repository = await _repositoryWith({
      'tour.p': 'not json',
      'tour.q': '{"projectId": "q"}',
    });

    expect(_read(await repository.getRecord('p')).attempt, isNull);
    expect(_read(await repository.getRecord('q')).isFinished, isFalse);
  });

  test('lists the projects whose tour was finished', () async {
    final repository = await _repositoryWith({'tour.broken': '[]'});
    await repository.saveRecord(const TourRecord(projectId: 'a').finished(4));
    await repository.saveRecord(
      const TourRecord(projectId: 'b', attempt: TourAttempt()),
    );

    final ids = await repository.finishedProjectIds();

    expect((ids as Ok<Set<String>>).value, {'a'});
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/data/repositories/tour_progress_repository_test.dart`
Expected: FAIL, the files don't exist.

- [ ] **Step 3: Write the service**

`lib/data/services/tour_progress_service.dart`:

```dart
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/tour_record.dart';
import '../../utils/result.dart';

const String _keyPrefix = 'tour.';

/// Stores each project's [TourRecord] via shared_preferences. Like lesson
/// progress, it holds no personal data, so it is stored unencrypted.
class TourProgressService {
  TourProgressService(this._prefs);

  final SharedPreferences _prefs;

  Result<TourRecord> read(String projectId) {
    final raw = _prefs.getString('$_keyPrefix$projectId');
    if (raw == null) return Result.ok(TourRecord.empty(projectId));
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) {
        throw const FormatException('Stored tour record is not a JSON object');
      }
      return Result.ok(TourRecord.fromJson(decoded));
    } on FormatException catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<void>> write(TourRecord record) async {
    final saved = await _prefs.setString(
      '$_keyPrefix${record.projectId}',
      jsonEncode(record.toJson()),
    );
    return saved
        ? const Result.ok(null)
        : Result.error(Exception('Could not save the tour'));
  }

  /// Every stored record that can be read; unreadable ones are logged and
  /// left out.
  List<TourRecord> readAll() {
    final records = <TourRecord>[];
    for (final key in _prefs.getKeys().where((k) => k.startsWith(_keyPrefix))) {
      switch (read(key.substring(_keyPrefix.length))) {
        case Ok(:final value):
          records.add(value);
        case Error(:final error):
          debugPrint('Unreadable tour record $key: $error');
      }
    }
    return List.unmodifiable(records);
  }
}
```

- [ ] **Step 4: Write the repository**

`lib/data/repositories/tour_progress/tour_progress_repository.dart`:

```dart
import '../../../domain/models/tour_record.dart';
import '../../../utils/result.dart';

/// The single source of truth for tour position, answers, best scores and
/// help budgets.
abstract class TourProgressRepository {
  /// The saved record for [projectId]: an empty one before the first
  /// start, or when the saved one can't be read (the next save replaces it).
  Future<Result<TourRecord>> getRecord(String projectId);

  Future<Result<void>> saveRecord(TourRecord record);

  /// Ids of the projects whose tour has been finished at least once.
  Future<Result<Set<String>>> finishedProjectIds();
}
```

`lib/data/repositories/tour_progress/tour_progress_repository_local.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../../domain/models/tour_record.dart';
import '../../../utils/result.dart';
import '../../services/tour_progress_service.dart';
import 'tour_progress_repository.dart';

class TourProgressRepositoryLocal implements TourProgressRepository {
  TourProgressRepositoryLocal({required TourProgressService service})
      : _service = service;

  final TourProgressService _service;

  @override
  Future<Result<TourRecord>> getRecord(String projectId) async {
    switch (_service.read(projectId)) {
      case Ok(:final value):
        return Result.ok(value);
      case Error(:final error):
        debugPrint('Unreadable tour record for $projectId, starting fresh: '
            '$error');
        return Result.ok(TourRecord.empty(projectId));
    }
  }

  @override
  Future<Result<void>> saveRecord(TourRecord record) => _service.write(record);

  @override
  Future<Result<Set<String>>> finishedProjectIds() async => Result.ok(
        Set.unmodifiable({
          for (final record in _service.readAll())
            if (record.isFinished) record.projectId,
        }),
      );
}
```

- [ ] **Step 5: Provide it**

`lib/config/dependencies.dart`: add the imports

```dart
import '../data/repositories/tour_progress/tour_progress_repository.dart';
import '../data/repositories/tour_progress/tour_progress_repository_local.dart';
import '../data/services/tour_progress_service.dart';
```

and, in `providersLocal`, after `Provider(create: (_) => SessionService(preferences)),`:

```dart
      Provider(create: (_) => TourProgressService(preferences)),
```

and after the `ProjectRepository` provider:

```dart
      Provider<TourProgressRepository>(
        create: (context) =>
            TourProgressRepositoryLocal(service: context.read()),
      ),
```

- [ ] **Step 6: Add the fake**

`test/testing/tour_fakes.dart`: add the imports

```dart
import 'package:reading_good_code/data/repositories/tour_progress/tour_progress_repository.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
```

and at the end:

```dart
/// Records in memory, by project id.
class FakeTourProgressRepository implements TourProgressRepository {
  FakeTourProgressRepository({Map<String, TourRecord>? records})
      : records = records ?? {};

  final Map<String, TourRecord> records;
  bool failSaves = false;
  int saves = 0;

  @override
  Future<Result<TourRecord>> getRecord(String projectId) async =>
      Result.ok(records[projectId] ?? TourRecord.empty(projectId));

  @override
  Future<Result<void>> saveRecord(TourRecord record) async {
    saves++;
    if (failSaves) return Result.error(Exception('save failed'));
    records[record.projectId] = record;
    return const Result.ok(null);
  }

  @override
  Future<Result<Set<String>>> finishedProjectIds() async => Result.ok({
        for (final record in records.values)
          if (record.isFinished) record.projectId,
      });
}
```

- [ ] **Step 7: Run the tests and analyze**

Run: `dart format lib/data/services/tour_progress_service.dart lib/data/repositories/tour_progress lib/config/dependencies.dart test/data/repositories/tour_progress_repository_test.dart test/testing/tour_fakes.dart && flutter test test/data test/architecture && flutter analyze`
Expected: all pass; `No issues found!`

- [ ] **Step 8: Commit**

```bash
git add lib/data/services/tour_progress_service.dart lib/data/repositories/tour_progress lib/config/dependencies.dart test/data/repositories/tour_progress_repository_test.dart test/testing/tour_fakes.dart
git commit -m "feat: save tour position, answers, best score and help budget"
```

---

### Task 6: Tour grounding for the AI teacher

**Files:**
- Modify: `lib/domain/ai_teacher/grounding.dart` (`CitationTarget.projectId`), `lib/data/repositories/ai_teacher/ai_teacher_repository.dart`, `lib/data/repositories/ai_teacher/ai_teacher_repository_local.dart`, `test/testing/fakes.dart` (`FakeAiTeacherRepository`), `test/data/repositories/ai_teacher_repository_test.dart`
- Create: `lib/domain/ai_teacher/tour_grounding.dart`
- Test: `test/domain/ai_teacher/tour_grounding_test.dart`

**Interfaces:**
- Consumes: `Grounding`, `CitationTarget`, `groundingCharBudget` (`grounding.dart`); `Project`, `TourStop`, `TourQuestion`, `RecordedRun` (Task 1); `SectionHelp`, `codeLines` (`teacher_notes.dart`).
- Produces:
  - `CitationTarget({required String id, required String title, String? lessonId, String? guideId, String? projectId})`: `projectId` is set for a tour stop.
  - `class TourAskContext { const TourAskContext({required Project project, required TourStop stop, required String fileText, bool answered = false}); bool get isOpen; }` (`isOpen`: a read stop, or a scored stop answered or revealed)
  - `Grounding buildTourGrounding(TourAskContext context, {int budget = groundingCharBudget})`
  - `Future<Grounding> AiTeacherRepository.groundTour(TourAskContext context)`
  - `FakeAiTeacherRepository.groundedTours` (`List<TourAskContext>`)

- [ ] **Step 1: Write the failing test**

`test/domain/ai_teacher/tour_grounding_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/ai_teacher/grounding.dart';
import 'package:reading_good_code/domain/ai_teacher/tour_grounding.dart';
import 'package:reading_good_code/domain/models/project.dart';

import '../../testing/project_fixture.dart';

final TourStop _predict = sampleProject.tour[1]; // greet.py lines 1-3
final TourStop _loop = sampleProject.tour[2]; // main.py lines 3-4
final TourStop _run = sampleProject.tour[3]; // main.py lines 1-4

TourAskContext _context(TourStop stop, {bool answered = false}) =>
    TourAskContext(
      project: sampleProject,
      stop: stop,
      fileText: sampleProjectTexts[stop.file]!,
      answered: answered,
    );

String _system(
  TourStop stop, {
  bool answered = false,
  int budget = groundingCharBudget,
}) =>
    buildTourGrounding(_context(stop, answered: answered), budget: budget)
        .system;

void main() {
  test('includes the stop, its marked lines, the files and the other stops',
      () {
    final system = _system(_loop);
    expect(system, contains('[[sample-project.loop]] The loop'));
    expect(system, contains('The loop greets each name in turn.'));
    expect(system, contains('> 3 | for name in ["Ada", "Grace"]:'));
    expect(system, contains('  1 | from greet import greet'));
    expect(system,
        contains('Files: src/greet.py, src/main.py, src/tour_run.py'));
    expect(system, contains('src/tour_run.py was written for this tour'));
    expect(system, contains('[[sample-project.intro]] Stop 1: Meet greet'));
    expect(system, contains('Beyond this lesson:'));
    expect(system, isNot(contains('Give hints only')));
  });

  test('an unanswered predict stop: hint-only, no whys, no last hint', () {
    final system = _system(_predict);
    expect(system, contains('Give hints only'));
    expect(system, contains('- "Hello, Ada!"'));
    expect(system, isNot(contains('Right answer')));
    expect(system, isNot(contains('That is only the name.')));
    expect(system, contains('Look at the last line of the function.'));
    expect(system,
        isNot(contains('It returns a string built with an f-string.')));
    expect(system, isNot(contains('Questions learners ask')));
  });

  test('an answered predict stop has the answer, the whys and all notes', () {
    final system = _system(_predict, answered: true);
    expect(system, isNot(contains('Give hints only')));
    expect(system, contains('Right answer: "Hello, Ada!"'));
    expect(system, contains('That is only the name.'));
    expect(system, contains('It returns a string built with an f-string.'));
    expect(system, contains('Questions learners ask'));
  });

  test('a run stop has its recorded output only once revealed', () {
    expect(_system(_run), isNot(contains('Hello, Grace!')));
    expect(
      _system(_run, answered: true),
      contains('Recorded output:\n```\nHello, Ada!\nHello, Grace!\n```'),
    );
  });

  test('every stop is citable and points back to the project', () {
    final citable = buildTourGrounding(_context(_predict)).citable;
    expect(citable.keys, [for (final stop in sampleProject.tour) stop.id]);
    final loop = citable['sample-project.loop']!;
    expect(loop.title, 'Stop 3: The loop');
    expect(loop.projectId, 'sample-project');
    expect(loop.lessonId, isNull);
  });

  test('over budget: drops nearby code and the stop list, never the stop',
      () {
    final system = _system(_loop, budget: 10);
    expect(system, contains('> 3 | for name in ["Ada", "Grace"]:'));
    expect(system, isNot(contains('  1 | from greet import greet')));
    expect(system, isNot(contains("# The tour's stops")));
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/domain/ai_teacher/tour_grounding_test.dart`
Expected: FAIL, `tour_grounding.dart` doesn't exist.

- [ ] **Step 3: Let a citation point at a tour stop**

`lib/domain/ai_teacher/grounding.dart`, in `CitationTarget`: add `this.projectId,` to the constructor after `this.guideId,`, and after the `guideId` field:

```dart

  /// Set for a tour stop.
  final String? projectId;
```

Also change its doc comment to `/// Something an answer may cite: a lesson section, a Library section or a tour stop.`

- [ ] **Step 4: Write the tour grounding**

`lib/domain/ai_teacher/tour_grounding.dart`:

````dart
import 'dart:math' as math;

import '../models/project.dart';
import '../models/teacher_notes.dart';
import 'grounding.dart';

/// Lines shown above and below a stop's own lines.
const int _nearbyLines = 10;

// "Beyond this lesson:" is the marker parseAnswer looks for, so the tour
// prompt uses it too.
const String _rules = '''
You are the teacher in CodeMas, an app that teaches beginners to read code.
The learner is on a guided tour of a real open-source project. Answer their question using the tour material below.
- After each fact you take from the material, cite its stop id in double square brackets, like [[<id>]]. Only cite ids that appear in the material.
- If you need to go beyond the material, put that part in its own paragraph that starts with "Beyond this lesson:".
- If the question is not about code, programming or this project, say in one friendly sentence that you can only help with the tour.
- Never say what the program prints unless you quote its recorded output from the material.
- Keep answers short (under 150 words) and simple. Use plain text; put code in backticks or fenced code blocks.''';

const String _hintOnlyRule = '- The learner has not answered this stop yet. '
    'Give hints only. Never say which choice is right or what the program '
    'prints.';

/// What the learner is asking about on a tour.
class TourAskContext {
  const TourAskContext({
    required this.project,
    required this.stop,
    required this.fileText,
    this.answered = false,
  });

  final Project project;
  final TourStop stop;

  /// The whole text of the stop's file.
  final String fileText;

  /// The predict stop has been answered or the run stop revealed.
  final bool answered;

  /// The answer may be shown: a read stop, or a scored stop [answered].
  bool get isOpen => !stop.isScored || answered;
}

/// What is left out when the prompt is over budget, least useful first.
/// Each level also leaves out everything the earlier ones did.
enum _Trim { none, nearbyCode, notes, stops }

Grounding buildTourGrounding(
  TourAskContext context, {
  int budget = groundingCharBudget,
}) {
  var trim = _Trim.none;
  var system = _prompt(context, trim);
  while (system.length > budget && trim != _Trim.stops) {
    trim = _Trim.values[trim.index + 1];
    system = _prompt(context, trim);
  }
  return Grounding(system: system, citable: _citable(context.project));
}

String _prompt(TourAskContext context, _Trim trim) {
  final TourAskContext(:project, :stop, :isOpen) = context;
  final out = StringBuffer()..writeln(_rules);
  if (!isOpen) out.writeln(_hintOnlyRule);
  out
    ..writeln()
    ..writeln(_projectText(project))
    ..writeln()
    ..writeln('# The stop the learner is on')
    ..writeln(_stopText(context, includeNearby: trim == _Trim.none))
    ..writeln(_notesText(
      stop.help,
      isOpen: isOpen,
      includeExtras: trim.index < _Trim.notes.index,
    ));
  if (trim != _Trim.stops) {
    out
      ..writeln()
      ..writeln("# The tour's stops");
    for (final (index, other) in project.tour.indexed) {
      if (other.id != stop.id) {
        out.writeln('[[${other.id}]] Stop ${index + 1}: ${other.title}');
      }
    }
  }
  return out.toString().trim();
}

String _projectText(Project project) {
  final out = StringBuffer()
    ..writeln('# The project: ${project.title} (${project.language.label})')
    ..writeln(project.summary)
    ..writeln('From ${project.repo} at commit ${project.commit}, under the '
        '${project.licence} licence.')
    ..writeln('Files: ${project.allPaths.join(', ')}');
  if (project.excerpt case final excerpt?) out.writeln(excerpt);
  if (project.driver case final driver?) {
    out.writeln('${driver.path} was written for this tour; it is not part '
        'of the original project.');
  }
  return out.toString().trimRight();
}

String _stopText(TourAskContext context, {required bool includeNearby}) {
  final stop = context.stop;
  final lines = codeLines(context.fileText);
  final margin = includeNearby ? _nearbyLines : 0;
  final first = math.max(1, stop.lines.start - margin);
  final last = math.min(lines.length, stop.lines.end + margin);
  final out = StringBuffer()
    ..writeln('[[${stop.id}]] ${stop.title}')
    ..writeln(stop.explanation)
    ..writeln('Code from ${stop.file}, lines $first to $last. The lines '
        'this stop is about start with >.')
    ..writeln('```${context.project.language.name}');
  for (var number = first; number <= last; number++) {
    final mark = stop.lines.contains(number) ? '>' : ' ';
    out.writeln('$mark $number | ${lines[number - 1]}');
  }
  out.writeln('```');
  if (stop.question case final question?) {
    out.write(_questionText(question, isOpen: context.isOpen));
  }
  if (stop.run case final run?) {
    out.write(_runText(run, isOpen: context.isOpen));
  }
  return out.toString().trimRight();
}

String _questionText(TourQuestion question, {required bool isOpen}) {
  final out = StringBuffer()..writeln('Question: ${question.prompt}');
  for (final choice in question.choices) {
    out.writeln('- ${choice.text}');
  }
  if (isOpen) {
    out.writeln('Right answer: ${question.correctChoice.text}');
    for (final choice in question.choices) {
      out.writeln('Why "${choice.text}": ${choice.why}');
    }
  }
  return out.toString();
}

String _runText(RecordedRun run, {required bool isOpen}) {
  final out = StringBuffer()
    ..writeln('The learner predicts what ${run.entry} prints: ${run.prompt}');
  if (isOpen) {
    final output = run.expectedOutput;
    out
      ..writeln('Recorded output:')
      ..writeln('```')
      ..write(output.endsWith('\n') ? output : '$output\n')
      ..writeln('```');
  }
  return out.toString();
}

String _notesText(
  SectionHelp help, {
  required bool isOpen,
  required bool includeExtras,
}) {
  // Before the answer the last hint is nearly the answer, and the sheet
  // hides mistakes and questions, so the AI doesn't get them either.
  final hints = isOpen || help.hints.isEmpty
      ? help.hints
      : help.hints.sublist(0, help.hints.length - 1);
  final out = StringBuffer()..writeln('## Teacher notes for this stop');
  if (hints.isNotEmpty) {
    out.writeln('Hints:');
    for (final hint in hints) {
      out.writeln('- $hint');
    }
  }
  if (isOpen && includeExtras && help.mistakes.isNotEmpty) {
    out.writeln('Common mistakes:');
    for (final mistake in help.mistakes) {
      out.writeln('- ${mistake.mistake} ${mistake.why}');
    }
  }
  if (isOpen && includeExtras && help.questions.isNotEmpty) {
    out.writeln('Questions learners ask:');
    for (final question in help.questions) {
      out.writeln('- Q: ${question.question} A: ${question.answer}');
    }
  }
  return out.toString().trimRight();
}

Map<String, CitationTarget> _citable(Project project) => Map.unmodifiable({
      for (final (index, stop) in project.tour.indexed)
        stop.id: CitationTarget(
          id: stop.id,
          title: 'Stop ${index + 1}: ${stop.title}',
          projectId: project.id,
        ),
    });
````

- [ ] **Step 5: Run the grounding tests**

Run: `dart format lib/domain/ai_teacher/grounding.dart lib/domain/ai_teacher/tour_grounding.dart test/domain/ai_teacher/tour_grounding_test.dart && flutter test test/domain/ai_teacher`
Expected: all pass, the existing lesson grounding tests included.

- [ ] **Step 6: Write the failing repository test**

`test/data/repositories/ai_teacher_repository_test.dart`: add the imports

```dart
import 'package:reading_good_code/domain/ai_teacher/tour_grounding.dart';

import '../../testing/project_fixture.dart';
```

and this test inside `main()`:

```dart
  test('grounds a tour question in the stop, not in a lesson', () async {
    final (teacher, _, _) = await _repositories();

    final grounding = await teacher.groundTour(TourAskContext(
      project: sampleProject,
      stop: sampleProject.tour[1],
      fileText: sampleGreetPy,
    ));

    expect(grounding.system, contains('[[sample-project.greet]]'));
    expect(grounding.system, contains('Give hints only'));
    expect(grounding.citable['sample-project.intro']!.projectId,
        'sample-project');
  });
```

Run: `flutter test test/data/repositories/ai_teacher_repository_test.dart`
Expected: FAIL, `groundTour` isn't defined.

- [ ] **Step 7: Add `groundTour` to the repository and the fake**

`lib/data/repositories/ai_teacher/ai_teacher_repository.dart`: add `import '../../../domain/ai_teacher/tour_grounding.dart';` and, after `ground`:

```dart
  /// The prompt and citable stop ids for questions about a tour stop.
  Future<Grounding> groundTour(TourAskContext context);
```

`lib/data/repositories/ai_teacher/ai_teacher_repository_local.dart`: add `import '../../../domain/ai_teacher/tour_grounding.dart';` and, after `ground`:

```dart
  @override
  Future<Grounding> groundTour(TourAskContext context) async =>
      buildTourGrounding(context);
```

`test/testing/fakes.dart`: add `import 'package:reading_good_code/domain/ai_teacher/tour_grounding.dart';` and, in `FakeAiTeacherRepository` after its `ground` method:

```dart
  /// The context given to each groundTour() call.
  final List<TourAskContext> groundedTours = [];

  @override
  Future<Grounding> groundTour(TourAskContext context) async {
    groundedTours.add(context);
    if (holdGround case final hold?) await hold.future;
    if (groundError case final error?) throw error;
    return buildTourGrounding(context);
  }
```

- [ ] **Step 8: Run the tests and analyze**

Run: `dart format lib/data/repositories/ai_teacher/ai_teacher_repository.dart lib/data/repositories/ai_teacher/ai_teacher_repository_local.dart test/data/repositories/ai_teacher_repository_test.dart test/testing/fakes.dart && flutter test && flutter analyze`
Expected: all pass; `No issues found!`

- [ ] **Step 9: Commit**

```bash
git add lib/domain/ai_teacher lib/data/repositories/ai_teacher test/domain/ai_teacher/tour_grounding_test.dart test/data/repositories/ai_teacher_repository_test.dart test/testing/fakes.dart
git commit -m "feat: ground AI answers in a tour stop, with the spoiler rule"
```

---

### Task 7: A help gate for the Ask the teacher sheet

**Files:**
- Create: `lib/ui/teacher/view_models/help_gate.dart`
- Modify: `lib/ui/teacher/view_models/help_sheet_viewmodel.dart`, `lib/ui/teacher/view_models/ask_viewmodel.dart`, `lib/ui/teacher/widgets/help_sheet.dart`, `lib/ui/teacher/widgets/ask_panel.dart`, `test/testing/tour_fakes.dart`
- Test: `test/ui/teacher/help_gate_test.dart` (new), `test/ui/teacher/help_sheet_viewmodel_test.dart`, `test/ui/teacher/ask_viewmodel_test.dart`, `test/ui/teacher/help_sheet_test.dart`

**Interfaces:**
- Consumes: `AiTeacherRepository.groundTour`, `TourAskContext` (Task 6).
- Produces:
  - `abstract interface class HelpGate implements Listenable { bool get isLimited; int get usesLeft; int get maxUses; Duration? get refillIn; bool get isLocked; bool trySpend(); void refresh(); }`
  - `String countdownText(Duration left)` ("7:42", seconds rounded up)
  - `HelpSheetViewModel({required Section section, required SectionHelp help, HelpGate? gate})` with `bool get isLimited`, `bool get isLocked`, `bool get canShowHint`
  - `AskViewModel({required AiTeacherRepository repository, required AskContext context, HelpGate? gate})` (unchanged for lessons) and `AskViewModel.forTour({required AiTeacherRepository repository, required TourAskContext context, HelpGate? gate})`, with `bool get isLocked`
  - `showHelpSheet(BuildContext, {required Section section, required SectionHelp help, AskViewModel Function()? createAsk, HelpGate? gate, ValueChanged<CitationTarget>? onCite})` and the same new optional `gate` / `onCite` on `HelpSheet`. With `onCite`, a citation closes the sheet and calls it instead of navigating.
  - `test/testing/tour_fakes.dart`: `class FakeHelpGate extends ChangeNotifier implements HelpGate { FakeHelpGate({bool isLimited = true, int usesLeft = 3, Duration? refillIn}); int spent; int refreshes; }`

- [ ] **Step 1: Add the fake gate**

`test/testing/tour_fakes.dart`: add the imports

```dart
import 'package:flutter/foundation.dart';
import 'package:reading_good_code/ui/teacher/view_models/help_gate.dart';
```

and at the end:

```dart
/// A help gate whose state a test sets directly.
class FakeHelpGate extends ChangeNotifier implements HelpGate {
  FakeHelpGate({this.isLimited = true, this.usesLeft = 3, this.refillIn});

  @override
  bool isLimited;

  @override
  int usesLeft;

  @override
  Duration? refillIn;

  int spent = 0;
  int refreshes = 0;

  @override
  int get maxUses => 3;

  @override
  bool get isLocked => isLimited && usesLeft == 0;

  @override
  bool trySpend() {
    if (!isLimited) return true;
    if (usesLeft == 0) return false;
    usesLeft--;
    spent++;
    notifyListeners();
    return true;
  }

  @override
  void refresh() {
    refreshes++;
    notifyListeners();
  }
}
```

- [ ] **Step 2: Write the failing tests**

`test/ui/teacher/help_gate_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/ui/teacher/view_models/help_gate.dart';

void main() {
  test('countdownText shows minutes and seconds, rounding up', () {
    expect(countdownText(const Duration(minutes: 7, seconds: 41, milliseconds: 500)),
        '7:42');
    expect(countdownText(const Duration(minutes: 10)), '10:00');
    expect(countdownText(const Duration(seconds: 59, milliseconds: 1)), '1:00');
    expect(countdownText(Duration.zero), '0:00');
  });
}
```

`test/ui/teacher/help_sheet_viewmodel_test.dart`: add `import '../../testing/tour_fakes.dart';` and inside `main()`:

```dart
  group('with a help gate', () {
    test('limited: no hint to begin with, and each one uses the budget', () {
      final gate = FakeHelpGate();
      final viewModel =
          HelpSheetViewModel(section: demoSection, help: demoHelp, gate: gate);
      expect(viewModel.isLimited, isTrue);
      expect(viewModel.visibleHints, isEmpty);

      viewModel.showAnotherHint();

      expect(viewModel.visibleHints, ['Nudge.']);
      expect(gate.usesLeft, 2);
    });

    test('locked: no more hints', () {
      final viewModel = HelpSheetViewModel(
        section: demoSection,
        help: demoHelp,
        gate: FakeHelpGate(usesLeft: 0),
      );
      expect(viewModel.canShowHint, isFalse);

      viewModel.showAnotherHint();

      expect(viewModel.visibleHints, isEmpty);
    });

    test('not limited: free help, as in a lesson', () {
      final gate = FakeHelpGate(isLimited: false);
      final viewModel =
          HelpSheetViewModel(section: demoSection, help: demoHelp, gate: gate)
            ..showAnotherHint();
      expect(viewModel.visibleHints, ['Nudge.', 'Closer.']);
      expect(gate.spent, 0);
    });
  });
```

`test/ui/teacher/ask_viewmodel_test.dart`: add the imports

```dart
import 'package:reading_good_code/domain/ai_teacher/tour_grounding.dart';

import '../../testing/project_fixture.dart';
import '../../testing/tour_fakes.dart';
```

and inside `main()`:

```dart
  test('a limited gate spends a use per question and locks at zero',
      () async {
    final gate = FakeHelpGate(usesLeft: 1);
    final viewModel = AskViewModel(
      repository: FakeAiTeacherRepository(),
      context: _context,
      gate: gate,
    );
    addTearDown(viewModel.dispose);

    await viewModel.ask('One');
    await pumpEventQueue();
    await viewModel.ask('Two');
    await pumpEventQueue();

    expect(gate.spent, 1);
    expect(viewModel.isLocked, isTrue);
    expect(viewModel.canAsk, isFalse);
    expect(viewModel.exchanges, hasLength(1));
  });

  test('forTour grounds questions in the tour stop', () async {
    final repository = FakeAiTeacherRepository();
    final viewModel = AskViewModel.forTour(
      repository: repository,
      context: TourAskContext(
        project: sampleProject,
        stop: sampleProject.tour[1],
        fileText: sampleGreetPy,
      ),
    );
    addTearDown(viewModel.dispose);

    await viewModel.ask('Why?');
    await pumpEventQueue();

    expect(repository.groundedTours.single.stop.id, 'sample-project.greet');
    expect(repository.grounded, isEmpty);
  });
```

`test/ui/teacher/help_sheet_test.dart`: add `import '../../testing/tour_fakes.dart';`, this helper after `_openSheet`:

```dart
Future<void> _openGated(WidgetTester tester, FakeHelpGate gate) async {
  setScreenSize(tester, const Size(800, 1600));
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(ThemeChoice.fallback),
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          key: const ValueKey('open'),
          onPressed: () => showHelpSheet(
            context,
            section: demoSection,
            help: demoHelp,
            gate: gate,
          ),
          child: const Text('Open'),
        ),
      ),
    ),
  ));
  await tester.tap(find.byKey(const ValueKey('open')));
  await tester.pumpAndSettle();
}
```

and these tests inside `main()`:

```dart
  testWidgets('a limited gate shows only hints, each for one use',
      (tester) async {
    final gate = FakeHelpGate();
    await _openGated(tester, gate);

    expect(find.textContaining('Help left: 3 of 3'), findsOneWidget);
    expect(find.text('Nudge.'), findsNothing);
    expect(find.text('Walk me through it'), findsNothing);
    expect(find.text('Common mistakes'), findsNothing);
    expect(find.text('Questions learners ask'), findsNothing);
    expect(find.text('Show a hint'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('show-hint')));
    await tester.pumpAndSettle();

    expect(find.text('Nudge.'), findsOneWidget);
    expect(find.textContaining('Help left: 2 of 3'), findsOneWidget);
  });

  testWidgets('a spent budget locks hints and counts down to the refill',
      (tester) async {
    final gate = FakeHelpGate(
      usesLeft: 0,
      refillIn: const Duration(minutes: 7, seconds: 41, milliseconds: 500),
    );
    await _openGated(tester, gate);

    expect(find.text('Help refills in 7:42'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const ValueKey('show-hint')))
          .onPressed,
      isNull,
    );

    gate.refillIn = const Duration(minutes: 7, seconds: 40, milliseconds: 500);
    await tester.pump(const Duration(seconds: 1));

    expect(gate.refreshes, greaterThan(0));
    expect(find.text('Help refills in 7:41'), findsOneWidget);
  });

  testWidgets('a gate that is not limited leaves the sheet as it was',
      (tester) async {
    await _openGated(tester, FakeHelpGate(isLimited: false));

    expect(find.byKey(const ValueKey('help-budget')), findsNothing);
    expect(find.text('Nudge.'), findsOneWidget);
    expect(find.text('Questions learners ask'), findsOneWidget);
  });
```

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/ui/teacher`
Expected: FAIL to compile: `help_gate.dart` doesn't exist and `gate` isn't a parameter yet.

- [ ] **Step 4: Write the gate interface**

`lib/ui/teacher/view_models/help_gate.dart`:

```dart
import 'package:flutter/foundation.dart';

/// Limits help in the Ask the teacher sheet on a tour stop the learner
/// hasn't answered yet: each hint or question uses one of the tour's help
/// uses, and only hints and the AI box show. Lessons pass no gate.
abstract interface class HelpGate implements Listenable {
  /// Help is limited now: a scored stop not yet answered or revealed.
  bool get isLimited;

  int get usesLeft;

  int get maxUses;

  /// Until the next use comes back; null when the budget is full.
  Duration? get refillIn;

  /// Limited, with no uses left.
  bool get isLocked;

  /// Uses one help use. True when help may be given: always when not
  /// limited, and when a use was left to spend.
  bool trySpend();

  /// Re-reads the clock so a refill shows; the sheet calls it every second.
  void refresh();
}

/// "7:42": minutes and seconds left, rounded up to a whole second.
String countdownText(Duration left) {
  final milliseconds = left.inMilliseconds;
  final seconds = milliseconds <= 0 ? 0 : (milliseconds + 999) ~/ 1000;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
```

- [ ] **Step 5: Gate the hints**

`lib/ui/teacher/view_models/help_sheet_viewmodel.dart`: add `import 'help_gate.dart';`, and replace the constructor, the fields before `_walkthroughIndex`, and `showAnotherHint` with:

```dart
  HelpSheetViewModel({required this.section, required this.help, this.gate})
      : _hintsShown =
            help.hints.isEmpty || (gate?.isLimited ?? false) ? 0 : 1;

  final Section section;
  final SectionHelp help;

  /// Set on a tour stop; null in lessons.
  final HelpGate? gate;

  int _hintsShown;
```

```dart
  /// Before the answer on a tour stop: only hints and the AI box show, and
  /// no hint is shown for free.
  bool get isLimited => gate?.isLimited ?? false;

  bool get isLocked => gate?.isLocked ?? false;

  bool get canShowHint => hasMoreHints && !isLocked;

  void showAnotherHint() {
    if (!hasMoreHints) return;
    if (gate case final gate? when !gate.trySpend()) return;
    _hintsShown++;
    notifyListeners();
  }
```

Update the `visibleHints` doc comment to `/// The hints shown so far: the first one to begin with, or none when help is limited.`

- [ ] **Step 6: Gate the questions and add the tour constructor**

`lib/ui/teacher/view_models/ask_viewmodel.dart`: add the imports

```dart
import '../../../domain/ai_teacher/tour_grounding.dart';
import 'help_gate.dart';
```

Replace the constructor and the `_repository` / `_context` fields with:

```dart
  /// Questions about a lesson section.
  AskViewModel({
    required AiTeacherRepository repository,
    required AskContext context,
    HelpGate? gate,
  }) : this._(repository, () => repository.ground(context), gate);

  /// Questions about a tour stop.
  AskViewModel.forTour({
    required AiTeacherRepository repository,
    required TourAskContext context,
    HelpGate? gate,
  }) : this._(repository, () => repository.groundTour(context), gate);

  AskViewModel._(this._repository, this._ground, this._gate);

  static const int maxQuestions = 10;

  final AiTeacherRepository _repository;
  final Future<Grounding> Function() _ground;
  final HelpGate? _gate;
```

Add after `isFull`:

```dart
  /// The tour's help budget is spent for this stop.
  bool get isLocked => _gate?.isLocked ?? false;
```

and change `canAsk` to:

```dart
  bool get canAsk => isSetUp && !isAnswering && !isFull && !isLocked;
```

In `ask`, right after `if (text.isEmpty || !canAsk) return;` add:

```dart
    if (_gate case final gate? when !gate.trySpend()) return;
```

and replace `grounding = _grounding ??= await _repository.ground(_context);` with:

```dart
      grounding = _grounding ??= await _ground();
```

- [ ] **Step 7: Show the gate in the sheet**

`lib/ui/teacher/widgets/ask_panel.dart`: give `_InputRow` a `required this.isLocked` parameter and `final bool isLocked;` field; set the `TextField`'s `enabled: !isAnswering && !isLocked` and the send button's `onPressed: isLocked ? null : onSend`; and pass `isLocked: viewModel.isLocked,` where `AskPanel` builds `_InputRow`.

`lib/ui/teacher/widgets/help_sheet.dart`: add `import 'dart:async';` and `import '../view_models/help_gate.dart';`.

Replace `showHelpSheet` with:

```dart
/// Opens the Ask-the-teacher sheet for [section]. Closing it leaves the
/// screen underneath exactly where it was. A tour stop passes [gate] (the
/// help budget and spoiler rule) and [onCite] (a citation jumps to a stop
/// instead of opening a lesson).
Future<void> showHelpSheet(
  BuildContext context, {
  required Section section,
  required SectionHelp help,
  AskViewModel Function()? createAsk,
  HelpGate? gate,
  ValueChanged<CitationTarget>? onCite,
}) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: _sheetHeightFactor,
        child: HelpSheet(
          section: section,
          help: help,
          createAsk: createAsk,
          gate: gate,
          onCite: onCite,
        ),
      ),
    );
```

In `HelpSheet`, add `this.gate,` and `this.onCite,` to the constructor and the fields:

```dart
  final HelpGate? gate;

  /// Replaces opening a lesson or guide when a citation is tapped.
  final ValueChanged<CitationTarget>? onCite;
```

In `_HelpSheetState`, pass the gate to the view model and listen to both:

```dart
  late final HelpSheetViewModel _viewModel = HelpSheetViewModel(
    section: widget.section,
    help: widget.help,
    gate: widget.gate,
  );
  late final AskViewModel? _ask = widget.createAsk?.call();
  late final Listenable _changes = Listenable.merge([
    _viewModel,
    if (widget.gate case final gate?) gate,
  ]);
```

At the start of `_openCitation`:

```dart
    if (widget.onCite case final onCite?) {
      Navigator.of(context).pop();
      onCite(target);
      return;
    }
```

Replace `build` with:

```dart
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _changes,
        builder: (context, _) {
          final help = _viewModel.help;
          final isLimited = _viewModel.isLimited;
          return ListView(
            key: const ValueKey('help-sheet'),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              _SheetHeader(sectionTitle: _viewModel.section.title),
              if (widget.gate case final gate? when isLimited)
                _BudgetBanner(gate: gate),
              if (help.hints.isNotEmpty) _HintsPart(viewModel: _viewModel),
              if (!isLimited && _viewModel.hasWalkthrough)
                _WalkthroughPart(viewModel: _viewModel),
              if (!isLimited && help.mistakes.isNotEmpty)
                _ExpandableList(
                  title: 'Common mistakes',
                  entries: [
                    for (final mistake in help.mistakes)
                      (mistake.mistake, mistake.why),
                  ],
                ),
              if (!isLimited && help.questions.isNotEmpty)
                _ExpandableList(
                  title: 'Questions learners ask',
                  entries: [
                    for (final question in help.questions)
                      (question.question, question.answer),
                  ],
                ),
              if (_ask case final ask?) ...[
                const Divider(height: 32),
                AskPanel(
                  viewModel: ask,
                  onCite: _openCitation,
                  onOpenSettings: _openSettings,
                ),
              ],
            ],
          );
        },
      );
```

In `_HintsPart`, replace the `OutlinedButton` with:

```dart
            child: OutlinedButton(
              key: const ValueKey('show-hint'),
              onPressed:
                  viewModel.canShowHint ? viewModel.showAnotherHint : null,
              child: Text(viewModel.visibleHints.isEmpty
                  ? 'Show a hint'
                  : 'Show another hint'),
            ),
```

Add at the end of the file:

```dart
/// How much help is left on an unanswered tour stop, or when it comes
/// back. Ticks every second, so a refill and the countdown show untouched.
class _BudgetBanner extends StatefulWidget {
  const _BudgetBanner({required this.gate});

  final HelpGate gate;

  @override
  State<_BudgetBanner> createState() => _BudgetBannerState();
}

class _BudgetBannerState extends State<_BudgetBanner> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => widget.gate.refresh(),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gate = widget.gate;
    final refillIn = gate.refillIn;
    final text = gate.isLocked && refillIn != null
        ? 'Help refills in ${countdownText(refillIn)}'
        : 'Help left: ${gate.usesLeft} of ${gate.maxUses}. Each hint or '
            'question uses one until you answer.';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        key: const ValueKey('help-budget'),
        children: [
          Icon(
            gate.isLocked ? Icons.lock_outline : Icons.timelapse,
            size: 20,
            color: AppPalette.of(context).accent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 8: Run the tests and analyze**

Run: `dart format lib/ui/teacher/view_models/help_gate.dart lib/ui/teacher/view_models/help_sheet_viewmodel.dart lib/ui/teacher/view_models/ask_viewmodel.dart lib/ui/teacher/widgets/help_sheet.dart lib/ui/teacher/widgets/ask_panel.dart test/ui/teacher/help_gate_test.dart test/ui/teacher/help_sheet_viewmodel_test.dart test/ui/teacher/ask_viewmodel_test.dart test/ui/teacher/help_sheet_test.dart test/testing/tour_fakes.dart && flutter test test/ui && flutter analyze`
Expected: all pass, the existing help sheet, ask panel and AI teacher flow tests included; `No issues found!`

- [ ] **Step 9: Commit**

```bash
git add lib/ui/teacher test/ui/teacher test/testing/tour_fakes.dart
git commit -m "feat: optional help budget gate and tour questions in the help sheet"
```

---

### Task 8: The Extra credit tab lists the projects

**Files:**
- Create: `lib/ui/extra_credit/view_models/extra_credit_viewmodel.dart`, `lib/ui/extra_credit/widgets/extra_credit_screen.dart`
- Delete: `lib/ui/coming_next/widgets/coming_next_screen.dart` (and the empty `lib/ui/coming_next/` folder)
- Modify: `lib/routing/routes.dart`, `lib/routing/router.dart`, `test/testing/app.dart`, `test/testing/project_fixture.dart`, `test/ui/shell_test.dart`, `test/routing/routes_test.dart`
- Test: `test/ui/extra_credit/extra_credit_viewmodel_test.dart`

**Interfaces:**
- Consumes: `ProjectRepository` (Task 4), `TourProgressRepository` (Task 5), `TourRecord` (Task 3), `maxScoreFor` (Task 3), `FakeProjectRepository`, `FakeTourProgressRepository`.
- Produces:
  - `Routes.projectSegment = 'project/:projectId'`, `Routes.tourSegment = 'tour'`, `String Routes.project(String projectId)`, `String Routes.tour(String projectId)`
  - `class ProjectCard { const ProjectCard({required Project project, required TourRecord record}); int get maxScore; int get fileCount; }`
  - `class ExtraCreditViewModel extends ChangeNotifier { ExtraCreditViewModel({required ProjectRepository projectRepository, required TourProgressRepository tourProgressRepository, CodeLanguage? focus}); late final Command0<void> load; List<ProjectCard> get cards; }`
  - `ExtraCreditScreen({required ExtraCreditViewModel viewModel})`; each card has key `project-card-<id>`, and `best-<id>` on its score line.
  - `testApp({..., FakeProjectRepository? projects, FakeTourProgressRepository? tours})`
  - Fixture: `Project sampleProjectVariant({required String id, String language = 'python', String? title})`

- [ ] **Step 1: Add the fixture helper**

`test/testing/project_fixture.dart`, at the end:

```dart
/// [sampleProject] under another id, language or title, for lists of
/// several projects. Its stop ids follow the new id.
Project sampleProjectVariant({
  required String id,
  String language = 'python',
  String? title,
}) {
  final json = sampleProjectJson()
    ..['id'] = id
    ..['language'] = language;
  if (title != null) json['title'] = title;
  for (final stop
      in (json['tour']! as List<Object?>).cast<Map<String, Object?>>()) {
    final stopId =
        (stop['id']! as String).replaceFirst('sample-project.', '$id.');
    stop['id'] = stopId;
    (stop['help']! as Map<String, Object?>)['sectionId'] = stopId;
  }
  return Project.fromJson(json);
}
```

- [ ] **Step 2: Write the failing tests**

`test/ui/extra_credit/extra_credit_viewmodel_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/ui/extra_credit/view_models/extra_credit_viewmodel.dart';

import '../../testing/project_fixture.dart';
import '../../testing/tour_fakes.dart';

Future<ExtraCreditViewModel> _loaded({
  FakeProjectRepository? projects,
  FakeTourProgressRepository? tours,
  CodeLanguage? focus,
}) async {
  final viewModel = ExtraCreditViewModel(
    projectRepository: projects ?? FakeProjectRepository(),
    tourProgressRepository: tours ?? FakeTourProgressRepository(),
    focus: focus,
  );
  addTearDown(viewModel.dispose);
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  test('one card per project, with its best score and file count', () async {
    final viewModel = await _loaded(
      tours: FakeTourProgressRepository(records: {
        'sample-project':
            const TourRecord(projectId: 'sample-project').finished(7),
      }),
    );

    final card = viewModel.cards.single;
    expect(card.project.id, 'sample-project');
    expect(card.record.bestScore, 7);
    expect(card.maxScore, 9);
    expect(card.fileCount, 3);
  });

  test("the chosen language's projects come first", () async {
    final viewModel = await _loaded(
      projects: FakeProjectRepository(projects: [
        sampleProjectVariant(id: 'a-python', title: 'A'),
        sampleProjectVariant(id: 'b-sql', language: 'sql', title: 'B'),
      ]),
      focus: CodeLanguage.sql,
    );

    expect(viewModel.cards.map((c) => c.project.id), ['b-sql', 'a-python']);
  });

  test('a failed load is an error the screen can retry', () async {
    final projects = FakeProjectRepository()..failProjects = true;
    final viewModel = await _loaded(projects: projects);

    expect(viewModel.load.error, isTrue);

    projects.failProjects = false;
    await viewModel.load.execute();
    expect(viewModel.cards, hasLength(1));
  });
}
```

`test/routing/routes_test.dart`, inside `main()`:

```dart
  test('Extra credit project and tour paths', () {
    expect(Routes.project('p1'), '/extra-credit/project/p1');
    expect(Routes.tour('p1'), '/extra-credit/project/p1/tour');
  });
```

`test/ui/shell_test.dart`: replace the test `'Extra credit still says what is coming next'` with:

```dart
  testWidgets('Extra credit lists the projects', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    await tester.tap(find.byKey(const ValueKey('tab-extra-credit')));
    await tester.pumpAndSettle();

    expect(find.text('COMING NEXT'), findsNothing);
    expect(find.byKey(const ValueKey('project-card-sample-project')),
        findsOneWidget);
    expect(find.text('Not toured yet'), findsOneWidget);
  });
```

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/ui/extra_credit test/routing test/ui/shell_test.dart`
Expected: FAIL: the view model and routes don't exist; the shell test still finds the coming-next page.

- [ ] **Step 4: Add the routes**

`lib/routing/routes.dart`, after `static const String extraCredit = '/extra-credit';`:

```dart
  static const String projectSegment = 'project/:projectId';
  static const String tourSegment = 'tour';
```

and after `guide(...)`:

```dart
  /// An Extra credit project's page, inside the Extra credit tab.
  static String project(String projectId) => '$extraCredit/project/$projectId';

  /// The guided tour of a project.
  static String tour(String projectId) => '${project(projectId)}/tour';
```

- [ ] **Step 5: Write the view model**

`lib/ui/extra_credit/view_models/extra_credit_viewmodel.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/tour_progress/tour_progress_repository.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/project.dart';
import '../../../domain/models/tour_record.dart';
import '../../../domain/models/tour_score.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// One project on the Extra credit tab and how the learner has done on it.
class ProjectCard {
  const ProjectCard({required this.project, required this.record});

  final Project project;
  final TourRecord record;

  int get maxScore => maxScoreFor(project);

  /// The files a learner can open, the driver included.
  int get fileCount => project.allPaths.length;
}

class ExtraCreditViewModel extends ChangeNotifier {
  ExtraCreditViewModel({
    required ProjectRepository projectRepository,
    required TourProgressRepository tourProgressRepository,
    this.focus,
  })  : _projects = projectRepository,
        _tours = tourProgressRepository {
    load = Command0(_load)..execute();
  }

  final ProjectRepository _projects;
  final TourProgressRepository _tours;

  /// The chosen language; its projects are listed first.
  final CodeLanguage? focus;

  late final Command0<void> load;

  List<ProjectCard> _cards = const [];

  List<ProjectCard> get cards => _cards;

  Future<Result<void>> _load() async {
    switch (await _projects.getProjects()) {
      case Error(:final error):
        return Result.error(error);
      case Ok(:final value):
        final cards = [
          for (final project in value)
            ProjectCard(project: project, record: await _recordFor(project)),
        ];
        _cards = List.unmodifiable([
          ...cards.where((card) => card.project.language == focus),
          ...cards.where((card) => card.project.language != focus),
        ]);
        notifyListeners();
        return const Result.ok(null);
    }
  }

  Future<TourRecord> _recordFor(Project project) async =>
      switch (await _tours.getRecord(project.id)) {
        Ok(:final value) => value,
        Error() => TourRecord.empty(project.id),
      };
}
```

- [ ] **Step 6: Write the screen**

`lib/ui/extra_credit/widgets/extra_credit_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/pill_chip.dart';
import '../../core/ui/reload_when_revisited.dart';
import '../../core/ui/tab_app_bar.dart';
import '../view_models/extra_credit_viewmodel.dart';

const String _intro = 'Guided tours of small, real open-source projects. '
    'Read the code stop by stop, predict what it does, and see what it '
    'prints.';

/// The Extra credit tab: one card per project, the chosen language first.
class ExtraCreditScreen extends StatelessWidget {
  const ExtraCreditScreen({required this.viewModel, super.key});

  final ExtraCreditViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const TabAppBar(title: 'Extra credit'),
        body: ReloadWhenRevisited(
          // A finished tour changes a best score.
          onRevisit: viewModel.load.execute,
          child: LoadStateView(
            command: viewModel.load,
            onRetry: viewModel.load.execute,
            builder: (context) => ListenableBuilder(
              listenable: viewModel,
              builder: (context, _) => _ProjectList(cards: viewModel.cards),
            ),
          ),
        ),
      );
}

class _ProjectList extends StatelessWidget {
  const _ProjectList({required this.cards});

  final List<ProjectCard> cards;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(_intro, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 16),
          if (cards.isEmpty)
            const Text('No projects yet.')
          else
            for (final card in cards) ...[
              _ProjectCardView(card: card),
              const SizedBox(height: 12),
            ],
        ],
      );
}

class _ProjectCardView extends StatelessWidget {
  const _ProjectCardView({required this.card});

  final ProjectCard card;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final project = card.project;
    final best = card.record.bestScore;
    return GlassPanel(
      inkKey: ValueKey('project-card-${project.id}'),
      onTap: () => context.go(Routes.project(project.id)),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  project.title,
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              PillChip(
                label: project.language.label,
                foreground: palette.chipFg,
                background: palette.chipBg,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(project.summary, style: textTheme.bodyMedium),
          const SizedBox(height: 8),
          Text(
            '${card.fileCount} files · ${project.licence}',
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
          Text(
            best == null
                ? 'Not toured yet'
                : 'Best score $best / ${card.maxScore}',
            key: ValueKey('best-${project.id}'),
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 7: Route to it and remove the old page**

`lib/routing/router.dart`: remove `import '../ui/coming_next/widgets/coming_next_screen.dart';`, add

```dart
import '../ui/extra_credit/view_models/extra_credit_viewmodel.dart';
import '../ui/extra_credit/widgets/extra_credit_screen.dart';
```

and replace the Extra credit branch's route with:

```dart
                GoRoute(
                  path: Routes.extraCredit,
                  builder: (context, state) => scopedScreen(
                    state,
                    create: (context) => ExtraCreditViewModel(
                      projectRepository: context.read(),
                      tourProgressRepository: context.read(),
                      focus: session.language,
                    ),
                    builder: (context, viewModel) => ExtraCreditScreen(
                      viewModel: viewModel,
                    ),
                  ),
                ),
```

Delete the old page: `git rm lib/ui/coming_next/widgets/coming_next_screen.dart` (nothing else imports it; `grep -rn coming_next lib test` must print nothing afterwards).

- [ ] **Step 8: Provide the fakes in the test app**

`test/testing/app.dart`: add the imports

```dart
import 'package:reading_good_code/data/repositories/project/project_repository.dart';
import 'package:reading_good_code/data/repositories/tour_progress/tour_progress_repository.dart';

import 'tour_fakes.dart';
```

the parameters `FakeProjectRepository? projects,` and `FakeTourProgressRepository? tours,` after `FakeGgufRepository? gguf,`, and these providers after the `GgufRepository` one:

```dart
        Provider<ProjectRepository>.value(
            value: projects ?? FakeProjectRepository()),
        Provider<TourProgressRepository>.value(
            value: tours ?? FakeTourProgressRepository()),
```

- [ ] **Step 9: Run the tests and analyze**

Run: `dart format lib/routing/routes.dart lib/routing/router.dart lib/ui/extra_credit test/ui/extra_credit test/testing/app.dart test/testing/project_fixture.dart test/ui/shell_test.dart test/routing/routes_test.dart && flutter test && flutter analyze`
Expected: all pass; `No issues found!`

- [ ] **Step 10: Commit**

```bash
git add -A lib/ui/coming_next lib/ui/extra_credit lib/routing test/ui/extra_credit test/testing/app.dart test/testing/project_fixture.dart test/ui/shell_test.dart test/routing/routes_test.dart
git commit -m "feat: Extra credit tab lists the tour projects"
```

---

### Task 9: Project page and the file viewer

**Files:**
- Create: `lib/ui/extra_credit/view_models/project_viewmodel.dart`, `lib/ui/extra_credit/widgets/project_screen.dart`, `lib/ui/extra_credit/widgets/file_viewer.dart`
- Modify: `lib/routing/router.dart`
- Test: `test/ui/extra_credit/project_viewmodel_test.dart`, `test/ui/extra_credit/project_screen_test.dart`

**Interfaces:**
- Consumes: `ProjectRepository.getProject` / `getFiles` (Task 4), `TourProgressRepository.getRecord` (Task 5), `TourRecord`, `maxScoreFor` (Task 3), `Routes.project` / `Routes.tour` (Task 8), `CodeLinesView` (`lib/ui/teacher/widgets/code_lines_view.dart`), `openLink` (`lib/ui/core/links/link_launcher.dart`), `codeLines`.
- Produces:
  - `enum TourAction { start, resume, retake }`
  - `class ProjectViewModel extends ChangeNotifier { ProjectViewModel({required String projectId, required ProjectRepository projectRepository, required TourProgressRepository tourProgressRepository}); late final Command0<void> load; late final Command0<void> loadFiles; Project get project; TourRecord get record; Map<String, String> get files; int get maxScore; TourAction get tourAction; String get tourLabel; int lineCount(String path); Future<void> reloadRecord(); }`
  - `const String projectLoadError = "Couldn't load this project. Check your connection.";`
  - `Future<void> showFileViewer(BuildContext context, {required String path, required String text, bool isDriver = false})`, `class FileViewer`, `class WrittenForTourLabel` (key `written-for-tour`)
  - `ProjectScreen({required ProjectViewModel viewModel})`; keys `view-original`, `start-tour`, `file-<path>`, `file-viewer`

- [ ] **Step 1: Write the failing view model test**

`test/ui/extra_credit/project_viewmodel_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/ui/extra_credit/view_models/project_viewmodel.dart';

import '../../testing/tour_fakes.dart';

Future<ProjectViewModel> _loaded({
  String projectId = 'sample-project',
  FakeProjectRepository? projects,
  FakeTourProgressRepository? tours,
}) async {
  final viewModel = ProjectViewModel(
    projectId: projectId,
    projectRepository: projects ?? FakeProjectRepository(),
    tourProgressRepository: tours ?? FakeTourProgressRepository(),
  );
  addTearDown(viewModel.dispose);
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  test('loads the project, then fetches its files', () async {
    final projects = FakeProjectRepository();
    final viewModel = await _loaded(projects: projects);

    expect(viewModel.project.title, 'Sample greeter');
    expect(viewModel.loadFiles.completed, isTrue);
    expect(projects.fileLoads, 1);
    expect(viewModel.lineCount('src/main.py'), 4);
    expect(viewModel.maxScore, 9);
    expect(viewModel.tourAction, TourAction.start);
    expect(viewModel.tourLabel, 'Start tour');
  });

  test('a tour in progress offers to continue at its stop', () async {
    final viewModel = await _loaded(
      tours: FakeTourProgressRepository(records: {
        'sample-project': const TourRecord(
          projectId: 'sample-project',
          attempt: TourAttempt(stopIndex: 2),
        ),
      }),
    );

    expect(viewModel.tourAction, TourAction.resume);
    expect(viewModel.tourLabel, 'Continue tour (stop 3 of 6)');
  });

  test('a finished tour offers a retake; reloadRecord picks up changes',
      () async {
    final tours = FakeTourProgressRepository();
    final viewModel = await _loaded(tours: tours);
    tours.records['sample-project'] =
        const TourRecord(projectId: 'sample-project').finished(6);

    await viewModel.reloadRecord();

    expect(viewModel.tourAction, TourAction.retake);
    expect(viewModel.tourLabel, 'Take the tour again');
    expect(viewModel.record.bestScore, 6);
  });

  test('files that fail to load are an error of their own, with a retry',
      () async {
    final projects = FakeProjectRepository()..failFiles = true;
    final viewModel = await _loaded(projects: projects);

    expect(viewModel.load.completed, isTrue);
    expect(viewModel.loadFiles.error, isTrue);

    projects.failFiles = false;
    await viewModel.loadFiles.execute();
    expect(viewModel.files.keys, contains('src/tour_run.py'));
  });

  test('an unknown project fails to load', () async {
    final viewModel = await _loaded(projectId: 'nope');
    expect(viewModel.load.error, isTrue);
  });
}
```

- [ ] **Step 2: Write the failing screen test**

`test/ui/extra_credit/project_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

import '../../testing/app.dart';
import '../../testing/fakes.dart';
import '../../testing/project_fixture.dart';
import '../../testing/tour_fakes.dart';

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openProject(
  WidgetTester tester, {
  FakeProjectRepository? projects,
  FakeLinkLauncher? links,
}) async {
  setScreenSize(tester, const Size(800, 1400));
  await tester.pumpWidget(testApp(projects: projects, links: links));
  await tester.pumpAndSettle();
  await startLearning(tester, CodeLanguage.dart);
  await _tap(tester, 'tab-extra-credit');
  await _tap(tester, 'project-card-sample-project');
}

void main() {
  testWidgets('shows the attribution and links to the original',
      (tester) async {
    final links = FakeLinkLauncher();
    await _openProject(tester, links: links);

    expect(find.text('Sample greeter'), findsOneWidget);
    expect(find.textContaining('MIT licence'), findsOneWidget);
    expect(find.textContaining('Copyright (c) 2026 Sample Author'),
        findsOneWidget);

    await _tap(tester, 'view-original');

    expect(links.opened, [sampleProject.originalUrl]);
  });

  testWidgets('lists the files and opens one in the viewer', (tester) async {
    await _openProject(tester);

    expect(find.byKey(const ValueKey('file-src/greet.py')), findsOneWidget);
    expect(find.textContaining('Written for this tour'), findsOneWidget);

    await _tap(tester, 'file-src/main.py');

    expect(find.byKey(const ValueKey('file-viewer')), findsOneWidget);
    expect(find.textContaining('for name in ["Ada", "Grace"]:'),
        findsOneWidget);
    expect(find.byKey(const ValueKey('written-for-tour')), findsNothing);
  });

  testWidgets('the driver opens labelled as written for this tour',
      (tester) async {
    await _openProject(tester);

    await _tap(tester, 'file-src/tour_run.py');

    expect(find.byKey(const ValueKey('written-for-tour')), findsOneWidget);
  });

  testWidgets("says when the files can't load, and Retry fetches them",
      (tester) async {
    final projects = FakeProjectRepository()..failFiles = true;
    await _openProject(tester, projects: projects);

    expect(find.text("Couldn't load this project. Check your connection."),
        findsOneWidget);

    projects.failFiles = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('file-src/greet.py')), findsOneWidget);
  });
}
```

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/ui/extra_credit`
Expected: FAIL: `project_viewmodel.dart` doesn't exist, and there is no project route.

- [ ] **Step 4: Write the view model**

`lib/ui/extra_credit/view_models/project_viewmodel.dart`:

```dart
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/tour_progress/tour_progress_repository.dart';
import '../../../domain/models/code_lines.dart';
import '../../../domain/models/project.dart';
import '../../../domain/models/tour_record.dart';
import '../../../domain/models/tour_score.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// What the tour button does: a first start, continuing, or a retake.
enum TourAction { start, resume, retake }

/// A project's page: its attribution, its files (fetched when the page
/// opens) and the tour button.
class ProjectViewModel extends ChangeNotifier {
  ProjectViewModel({
    required this.projectId,
    required ProjectRepository projectRepository,
    required TourProgressRepository tourProgressRepository,
  })  : _projects = projectRepository,
        _tours = tourProgressRepository {
    loadFiles = Command0(_loadFiles);
    load = Command0(_load)..execute();
  }

  final String projectId;
  final ProjectRepository _projects;
  final TourProgressRepository _tours;

  /// The project and its saved record; then starts [loadFiles].
  late final Command0<void> load;

  /// The files, from jsDelivr. Its own command, so a failed fetch shows
  /// "Couldn't load this project" with Retry under a page that did load.
  late final Command0<void> loadFiles;

  Project? _project;
  TourRecord? _record;
  Map<String, String> _files = const {};

  Project get project => _project!;

  TourRecord get record => _record ?? TourRecord.empty(projectId);

  Map<String, String> get files => _files;

  int get maxScore => maxScoreFor(project);

  TourAction get tourAction {
    if (record.attempt != null) return TourAction.resume;
    return record.isFinished ? TourAction.retake : TourAction.start;
  }

  String get tourLabel => switch (tourAction) {
        TourAction.start => 'Start tour',
        TourAction.resume => 'Continue tour (stop '
            '${record.attempt!.stopIndex + 1} of ${project.tour.length})',
        TourAction.retake => 'Take the tour again',
      };

  int lineCount(String path) => codeLines(_files[path] ?? '').length;

  Future<Result<void>> _load() async {
    switch (await _projects.getProject(projectId)) {
      case Error(:final error):
        return Result.error(error);
      case Ok(:final value):
        _project = value;
    }
    _record = await _readRecord();
    notifyListeners();
    unawaited(loadFiles.execute());
    return const Result.ok(null);
  }

  Future<Result<void>> _loadFiles() async {
    switch (await _projects.getFiles(project)) {
      case Error(:final error):
        return Result.error(error);
      case Ok(:final value):
        _files = value;
        notifyListeners();
        return const Result.ok(null);
    }
  }

  /// Re-reads the saved record, e.g. when the tour page above closes.
  Future<void> reloadRecord() async {
    if (_project == null) return;
    _record = await _readRecord();
    notifyListeners();
  }

  Future<TourRecord> _readRecord() async =>
      switch (await _tours.getRecord(projectId)) {
        Ok(:final value) => value,
        Error() => TourRecord.empty(projectId),
      };
}
```

- [ ] **Step 5: Write the file viewer**

`lib/ui/extra_credit/widgets/file_viewer.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../domain/models/code_lines.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/pill_chip.dart';
import '../../teacher/widgets/code_lines_view.dart';

/// Shown, with Retry, when a project's files can't be fetched.
const String projectLoadError =
    "Couldn't load this project. Check your connection.";

const double _viewerHeightFactor = 0.9;

/// Opens [text] read-only, with line numbers, in a sheet.
Future<void> showFileViewer(
  BuildContext context, {
  required String path,
  required String text,
  bool isDriver = false,
}) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: _viewerHeightFactor,
        child: FileViewer(path: path, text: text, isDriver: isDriver),
      ),
    );

/// One project file in the lesson code font and card style. Like the
/// lesson's code card, it is inert text: nothing runs it.
class FileViewer extends StatelessWidget {
  const FileViewer({
    required this.path,
    required this.text,
    this.isDriver = false,
    super.key,
  });

  final String path;
  final String text;
  final bool isDriver;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(path,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                IconButton(
                  key: const ValueKey('close-file'),
                  tooltip: 'Close',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            if (isDriver) ...[
              const WrittenForTourLabel(),
              const SizedBox(height: 8),
            ],
            Expanded(
              child: SingleChildScrollView(
                key: const ValueKey('file-viewer'),
                child: CodeLinesView(lines: codeLines(text)),
              ),
            ),
          ],
        ),
      );
}

/// On a driver file: CodeMas wrote it, and this app's licence covers it.
class WrittenForTourLabel extends StatelessWidget {
  const WrittenForTourLabel({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PillChip(
          key: const ValueKey('written-for-tour'),
          label: 'Written for this tour',
          icon: Icons.edit_note,
          foreground: palette.chipFg,
          background: palette.chipBg,
        ),
        const SizedBox(height: 4),
        Text(
          "CodeMas wrote this file to run the project for the tour. It is "
          "covered by CodeMas's licence, not the project's.",
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: palette.muted),
        ),
      ],
    );
  }
}
```

- [ ] **Step 6: Write the project page**

`lib/ui/extra_credit/widgets/project_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/project.dart';
import '../../../routing/routes.dart';
import '../../core/links/link_launcher.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/pill_chip.dart';
import '../../core/ui/reload_when_revisited.dart';
import '../view_models/project_viewmodel.dart';
import 'file_viewer.dart';

/// A project's header and attribution, its files and the tour button.
class ProjectScreen extends StatelessWidget {
  const ProjectScreen({required this.viewModel, super.key});

  final ProjectViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Project'),
          leading: BackButton(
            onPressed: () => context.canPop()
                ? context.pop()
                : context.go(Routes.extraCredit),
          ),
        ),
        body: ReloadWhenRevisited(
          // The tour above saves its position and score as it goes.
          onRevisit: viewModel.reloadRecord,
          child: LoadStateView(
            command: viewModel.load,
            onRetry: viewModel.load.execute,
            builder: (context) => ListenableBuilder(
              listenable: viewModel,
              builder: (context, _) => _ProjectBody(viewModel: viewModel),
            ),
          ),
        ),
      );
}

class _ProjectBody extends StatelessWidget {
  const _ProjectBody({required this.viewModel});

  final ProjectViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final project = viewModel.project;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _Header(viewModel: viewModel),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            key: const ValueKey('start-tour'),
            onPressed: () => context.go(Routes.tour(project.id)),
            icon: const Icon(Icons.flag_outlined),
            label: Text(viewModel.tourLabel),
          ),
        ),
        const SizedBox(height: 24),
        Text('Files', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        LoadStateView(
          command: viewModel.loadFiles,
          onRetry: viewModel.loadFiles.execute,
          errorMessage: projectLoadError,
          builder: (context) => _FileList(viewModel: viewModel),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.viewModel});

  final ProjectViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final project = viewModel.project;
    final best = viewModel.record.bestScore;
    final muted = textTheme.bodySmall?.copyWith(color: palette.muted);
    return GlassPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            project.title,
            style:
                textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          PillChip(
            label: project.language.label,
            foreground: palette.chipFg,
            background: palette.chipBg,
          ),
          const SizedBox(height: 8),
          Text(project.summary, style: textTheme.bodyMedium),
          if (project.excerpt case final excerpt?) ...[
            const SizedBox(height: 8),
            Text(excerpt, style: textTheme.bodyMedium),
          ],
          const SizedBox(height: 12),
          Text('${project.licence} licence · ${project.copyright}',
              style: muted),
          Text(
            'From ${project.repo} at commit ${project.commit.substring(0, 7)}',
            style: muted,
          ),
          if (best != null)
            Text('Best score $best / ${viewModel.maxScore}',
                key: const ValueKey('project-best'), style: muted),
          TextButton.icon(
            key: const ValueKey('view-original'),
            onPressed: () => openLink(context, project.originalUrl),
            icon: const Icon(Icons.open_in_new),
            label: const Text('View the original'),
          ),
        ],
      ),
    );
  }
}

class _FileList extends StatelessWidget {
  const _FileList({required this.viewModel});

  final ProjectViewModel viewModel;

  String _subtitle(Project project, String path) {
    final lines = '${viewModel.lineCount(path)} lines';
    return project.isDriver(path) ? 'Written for this tour · $lines' : lines;
  }

  @override
  Widget build(BuildContext context) {
    final project = viewModel.project;
    return Column(
      children: [
        for (final path in project.allPaths)
          ListTile(
            key: ValueKey('file-$path'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.description_outlined),
            title: Text(path),
            subtitle: Text(_subtitle(project, path)),
            onTap: () => showFileViewer(
              context,
              path: path,
              text: viewModel.files[path] ?? '',
              isDriver: project.isDriver(path),
            ),
          ),
      ],
    );
  }
}
```

- [ ] **Step 7: Route to it**

`lib/routing/router.dart`: add

```dart
import '../ui/extra_credit/view_models/project_viewmodel.dart';
import '../ui/extra_credit/widgets/project_screen.dart';
```

and give the `Routes.extraCredit` `GoRoute` (from Task 8) a child route, after its `builder:`:

```dart
                  routes: [
                    GoRoute(
                      path: Routes.projectSegment,
                      builder: (context, state) => scopedScreen(
                        state,
                        create: (context) => ProjectViewModel(
                          projectId: state.pathParameters['projectId']!,
                          projectRepository: context.read(),
                          tourProgressRepository: context.read(),
                        ),
                        builder: (context, viewModel) => ProjectScreen(
                          viewModel: viewModel,
                        ),
                      ),
                    ),
                  ],
```

- [ ] **Step 8: Run the tests and analyze**

Run: `dart format lib/ui/extra_credit/view_models/project_viewmodel.dart lib/ui/extra_credit/widgets/project_screen.dart lib/ui/extra_credit/widgets/file_viewer.dart lib/routing/router.dart test/ui/extra_credit/project_viewmodel_test.dart test/ui/extra_credit/project_screen_test.dart && flutter test test/ui test/architecture && flutter analyze`
Expected: all pass; `No issues found!`

- [ ] **Step 9: Commit**

```bash
git add lib/ui/extra_credit lib/routing/router.dart test/ui/extra_credit
git commit -m "feat: project page with attribution, file viewer and tour button"
```

---

### Task 10: Tour view model

**Files:**
- Create: `lib/ui/extra_credit/view_models/tour_viewmodel.dart`, `lib/ui/extra_credit/view_models/tour_help_gate.dart`
- Test: `test/ui/extra_credit/tour_viewmodel_test.dart`

**Interfaces:**
- Consumes: `ProjectRepository` (Task 4); `TourProgressRepository` (Task 5); `TourRecord`, `TourAttempt`, `StopAnswer`, `HelpBudget`, `maxScoreFor` (Task 3); `TourAskContext` (Task 6); `HelpGate`, `AskViewModel.forTour` (Task 7); `AiTeacherRepository`; `Clock` (`lib/utils/clock.dart`); `Section`, `SectionKind`, `LineRange`, `codeLines`.
- Produces:
  - `const int tourContextLines = 3;` and `class CodeWindow { const CodeWindow({required List<String> lines, required int firstLine, required LineRange highlight}); }`
  - `class TourViewModel extends ChangeNotifier`, constructor `TourViewModel({required String projectId, required ProjectRepository projectRepository, required TourProgressRepository tourProgressRepository, AiTeacherRepository? aiTeacherRepository, Clock clock = DateTime.now})`, members: `load` (`Command0<void>`), `project`, `stops`, `index`, `stop`, `isFirst`, `isLast`, `positionText` ("Stop 3 of 8"), `score`, `maxScore`, `scoreText` ("Score 11 / 18"), `isAtEnd`, `finalScore`, `bestScore`, `isNewBest`, `fileText(path)`, `window`, `isOpen(stop)`, `answerFor(stop)`, `isRevealed(stop)`, `predictionFor(stop)`, `setPrediction(text)`, `usesLeft`, `refillIn`, `choose(choiceId)`, `reveal()`, `markRun({required bool gotIt})`, `next()`, `back()`, `goToStop(stopId)`, `finish()`, `retake()`, `isHelpLimited(stopId)`, `spendHelp(stopId)`, `refreshBudget()`, `gateFor(stop)`, `sectionFor(stop)`, `askFor(stop)`.
  - `class TourHelpGate implements HelpGate { TourHelpGate({required TourViewModel viewModel, required String stopId}); }`

- [ ] **Step 1: Write the failing test**

`test/ui/extra_credit/tour_viewmodel_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/help_budget.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/domain/models/tour_score.dart';
import 'package:reading_good_code/ui/extra_credit/view_models/tour_viewmodel.dart';

import '../../testing/fakes.dart';
import '../../testing/tour_fakes.dart';

final _t0 = DateTime.utc(2026, 9, 29, 12);

const _id = 'sample-project';

Future<TourViewModel> _loaded({
  FakeProjectRepository? projects,
  FakeTourProgressRepository? tours,
  FakeAiTeacherRepository? ai,
  DateTime Function()? clock,
}) async {
  final viewModel = TourViewModel(
    projectId: _id,
    projectRepository: projects ?? FakeProjectRepository(),
    tourProgressRepository: tours ?? FakeTourProgressRepository(),
    aiTeacherRepository: ai,
    clock: clock ?? () => _t0,
  );
  addTearDown(viewModel.dispose);
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

FakeTourProgressRepository _toursWith(TourRecord record) =>
    FakeTourProgressRepository(records: {_id: record});

const _three = StopAnswer(isRight: true, points: 3, choiceId: 'b');

void main() {
  test('a first visit starts at stop 1 with a full budget, and saves it',
      () async {
    final tours = FakeTourProgressRepository();
    final viewModel = await _loaded(tours: tours);

    expect(viewModel.positionText, 'Stop 1 of 6');
    expect(viewModel.scoreText, 'Score 0 / 9');
    expect(viewModel.usesLeft, 3);
    expect(viewModel.refillIn, isNull);
    expect(tours.records[_id]!.attempt!.stopIndex, 0);
    expect(tours.records[_id]!.budget!.usesAt(_t0), HelpBudget.maxUses);
  });

  test("shows the stop's lines with up to 3 lines around them", () async {
    final viewModel = await _loaded();

    expect(viewModel.window.firstLine, 1);
    expect(viewModel.window.lines, hasLength(3));
    expect(viewModel.window.highlight, const LineRange(1, 1));

    await viewModel.goToStop('sample-project.loop');

    expect(viewModel.window.lines.first, 'from greet import greet');
    expect(viewModel.window.highlight, const LineRange(3, 4));
  });

  test('resumes where the learner left off, score included', () async {
    final viewModel = await _loaded(
      tours: _toursWith(TourRecord(
        projectId: _id,
        attempt: const TourAttempt(stopIndex: 3)
            .withAnswer('sample-project.greet', _three),
      )),
    );

    expect(viewModel.index, 3);
    expect(viewModel.score, 3);
  });

  test('a saved position past the end starts again at stop 1', () async {
    final viewModel = await _loaded(
      tours: _toursWith(const TourRecord(
        projectId: _id,
        attempt: TourAttempt(stopIndex: 42),
      )),
    );

    expect(viewModel.index, 0);
  });

  test('Next and Back move and save the position', () async {
    final tours = FakeTourProgressRepository();
    final viewModel = await _loaded(tours: tours);

    await viewModel.next();
    expect(viewModel.positionText, 'Stop 2 of 6');
    expect(tours.records[_id]!.attempt!.stopIndex, 1);

    await viewModel.back();
    await viewModel.back();
    expect(viewModel.index, 0);
  });

  test('right first time scores 3; a second pick changes nothing', () async {
    final viewModel = await _loaded();
    await viewModel.next();

    await viewModel.choose('b');
    await viewModel.choose('a');

    expect(viewModel.answerFor(viewModel.stop)!.points, 3);
    expect(viewModel.answerFor(viewModel.stop)!.choiceId, 'b');
    expect(viewModel.scoreText, 'Score 3 / 9');
  });

  test('a wrong answer scores 0 and opens the stop', () async {
    final viewModel = await _loaded();
    await viewModel.next();

    await viewModel.choose('a');

    expect(viewModel.answerFor(viewModel.stop)!.points, 0);
    expect(viewModel.isOpen(viewModel.stop), isTrue);
  });

  test('each help use before answering costs a point', () async {
    final viewModel = await _loaded();
    await viewModel.next();

    expect(viewModel.spendHelp('sample-project.greet'), isTrue);
    await viewModel.choose('b');

    expect(viewModel.answerFor(viewModel.stop)!.points, 2);
    expect(viewModel.usesLeft, 2);
    expect(viewModel.refillIn, HelpBudget.refillEvery);
  });

  test('help is free on read stops and after answering', () async {
    final viewModel = await _loaded();

    expect(viewModel.isHelpLimited('sample-project.intro'), isFalse);
    expect(viewModel.spendHelp('sample-project.intro'), isTrue);
    await viewModel.next();
    await viewModel.choose('b');
    expect(viewModel.spendHelp('sample-project.greet'), isTrue);

    expect(viewModel.usesLeft, 3);
  });

  test('the budget locks at zero and gives one back after 10 minutes',
      () async {
    var now = _t0;
    final viewModel = await _loaded(clock: () => now);
    await viewModel.next();
    final gate = viewModel.gateFor(viewModel.stop);

    for (var i = 0; i < 3; i++) {
      expect(gate.trySpend(), isTrue);
    }
    expect(gate.trySpend(), isFalse);
    expect(gate.isLocked, isTrue);
    expect(gate.refillIn, const Duration(minutes: 10));

    now = _t0.add(const Duration(minutes: 10));

    expect(gate.usesLeft, 1);
    expect(gate.isLocked, isFalse);
  });

  test('a run stop scores once revealed and marked', () async {
    final viewModel = await _loaded();
    await viewModel.goToStop('sample-project.output');

    await viewModel.markRun(gotIt: true);
    expect(viewModel.answerFor(viewModel.stop), isNull);

    await viewModel.reveal();
    expect(viewModel.isRevealed(viewModel.stop), isTrue);
    expect(viewModel.isHelpLimited('sample-project.output'), isFalse);

    await viewModel.markRun(gotIt: true);
    expect(viewModel.answerFor(viewModel.stop)!.points, 3);
  });

  test('finishing keeps a higher earlier best and marks the project done',
      () async {
    final tours = _toursWith(TourRecord(
      projectId: _id,
      bestScore: 8,
      isFinished: true,
      attempt: const TourAttempt(stopIndex: 5)
          .withAnswer('sample-project.greet', _three),
    ));
    final viewModel = await _loaded(tours: tours);

    await viewModel.next();

    expect(viewModel.isAtEnd, isTrue);
    expect(viewModel.finalScore, 3);
    expect(viewModel.isNewBest, isFalse);
    expect(viewModel.bestScore, 8);
    expect(tours.records[_id]!.isFinished, isTrue);
    expect(tours.records[_id]!.attempt, isNull);
  });

  test('a first finish is a new best', () async {
    final tours = FakeTourProgressRepository();
    final viewModel = await _loaded(tours: tours);
    await viewModel.next();
    await viewModel.choose('b');

    await viewModel.finish();

    expect(viewModel.isNewBest, isTrue);
    expect(tours.records[_id]!.bestScore, 3);
  });

  test('a retake starts a fresh score and a full budget', () async {
    final viewModel = await _loaded();
    await viewModel.next();
    viewModel.spendHelp('sample-project.greet');
    await viewModel.choose('b');
    await viewModel.finish();

    await viewModel.retake();

    expect(viewModel.isAtEnd, isFalse);
    expect(viewModel.index, 0);
    expect(viewModel.score, 0);
    expect(viewModel.usesLeft, 3);
    expect(viewModel.bestScore, 2);
  });

  test('a citation jumps to its stop; an unknown id does nothing', () async {
    final viewModel = await _loaded();

    await viewModel.goToStop('sample-project.loop');
    await viewModel.goToStop('sample-project.nope');

    expect(viewModel.positionText, 'Stop 3 of 6');
  });

  test("files that can't be fetched make the load an error", () async {
    final viewModel =
        await _loaded(projects: FakeProjectRepository()..failFiles = true);

    expect(viewModel.load.error, isTrue);
  });

  test('askFor: none without an AI teacher; the tour context otherwise',
      () async {
    final plain = await _loaded();
    expect(plain.askFor(plain.stop), isNull);

    final ai = FakeAiTeacherRepository();
    final viewModel = await _loaded(ai: ai);
    await viewModel.next();
    final ask = viewModel.askFor(viewModel.stop)!();
    addTearDown(ask.dispose);

    await ask.ask('Why?');
    await pumpEventQueue();

    expect(ai.groundedTours.single.answered, isFalse);
    expect(ai.groundedTours.single.stop.id, 'sample-project.greet');
    expect(viewModel.usesLeft, 2);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/ui/extra_credit/tour_viewmodel_test.dart`
Expected: FAIL, `tour_viewmodel.dart` doesn't exist.

- [ ] **Step 3: Write the view model**

`lib/ui/extra_credit/view_models/tour_viewmodel.dart`:

```dart
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../data/repositories/ai_teacher/ai_teacher_repository.dart';
import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/tour_progress/tour_progress_repository.dart';
import '../../../domain/ai_teacher/tour_grounding.dart';
import '../../../domain/models/help_budget.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/project.dart';
import '../../../domain/models/teacher_notes.dart';
import '../../../domain/models/tour_record.dart';
import '../../../domain/models/tour_score.dart';
import '../../../utils/clock.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../teacher/view_models/ask_viewmodel.dart';
import '../../teacher/view_models/help_gate.dart';
import 'tour_help_gate.dart';

/// Lines shown above and below a stop's own lines.
const int tourContextLines = 3;

/// The part of a file the tour screen shows for one stop.
class CodeWindow {
  const CodeWindow({
    required this.lines,
    required this.firstLine,
    required this.highlight,
  });

  final List<String> lines;

  /// The file line number of `lines.first`.
  final int firstLine;
  final LineRange highlight;
}

/// One project's guided tour: which stop is showing, the answers and score,
/// the shared help budget, and the saved record behind "Continue tour".
class TourViewModel extends ChangeNotifier {
  TourViewModel({
    required this.projectId,
    required ProjectRepository projectRepository,
    required TourProgressRepository tourProgressRepository,
    AiTeacherRepository? aiTeacherRepository,
    Clock clock = DateTime.now,
  })  : _projects = projectRepository,
        _tours = tourProgressRepository,
        _ai = aiTeacherRepository,
        _clock = clock {
    load = Command0(_load)..execute();
  }

  final String projectId;
  final ProjectRepository _projects;
  final TourProgressRepository _tours;
  final AiTeacherRepository? _ai;
  final Clock _clock;

  late final Command0<void> load;

  Project? _project;
  Map<String, String> _files = const {};
  TourRecord? _record;
  TourAttempt _attempt = const TourAttempt();

  /// Null means full.
  HelpBudget? _budget;
  bool _isAtEnd = false;
  int? _finalScore;
  int? _bestBefore;

  /// Run-stop predictions typed so far; free text, never scored or saved.
  final Map<String, String> _predictions = {};

  Project get project => _project!;

  List<TourStop> get stops => project.tour;

  int get index => _attempt.stopIndex;

  TourStop get stop => stops[index];

  bool get isFirst => index == 0;

  bool get isLast => index == stops.length - 1;

  String get positionText => 'Stop ${index + 1} of ${stops.length}';

  int get score => _attempt.score;

  int get maxScore => maxScoreFor(project);

  String get scoreText => 'Score $score / $maxScore';

  /// The end view is showing: the tour was just finished.
  bool get isAtEnd => _isAtEnd;

  int? get finalScore => _finalScore;

  int? get bestScore => _record?.bestScore;

  bool get isNewBest {
    final score = _finalScore;
    final before = _bestBefore;
    return score != null && (before == null || score > before);
  }

  String fileText(String path) => _files[path] ?? '';

  /// The stop's lines with up to [tourContextLines] lines around them.
  CodeWindow get window {
    final lines = codeLines(fileText(stop.file));
    final first = math.max(1, stop.lines.start - tourContextLines);
    final last = math.min(lines.length, stop.lines.end + tourContextLines);
    return CodeWindow(
      lines: last < first
          ? const []
          : List.unmodifiable(lines.sublist(first - 1, last)),
      firstLine: first,
      highlight: stop.lines,
    );
  }

  /// A read stop, or a scored stop already answered or revealed.
  bool isOpen(TourStop stop) => !stop.isScored || _attempt.isOpen(stop.id);

  StopAnswer? answerFor(TourStop stop) => _attempt.answers[stop.id];

  bool isRevealed(TourStop stop) => _attempt.revealed.contains(stop.id);

  String predictionFor(TourStop stop) => _predictions[stop.id] ?? '';

  void setPrediction(String text) {
    _predictions[stop.id] = text;
  }

  HelpBudget get _fullOrSaved => _budget ?? HelpBudget.full(_clock());

  int get usesLeft => _fullOrSaved.usesAt(_clock());

  Duration? get refillIn => _fullOrSaved.refillIn(_clock());

  Future<Result<void>> _load() async {
    final projectResult = await _projects.getProject(projectId);
    if (projectResult case Error(:final error)) return Result.error(error);
    final project = (projectResult as Ok<Project>).value;
    final filesResult = await _projects.getFiles(project);
    if (filesResult case Error(:final error)) return Result.error(error);
    final saved = await _readRecord();
    final record = saved.attempt == null ? saved.started(_clock()) : saved;
    final attempt = record.attempt!;
    _project = project;
    _files = (filesResult as Ok<Map<String, String>>).value;
    _record = record;
    _attempt =
        attempt.stopIndex < project.tour.length ? attempt : attempt.atStop(0);
    _budget = record.budget;
    notifyListeners();
    if (saved.attempt == null) await _save();
    return const Result.ok(null);
  }

  Future<TourRecord> _readRecord() async =>
      switch (await _tours.getRecord(projectId)) {
        Ok(:final value) => value,
        Error() => TourRecord.empty(projectId),
      };

  /// Answers the current predict stop. Only the first pick counts.
  Future<void> choose(String choiceId) async {
    final current = stop;
    final question = current.question;
    if (question == null || _attempt.answers.containsKey(current.id)) return;
    _answer(current, isRight: question.isCorrect(choiceId), choiceId: choiceId);
    await _save();
  }

  /// Shows the current run stop's recorded output.
  Future<void> reveal() async {
    final current = stop;
    if (current.run == null || isRevealed(current)) return;
    _attempt = _attempt.withRevealed(current.id);
    notifyListeners();
    await _save();
  }

  /// "I got it" or "Not quite", after Reveal.
  Future<void> markRun({required bool gotIt}) async {
    final current = stop;
    if (!isRevealed(current) || _attempt.answers.containsKey(current.id)) {
      return;
    }
    _answer(current, isRight: gotIt);
    await _save();
  }

  void _answer(TourStop stop, {required bool isRight, String? choiceId}) {
    _attempt = _attempt.withAnswer(
      stop.id,
      StopAnswer.scored(
        isRight: isRight,
        helpUsed: _attempt.helpUsedOn(stop.id),
        choiceId: choiceId,
      ),
    );
    notifyListeners();
  }

  /// The next stop; on the last one, finishes the tour. Unanswered stops
  /// are skipped and score 0.
  Future<void> next() => isLast ? finish() : _goTo(index + 1);

  Future<void> back() async {
    if (!isFirst) await _goTo(index - 1);
  }

  /// Jumps to the stop a citation names.
  Future<void> goToStop(String stopId) async {
    final target = project.indexOfStop(stopId);
    if (target < 0 || _isAtEnd) return;
    await _goTo(target);
  }

  Future<void> _goTo(int target) async {
    _attempt = _attempt.atStop(target);
    notifyListeners();
    await _save();
  }

  /// Ends the attempt: the project is done, and the score replaces the
  /// best only when it is higher.
  Future<void> finish() async {
    final record = _current;
    _bestBefore = record.bestScore;
    _finalScore = _attempt.score;
    _record = record.finished(_attempt.score);
    _isAtEnd = true;
    notifyListeners();
    _logFailure(await _tours.saveRecord(_record!));
  }

  /// A fresh score and a full budget, from stop 1.
  Future<void> retake() async {
    final record = _current.started(_clock());
    _record = record;
    _attempt = record.attempt!;
    _budget = record.budget;
    _predictions.clear();
    _isAtEnd = false;
    _finalScore = null;
    _bestBefore = null;
    notifyListeners();
    await _save();
  }

  TourRecord get _current =>
      _record!.withAttempt(_attempt).withBudget(_budget);

  Future<void> _save() async {
    final record = _current;
    _record = record;
    _logFailure(await _tours.saveRecord(record));
  }

  void _logFailure(Result<void> result) {
    if (result case Error(:final error)) {
      debugPrint('Could not save the tour: $error');
    }
  }

  /// Help on [stopId] costs a use: a scored stop not yet answered.
  bool isHelpLimited(String stopId) {
    final target = project.stopById(stopId);
    return target != null && !isOpen(target);
  }

  /// Spends one use on [stopId] when help there is limited. False when
  /// none are left.
  bool spendHelp(String stopId) {
    if (!isHelpLimited(stopId)) return true;
    final spent = _fullOrSaved.spend(_clock());
    if (spent == null) return false;
    _budget = spent;
    _attempt = _attempt.withHelpUsed(stopId);
    notifyListeners();
    unawaited(_save());
    return true;
  }

  /// Rebuilds listeners so a refill and the countdown show.
  void refreshBudget() => notifyListeners();

  HelpGate gateFor(TourStop stop) =>
      TourHelpGate(viewModel: this, stopId: stop.id);

  /// The stop as a text section, which is all the help sheet needs.
  Section sectionFor(TourStop stop) => Section(
        id: stop.id,
        kind: SectionKind.text,
        title: stop.title,
        body: stop.explanation,
      );

  /// Opens "Ask your own question" for [stop]; null without an AI teacher.
  AskViewModel Function()? askFor(TourStop stop) {
    final repository = _ai;
    if (repository == null) return null;
    return () => AskViewModel.forTour(
          repository: repository,
          context: TourAskContext(
            project: project,
            stop: stop,
            fileText: fileText(stop.file),
            answered: isOpen(stop),
          ),
          gate: gateFor(stop),
        );
  }
}
```

- [ ] **Step 4: Write the gate**

`lib/ui/extra_credit/view_models/tour_help_gate.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../../domain/models/help_budget.dart';
import '../../teacher/view_models/help_gate.dart';
import 'tour_viewmodel.dart';

/// The help gate for one tour stop: the tour's shared budget, limiting
/// help only while that stop is unanswered.
class TourHelpGate implements HelpGate {
  TourHelpGate({required TourViewModel viewModel, required this.stopId})
      : _viewModel = viewModel;

  final TourViewModel _viewModel;
  final String stopId;

  @override
  bool get isLimited => _viewModel.isHelpLimited(stopId);

  @override
  int get usesLeft => _viewModel.usesLeft;

  @override
  int get maxUses => HelpBudget.maxUses;

  @override
  Duration? get refillIn => _viewModel.refillIn;

  @override
  bool get isLocked => isLimited && usesLeft == 0;

  @override
  bool trySpend() => _viewModel.spendHelp(stopId);

  @override
  void refresh() => _viewModel.refreshBudget();

  @override
  void addListener(VoidCallback listener) => _viewModel.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _viewModel.removeListener(listener);
}
```

- [ ] **Step 5: Run the tests and analyze**

Run: `dart format lib/ui/extra_credit/view_models/tour_viewmodel.dart lib/ui/extra_credit/view_models/tour_help_gate.dart test/ui/extra_credit/tour_viewmodel_test.dart && flutter test test/ui/extra_credit test/architecture && flutter analyze`
Expected: all pass; `No issues found!`

- [ ] **Step 6: Commit**

```bash
git add lib/ui/extra_credit/view_models/tour_viewmodel.dart lib/ui/extra_credit/view_models/tour_help_gate.dart test/ui/extra_credit/tour_viewmodel_test.dart
git commit -m "feat: tour view model with scoring, help budget and resume"
```

---

### Task 11: The tour screen

**Files:**
- Create: `lib/ui/extra_credit/widgets/tour_screen.dart`, `lib/ui/extra_credit/widgets/tour_stop_question.dart`
- Modify: `lib/routing/router.dart`
- Test: `test/ui/extra_credit/tour_screen_test.dart`

**Interfaces:**
- Consumes: everything `TourViewModel` produces (Task 10); `showHelpSheet(..., gate:, onCite:)` (Task 7); `CodeLinesView`, `OutputView` (`lib/ui/teacher/widgets/code_lines_view.dart`); `showFileViewer`, `WrittenForTourLabel`, `projectLoadError` (Task 9); `Routes.project`, `Routes.tourSegment` (Task 8).
- Produces:
  - `TourScreen({required TourViewModel viewModel})`: keys `tour-position`, `tour-score`, `tour-code`, `open-file`, `tour-ask`, `tour-back`, `tour-next` (label `Next`, or `Finish` on the last stop), end view keys `tour-final-score`, `tour-best`, `tour-done`, `tour-retake`
  - `PredictCard({required TourViewModel viewModel})`: keys `choice-<id>`, `predict-verdict`, `predict-why`, `predict-answer`, `stop-points`
  - `RunCard({required TourViewModel viewModel})`: keys `run-prediction`, `run-reveal`, `recorded-run`, `run-got-it`, `run-not-quite`, `stop-points`

- [ ] **Step 1: Write the failing test**

`test/ui/extra_credit/tour_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/domain/models/help_budget.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/domain/models/tour_score.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/extra_credit/view_models/tour_viewmodel.dart';
import 'package:reading_good_code/ui/extra_credit/widgets/tour_screen.dart';
import 'package:reading_good_code/ui/teacher/widgets/code_lines_view.dart';

import '../../testing/app.dart';
import '../../testing/fakes.dart';
import '../../testing/tour_fakes.dart';

const _id = 'sample-project';

late DateTime _now;

Future<void> _pumpTour(
  WidgetTester tester, {
  FakeProjectRepository? projects,
  FakeTourProgressRepository? tours,
  FakeAiTeacherRepository? ai,
}) async {
  setScreenSize(tester, const Size(800, 1600));
  final viewModel = TourViewModel(
    projectId: _id,
    projectRepository: projects ?? FakeProjectRepository(),
    tourProgressRepository: tours ?? FakeTourProgressRepository(),
    aiTeacherRepository: ai,
    clock: () => _now,
  );
  addTearDown(viewModel.dispose);
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.build(ThemeChoice.fallback),
    home: TourScreen(viewModel: viewModel),
  ));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

FakeTourProgressRepository _atStop(
  int index, {
  HelpBudget? budget,
  Map<String, StopAnswer> answers = const {},
}) =>
    FakeTourProgressRepository(records: {
      _id: TourRecord(
        projectId: _id,
        attempt: TourAttempt(stopIndex: index, answers: answers),
        budget: budget,
      ),
    });

void main() {
  setUp(() => _now = DateTime.utc(2026, 9, 29, 12));

  testWidgets('shows one stop at a time with its lines highlighted',
      (tester) async {
    await _pumpTour(tester);

    expect(find.text('Stop 1 of 6'), findsOneWidget);
    expect(find.text('Score 0 / 9'), findsOneWidget);
    expect(find.text('Meet greet'), findsOneWidget);
    final code =
        tester.widget<CodeLinesView>(find.byKey(const ValueKey('tour-code')));
    expect(code.highlight, const LineRange(1, 1));
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const ValueKey('tour-back')))
          .onPressed,
      isNull,
    );

    await _tap(tester, 'tour-next');

    expect(find.text('Stop 2 of 6'), findsOneWidget);
  });

  testWidgets('a right answer shows Right, its why and the points',
      (tester) async {
    await _pumpTour(tester, tours: _atStop(1));

    await _tap(tester, 'choice-b');

    expect(find.text('Right'), findsOneWidget);
    expect(find.text('The f-string puts the name between Hello and the !.'),
        findsOneWidget);
    expect(find.text('+3 points'), findsOneWidget);
    expect(find.text('Score 3 / 9'), findsOneWidget);
  });

  testWidgets('a wrong answer shows Not quite and the right answer',
      (tester) async {
    await _pumpTour(tester, tours: _atStop(1));

    await _tap(tester, 'choice-a');

    expect(find.text('Not quite'), findsOneWidget);
    expect(find.textContaining('The answer: "Hello, Ada!"'), findsOneWidget);
    expect(find.text('+0 points'), findsOneWidget);
  });

  testWidgets('a hint before answering costs a point', (tester) async {
    await _pumpTour(tester, tours: _atStop(1));

    await _tap(tester, 'tour-ask');
    expect(find.textContaining('Help left: 3 of 3'), findsOneWidget);
    await _tap(tester, 'show-hint');
    await _tap(tester, 'close-help');
    await _tap(tester, 'choice-b');

    expect(find.text('+2 points'), findsOneWidget);
    expect(find.text('Score 2 / 9'), findsOneWidget);
  });

  testWidgets('a spent budget locks help and counts down to the refill',
      (tester) async {
    await _pumpTour(
      tester,
      tours: _atStop(
        1,
        budget: HelpBudget(
          uses: 0,
          since: _now.subtract(const Duration(minutes: 2, seconds: 18)),
        ),
      ),
    );

    await _tap(tester, 'tour-ask');

    expect(find.text('Help refills in 7:42'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const ValueKey('show-hint')))
          .onPressed,
      isNull,
    );

    _now = _now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Help refills in 7:41'), findsOneWidget);

    _now = _now.add(const Duration(minutes: 8));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Help left: 1 of 3'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const ValueKey('show-hint')))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('a run stop: predict, reveal the recorded run, then mark it',
      (tester) async {
    await _pumpTour(tester, tours: _atStop(3));

    await tester.enterText(
        find.byKey(const ValueKey('run-prediction')), 'Hello twice');
    await _tap(tester, 'run-reveal');

    expect(find.text('Recorded run'), findsOneWidget);
    expect(find.text('Hello, Ada!\nHello, Grace!\n'), findsOneWidget);

    await _tap(tester, 'run-got-it');

    expect(find.text('You got it · +3 points'), findsOneWidget);
  });

  testWidgets('a citation in an AI answer jumps to that stop',
      (tester) async {
    final ai = FakeAiTeacherRepository(
      reply: const [ReplyText('See the loop [[sample-project.loop]].')],
    );
    await _pumpTour(tester, tours: _atStop(1), ai: ai);

    await _tap(tester, 'tour-ask');
    await tester.enterText(find.byKey(const ValueKey('ask-input')), 'Why?');
    await _tap(tester, 'ask-send');
    await _tap(tester, 'cite-sample-project.loop');

    expect(find.byKey(const ValueKey('help-sheet')), findsNothing);
    expect(find.text('Stop 3 of 6'), findsOneWidget);
  });

  testWidgets('the last stop finishes the tour; a retake starts over',
      (tester) async {
    await _pumpTour(
      tester,
      tours: _atStop(5, answers: const {
        'sample-project.greet': StopAnswer(isRight: true, points: 3),
      }),
    );
    expect(find.text('Finish'), findsOneWidget);

    await _tap(tester, 'tour-next');

    expect(find.text('Tour finished'), findsOneWidget);
    expect(find.text('Score 3 / 9'), findsOneWidget);
    expect(find.text('A new best score!'), findsOneWidget);

    await _tap(tester, 'tour-retake');

    expect(find.text('Stop 1 of 6'), findsOneWidget);
    expect(find.text('Score 0 / 9'), findsOneWidget);
  });

  testWidgets("says when the project can't load, and Retry loads it",
      (tester) async {
    final projects = FakeProjectRepository()..failFiles = true;
    await _pumpTour(tester, projects: projects);

    expect(find.text("Couldn't load this project. Check your connection."),
        findsOneWidget);

    projects.failFiles = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Stop 1 of 6'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/ui/extra_credit/tour_screen_test.dart`
Expected: FAIL, `tour_screen.dart` doesn't exist.

- [ ] **Step 3: Write the stop questions**

`lib/ui/extra_credit/widgets/tour_stop_question.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../domain/models/project.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../teacher/widgets/code_lines_view.dart';
import '../view_models/tour_viewmodel.dart';

const double _choiceRadius = 12;

String _pointsText(int points) =>
    points == 1 ? '+1 point' : '+$points points';

/// A predict stop's choices; once one is picked, Right or Not quite with
/// the why. Only the first pick counts.
class PredictCard extends StatelessWidget {
  const PredictCard({required this.viewModel, super.key});

  final TourViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final stop = viewModel.stop;
    final question = stop.question!;
    final answer = viewModel.answerFor(stop);
    final picked =
        answer == null ? null : question.choice(answer.choiceId ?? '');
    return GlassPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(question.prompt, style: textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final choice in question.choices)
            _ChoiceTile(
              choice: choice,
              isRight: question.isCorrect(choice.id),
              isPicked: answer?.choiceId == choice.id,
              isAnswered: answer != null,
              onTap: () => viewModel.choose(choice.id),
            ),
          if (answer != null) ...[
            const SizedBox(height: 8),
            Text(
              answer.isRight ? 'Right' : 'Not quite',
              key: const ValueKey('predict-verdict'),
              style: textTheme.titleMedium?.copyWith(
                color: answer.isRight ? palette.correct : palette.incorrect,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (picked != null)
              Text(picked.why, key: const ValueKey('predict-why')),
            if (!answer.isRight)
              Text(
                'The answer: ${question.correctChoice.text}. '
                '${question.correctChoice.why}',
                key: const ValueKey('predict-answer'),
              ),
            const SizedBox(height: 4),
            Text(
              _pointsText(answer.points),
              key: const ValueKey('stop-points'),
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.choice,
    required this.isRight,
    required this.isPicked,
    required this.isAnswered,
    required this.onTap,
  });

  final TourChoice choice;
  final bool isRight;
  final bool isPicked;
  final bool isAnswered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final Color? mark = !isAnswered
        ? null
        : isRight
            ? palette.correct
            : isPicked
                ? palette.incorrect
                : null;
    final shape = BorderRadius.circular(_choiceRadius);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: palette.choiceBg,
        shape: RoundedRectangleBorder(
          borderRadius: shape,
          side: BorderSide(
            color: mark ?? palette.glassBorder,
            width: mark == null ? 1 : 2,
          ),
        ),
        child: InkWell(
          key: ValueKey('choice-${choice.id}'),
          borderRadius: shape,
          onTap: isAnswered ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(child: Text(choice.text)),
                if (isAnswered && isRight)
                  Icon(Icons.check_circle, color: palette.correct),
                if (isAnswered && isPicked && !isRight)
                  Icon(Icons.cancel, color: palette.incorrect),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A run stop: the learner's prediction, Reveal, the recorded run, then
/// "I got it" or "Not quite".
class RunCard extends StatefulWidget {
  const RunCard({required this.viewModel, super.key});

  final TourViewModel viewModel;

  @override
  State<RunCard> createState() => _RunCardState();
}

class _RunCardState extends State<RunCard> {
  late final TextEditingController _prediction = TextEditingController(
    text: widget.viewModel.predictionFor(widget.viewModel.stop),
  );

  @override
  void dispose() {
    _prediction.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final viewModel = widget.viewModel;
    final stop = viewModel.stop;
    final run = stop.run!;
    final isRevealed = viewModel.isRevealed(stop);
    final answer = viewModel.answerFor(stop);
    return GlassPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(run.prompt, style: textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('run-prediction'),
            controller: _prediction,
            enabled: !isRevealed,
            minLines: 2,
            maxLines: 6,
            onChanged: viewModel.setPrediction,
            decoration: const InputDecoration(
              hintText: 'Type what you think it prints',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          if (!isRevealed)
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                key: const ValueKey('run-reveal'),
                onPressed: viewModel.reveal,
                child: const Text('Reveal'),
              ),
            )
          else ...[
            Text(
              'Recorded run',
              key: const ValueKey('recorded-run'),
              style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              'What ${run.entry} printed when CI ran it at the pinned commit.',
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: 6),
            OutputView(text: run.expectedOutput),
            const SizedBox(height: 8),
            if (answer == null)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    key: const ValueKey('run-got-it'),
                    onPressed: () => viewModel.markRun(gotIt: true),
                    child: const Text('I got it'),
                  ),
                  OutlinedButton(
                    key: const ValueKey('run-not-quite'),
                    onPressed: () => viewModel.markRun(gotIt: false),
                    child: const Text('Not quite'),
                  ),
                ],
              )
            else
              Text(
                '${answer.isRight ? 'You got it' : 'Not quite this time'} · '
                '${_pointsText(answer.points)}',
                key: const ValueKey('stop-points'),
              ),
          ],
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Write the tour screen**

`lib/ui/extra_credit/widgets/tour_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/project.dart';
import '../../../domain/models/teacher_notes.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/glass_panel.dart';
import '../../core/ui/load_state_view.dart';
import '../../core/ui/pill_chip.dart';
import '../../teacher/widgets/code_lines_view.dart';
import '../../teacher/widgets/help_sheet.dart';
import '../view_models/tour_viewmodel.dart';
import 'file_viewer.dart';
import 'tour_stop_question.dart';

/// A project's guided tour, one stop at a time, then the final score.
class TourScreen extends StatelessWidget {
  const TourScreen({required this.viewModel, super.key});

  final TourViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Tour'),
          leading: BackButton(
            onPressed: () => context.canPop()
                ? context.pop()
                : context.go(Routes.project(viewModel.projectId)),
          ),
        ),
        body: LoadStateView(
          command: viewModel.load,
          onRetry: viewModel.load.execute,
          errorMessage: projectLoadError,
          builder: (context) => ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) => viewModel.isAtEnd
                ? _TourEnd(viewModel: viewModel)
                : _StopView(viewModel: viewModel),
          ),
        ),
      );
}

String _kindLabel(StopKind kind) => switch (kind) {
      StopKind.read => 'Read',
      StopKind.predict => 'Predict',
      StopKind.run => 'Run',
    };

String _linesLabel(LineRange lines) => lines.start == lines.end
    ? 'line ${lines.start}'
    : 'lines ${lines.start} to ${lines.end}';

class _StopView extends StatelessWidget {
  const _StopView({required this.viewModel});

  final TourViewModel viewModel;

  void _openHelp(BuildContext context, TourStop stop) => showHelpSheet(
        context,
        section: viewModel.sectionFor(stop),
        help: stop.help,
        createAsk: viewModel.askFor(stop),
        gate: viewModel.gateFor(stop),
        onCite: (target) => viewModel.goToStop(target.id),
      );

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final project = viewModel.project;
    final stop = viewModel.stop;
    final window = viewModel.window;
    final isDriver = project.isDriver(stop.file);
    return ListView(
      // A new list per stop, so each stop starts scrolled to the top.
      key: ValueKey('tour-${stop.id}'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Row(
          children: [
            Text(viewModel.positionText,
                key: const ValueKey('tour-position'),
                style: textTheme.labelLarge),
            const Spacer(),
            Text(viewModel.scoreText,
                key: const ValueKey('tour-score'),
                style: textTheme.labelLarge),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          stop.title,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            PillChip(
              label: _kindLabel(stop.kind),
              foreground: palette.chipFg,
              background: palette.chipBg,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${stop.file}, ${_linesLabel(stop.lines)}',
                style: textTheme.bodySmall?.copyWith(color: palette.muted),
              ),
            ),
            TextButton(
              key: const ValueKey('open-file'),
              onPressed: () => showFileViewer(
                context,
                path: stop.file,
                text: viewModel.fileText(stop.file),
                isDriver: isDriver,
              ),
              child: const Text('Whole file'),
            ),
          ],
        ),
        if (isDriver) ...[
          const WrittenForTourLabel(),
          const SizedBox(height: 8),
        ],
        CodeLinesView(
          key: const ValueKey('tour-code'),
          lines: window.lines,
          firstLineNumber: window.firstLine,
          highlight: window.highlight,
        ),
        const SizedBox(height: 12),
        Text(stop.explanation,
            style: textTheme.bodyLarge?.copyWith(height: 1.5)),
        if (stop.question != null) ...[
          const SizedBox(height: 16),
          PredictCard(viewModel: viewModel),
        ],
        if (stop.run != null) ...[
          const SizedBox(height: 16),
          RunCard(key: ValueKey('run-${stop.id}'), viewModel: viewModel),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const ValueKey('tour-ask'),
            onPressed: () => _openHelp(context, stop),
            icon: const Icon(Icons.forum_outlined),
            label: const Text('Ask the teacher'),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            OutlinedButton(
              key: const ValueKey('tour-back'),
              onPressed: viewModel.isFirst ? null : viewModel.back,
              child: const Text('Back'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              key: const ValueKey('tour-next'),
              onPressed: viewModel.next,
              child: Text(viewModel.isLast ? 'Finish' : 'Next'),
            ),
          ],
        ),
      ],
    );
  }
}

class _TourEnd extends StatelessWidget {
  const _TourEnd({required this.viewModel});

  final TourViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final best = viewModel.bestScore ?? 0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        GlassPanel(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tour finished',
                style: textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'Score ${viewModel.finalScore} / ${viewModel.maxScore}',
                key: const ValueKey('tour-final-score'),
                style: textTheme.titleLarge,
              ),
              Text(
                viewModel.isNewBest
                    ? 'A new best score!'
                    : 'Your best: $best / ${viewModel.maxScore}',
                key: const ValueKey('tour-best'),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    key: const ValueKey('tour-done'),
                    onPressed: () =>
                        context.go(Routes.project(viewModel.projectId)),
                    child: const Text('Back to the project'),
                  ),
                  OutlinedButton(
                    key: const ValueKey('tour-retake'),
                    onPressed: viewModel.retake,
                    child: const Text('Take the tour again'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
```

- [ ] **Step 5: Route to it**

`lib/routing/router.dart`: add

```dart
import '../ui/extra_credit/view_models/tour_viewmodel.dart';
import '../ui/extra_credit/widgets/tour_screen.dart';
```

and give the `Routes.projectSegment` `GoRoute` (from Task 9) a child route, after its `builder:`:

```dart
                      routes: [
                        GoRoute(
                          path: Routes.tourSegment,
                          builder: (context, state) => scopedScreen(
                            state,
                            create: (context) => TourViewModel(
                              projectId: state.pathParameters['projectId']!,
                              projectRepository: context.read(),
                              tourProgressRepository: context.read(),
                              aiTeacherRepository: context.read(),
                            ),
                            builder: (context, viewModel) => TourScreen(
                              viewModel: viewModel,
                            ),
                          ),
                        ),
                      ],
```

- [ ] **Step 6: Run the tests and analyze**

Run: `dart format lib/ui/extra_credit/widgets/tour_screen.dart lib/ui/extra_credit/widgets/tour_stop_question.dart lib/routing/router.dart test/ui/extra_credit/tour_screen_test.dart && flutter test test/ui test/architecture && flutter analyze`
Expected: all pass; `No issues found!`

- [ ] **Step 7: Commit**

```bash
git add lib/ui/extra_credit/widgets/tour_screen.dart lib/ui/extra_credit/widgets/tour_stop_question.dart lib/routing/router.dart test/ui/extra_credit/tour_screen_test.dart
git commit -m "feat: tour screen with predict and run stops, help and the end score"
```

---

### Task 12: "Projects toured" on the Progress page, and the whole flow

**Files:**
- Modify: `lib/ui/progress/view_models/progress_viewmodel.dart`, `lib/ui/progress/widgets/progress_screen.dart`, `lib/routing/router.dart`, `test/ui/progress/progress_viewmodel_test.dart`
- Test: `test/ui/extra_credit_flow_test.dart` (new), `test/ui/progress/progress_screen_test.dart` (new)

**Interfaces:**
- Consumes: `ProjectRepository.getProjects` (Task 4), `TourProgressRepository.finishedProjectIds` (Task 5), all Extra credit screens (Tasks 8–11), `testApp(projects:, tours:)`.
- Produces: `ProgressViewModel({required LessonRepository lessonRepository, required ProgressRepository progressRepository, ProjectRepository? projectRepository, TourProgressRepository? tourProgressRepository, CodeLanguage? language})` with `int get projectCount` and `int get projectsToured`; the summary stat has key `projects-toured` and shows only when there are projects.

- [ ] **Step 1: Write the failing tests**

`test/ui/progress/progress_viewmodel_test.dart`: add the imports

```dart
import 'package:reading_good_code/domain/models/tour_record.dart';

import '../../testing/project_fixture.dart';
import '../../testing/tour_fakes.dart';
```

and inside `main()`:

```dart
  test('counts the projects whose tour was finished', () async {
    final viewModel = ProgressViewModel(
      lessonRepository: FakeLessonRepository(),
      progressRepository: FakeProgressRepository(),
      projectRepository: FakeProjectRepository(projects: [
        sampleProject,
        sampleProjectVariant(id: 'other-project'),
      ]),
      tourProgressRepository: FakeTourProgressRepository(records: {
        'sample-project':
            const TourRecord(projectId: 'sample-project').finished(5),
        'other-project': const TourRecord(
          projectId: 'other-project',
          attempt: TourAttempt(),
        ),
      }),
      language: CodeLanguage.dart,
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.projectCount, 2);
    expect(viewModel.projectsToured, 1);
  });

  test('without the project repositories there are no projects', () async {
    final viewModel = await _loaded();
    expect(viewModel.projectCount, 0);
  });
```

`test/ui/progress/progress_screen_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/progress/view_models/progress_viewmodel.dart';
import 'package:reading_good_code/ui/progress/widgets/progress_screen.dart';

import '../../testing/fakes.dart';
import '../../testing/tour_fakes.dart';

void main() {
  testWidgets('the summary says how many projects were toured',
      (tester) async {
    final viewModel = ProgressViewModel(
      lessonRepository: FakeLessonRepository(),
      progressRepository: FakeProgressRepository(),
      projectRepository: FakeProjectRepository(),
      tourProgressRepository: FakeTourProgressRepository(records: {
        'sample-project':
            const TourRecord(projectId: 'sample-project').finished(5),
      }),
      language: CodeLanguage.dart,
    );
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.build(ThemeChoice.fallback),
      home: ProgressScreen(viewModel: viewModel),
    ));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('projects-toured')), findsOneWidget);
    expect(find.text('1 of 1'), findsOneWidget);
    expect(find.text('projects toured'), findsOneWidget);
  });
}
```

`test/ui/extra_credit_flow_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

import '../testing/app.dart';
import '../testing/tour_fakes.dart';

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'tab, project, tour: a hint, an answer, resume, finish and the best',
      (tester) async {
    setScreenSize(tester, const Size(800, 1600));
    final tours = FakeTourProgressRepository();
    await tester.pumpWidget(testApp(tours: tours));
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    await _tap(tester, 'tab-extra-credit');
    await _tap(tester, 'project-card-sample-project');
    expect(find.text('Start tour'), findsOneWidget);

    await _tap(tester, 'start-tour');
    expect(find.text('Stop 1 of 6'), findsOneWidget);

    await _tap(tester, 'tour-next');
    await _tap(tester, 'tour-ask');
    await _tap(tester, 'show-hint');
    expect(find.text('Look at the last line of the function.'),
        findsOneWidget);
    await _tap(tester, 'close-help');
    await _tap(tester, 'choice-b');
    expect(find.text('Score 2 / 9'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Continue tour (stop 2 of 6)'), findsOneWidget);

    await _tap(tester, 'start-tour');
    expect(find.text('Stop 2 of 6'), findsOneWidget);
    expect(find.text('Score 2 / 9'), findsOneWidget);

    for (var i = 0; i < 5; i++) {
      await _tap(tester, 'tour-next');
    }
    expect(find.text('Tour finished'), findsOneWidget);
    expect(find.text('A new best score!'), findsOneWidget);

    await _tap(tester, 'tour-done');
    expect(find.text('Take the tour again'), findsOneWidget);
    expect(find.text('Best score 2 / 9'), findsOneWidget);
    expect(tours.records['sample-project']!.isFinished, isTrue);
  });

  testWidgets("a project whose files can't load says so on the tour",
      (tester) async {
    setScreenSize(tester, const Size(800, 1600));
    final projects = FakeProjectRepository()..failFiles = true;
    await tester.pumpWidget(testApp(projects: projects));
    await tester.pumpAndSettle();
    await startLearning(tester, CodeLanguage.dart);

    await _tap(tester, 'tab-extra-credit');
    await _tap(tester, 'project-card-sample-project');
    await _tap(tester, 'start-tour');

    expect(find.text("Couldn't load this project. Check your connection."),
        findsOneWidget);

    projects.failFiles = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Stop 1 of 6'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/ui/progress test/ui/extra_credit_flow_test.dart`
Expected: the progress tests FAIL to compile (`projectRepository` isn't a parameter yet). The flow tests only use screens from Tasks 8–11, so they may already pass; if one fails, fix the screen it names before going on.

- [ ] **Step 3: Count toured projects**

`lib/ui/progress/view_models/progress_viewmodel.dart`: add the imports

```dart
import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/tour_progress/tour_progress_repository.dart';
```

replace the constructor with:

```dart
  ProgressViewModel({
    required LessonRepository lessonRepository,
    required ProgressRepository progressRepository,
    ProjectRepository? projectRepository,
    TourProgressRepository? tourProgressRepository,
    this.language,
  })  : _lessonRepository = lessonRepository,
        _progressRepository = progressRepository,
        _projectRepository = projectRepository,
        _tourProgressRepository = tourProgressRepository {
    load = Command0(_load)..execute();
  }
```

add the fields and getters after `final ProgressRepository _progressRepository;`:

```dart
  final ProjectRepository? _projectRepository;
  final TourProgressRepository? _tourProgressRepository;

  int _projectCount = 0;
  int _projectsToured = 0;

  /// Extra credit projects; 0 when they can't be read.
  int get projectCount => _projectCount;

  /// Projects whose tour has been finished at least once.
  int get projectsToured => _projectsToured;
```

in `_load`, right before `notifyListeners();`, add `await _loadProjects();`, and add this method:

```dart
  /// Projects are a side line here: if they can't be read, the page still
  /// loads, without the line.
  Future<void> _loadProjects() async {
    final projects = _projectRepository;
    final tours = _tourProgressRepository;
    if (projects == null || tours == null) return;
    if (await projects.getProjects() case Ok(value: final all)) {
      final finished = switch (await tours.finishedProjectIds()) {
        Ok(:final value) => value,
        Error() => const <String>{},
      };
      _projectCount = all.length;
      _projectsToured =
          all.where((project) => finished.contains(project.id)).length;
    }
  }
```

- [ ] **Step 4: Show it and wire it**

`lib/ui/progress/widgets/progress_screen.dart`: give `_Stat` a key parameter (`const _Stat({required this.value, required this.label, super.key});`), pass the view model to the summary (`_Summary(report: report, viewModel: viewModel)`, with a `final ProgressViewModel viewModel;` field and constructor parameter on `_Summary`), and add as the last child of its `Wrap`:

```dart
          if (viewModel.projectCount > 0)
            _Stat(
              key: const ValueKey('projects-toured'),
              value: '${viewModel.projectsToured} of ${viewModel.projectCount}',
              label: 'projects toured',
            ),
```

`lib/routing/router.dart`, in the `Routes.progress` route's `ProgressViewModel(...)`, add:

```dart
              projectRepository: context.read(),
              tourProgressRepository: context.read(),
```

- [ ] **Step 5: Run everything and analyze**

Run: `dart format lib/ui/progress/view_models/progress_viewmodel.dart lib/ui/progress/widgets/progress_screen.dart lib/routing/router.dart test/ui/progress/progress_viewmodel_test.dart test/ui/progress/progress_screen_test.dart test/ui/extra_credit_flow_test.dart && flutter test && flutter analyze`
Expected: all pass; `No issues found!`

- [ ] **Step 6: Commit**

```bash
git add lib/ui/progress lib/routing/router.dart test/ui/progress test/ui/extra_credit_flow_test.dart
git commit -m "feat: projects toured on the Progress page; Extra credit flow test"
```

---

### Task 13: `verify_projects` in CI

**Files:**
- Create: `tool/projects/project_verifier.dart`, `tool/verify_projects.dart`
- Modify: `.github/workflows/ci.yml`
- Test: `test/tool/project_verifier_test.dart`

**Interfaces:**
- Consumes: `Project`, `RecordedRun` (`entry`, `relativePath`) (Task 1); `checkProject`, `checkProjectFiles` (Task 2); `outputRunners`, `Runner`, `CSharpProject` (`tool/snippets/output_runners.dart`); `runProcess`, `MissingTool` (`tool/snippets/process.dart`); `FakeProcess`, `processResult` (`test/tool/fake_process.dart`).
- Produces:
  - `typedef FetchText = Future<String?> Function(Uri url);` (null when it can't be fetched)
  - `const Map<String, String> licenceHeadings`
  - `Future<List<String>> verifyProject(Project project, {required FetchText fetch, required Map<CodeLanguage, Runner> runners})` (throws `MissingTool` when a runner's tool isn't installed)
  - `List<String> checkLicence(Project project, String? text)`
  - `String programFor(CodeLanguage language, RecordedRun run, Map<String, String> texts, Directory dir)`

How multi-file runs use the single-source runners (they take one `source` and a `dir`): for SQL, `programFor` joins the run files in order with `\n` and the sqlite3 runner reads it on stdin; for Python and TypeScript it writes every run file except the entry into `dir` at its path relative to the entry's folder, and returns the entry's text, which the runner saves as `main.py` or `main.ts` in `dir` and runs there (`python3`, or `npx --yes tsx`, which compiles the files together with the driver).

- [ ] **Step 1: Write the failing test**

`test/tool/project_verifier_test.dart`:

```dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/project.dart';

import '../../tool/projects/project_verifier.dart';
import '../../tool/snippets/output_runners.dart';
import '../testing/project_fixture.dart';
import 'fake_process.dart';

/// jsDelivr for the fixture project: its licence and files, by URL.
Map<String, String> _served({
  String licence = sampleLicence,
  Map<String, String> files = sampleProjectFiles,
}) =>
    {
      '${sampleProject.fileUrl('LICENSE')}': licence,
      for (final entry in files.entries)
        '${sampleProject.fileUrl(entry.key)}': entry.value,
    };

FetchText _fetchFrom(Map<String, String> served) =>
    (url) async => served['$url'];

const _recorded = 'Hello, Ada!\nHello, Grace!\n';

void main() {
  late Directory csharpDir;
  late Directory runDir;

  setUp(() {
    csharpDir = Directory.systemTemp.createTempSync('csharp_test_');
    runDir = Directory.systemTemp.createTempSync('project_test_');
  });

  tearDown(() {
    csharpDir.deleteSync(recursive: true);
    runDir.deleteSync(recursive: true);
  });

  Map<CodeLanguage, Runner> runners(FakeProcess fake) =>
      outputRunners(fake.run, CSharpProject(fake.run, csharpDir));

  test('a good project passes; its run sees greet.py beside main.py',
      () async {
    final written = <String, String>{};
    final fake = FakeProcess((call) {
      final dir = call.workingDirectory!;
      written['greet.py'] = File('$dir/greet.py').readAsStringSync();
      written['main.py'] = File('$dir/main.py').readAsStringSync();
      return processResult(_recorded);
    });

    final problems = await verifyProject(
      sampleProject,
      fetch: _fetchFrom(_served()),
      runners: runners(fake),
    );

    expect(problems, isEmpty);
    expect(fake.calls.single.executable, 'python3');
    expect(written, {'greet.py': sampleGreetPy, 'main.py': sampleMainPy});
  });

  test('output that differs from the recording fails that stop', () async {
    final fake = FakeProcess((_) => processResult('Hi\n'));

    final problems = await verifyProject(
      sampleProject,
      fetch: _fetchFrom(_served()),
      runners: runners(fake),
    );

    expect(problems.single,
        startsWith('sample-project.output: the run printed something else'));
  });

  test('a licence file that does not match fails', () async {
    final fake = FakeProcess((_) => processResult(_recorded));

    final problems = await verifyProject(
      sampleProject,
      fetch: _fetchFrom(_served(licence: 'Apache License\nVersion 2.0\n')),
      runners: runners(fake),
    );

    expect(problems, contains(contains('first line is "Apache License"')));
    expect(problems,
        contains(contains('does not contain the copyright line')));
  });

  test('a file that cannot be fetched fails before anything runs', () async {
    final fake = FakeProcess((_) => processResult(_recorded));

    final problems = await verifyProject(
      sampleProject,
      fetch: _fetchFrom(
          _served(files: {'src/main.py': sampleProjectFiles['src/main.py']!})),
      runners: runners(fake),
    );

    expect(problems, contains(contains('src/greet.py: could not fetch')));
    expect(fake.calls, isEmpty);
  });

  test('stop lines past the end of a fetched file fail', () async {
    final fake = FakeProcess((_) => processResult(_recorded));

    final problems = await verifyProject(
      sampleProject,
      fetch: _fetchFrom(_served(files: {
        ...sampleProjectFiles,
        'src/main.py': 'from greet import greet\n',
      })),
      runners: runners(fake),
    );

    expect(problems, contains(contains('go past line 1')));
  });

  test('programFor joins SQL run files in order', () {
    const run = RecordedRun(
      prompt: 'p',
      files: ['c/schema.sql', 'c/solution.sql'],
      expectedOutput: 'x\n',
    );

    final program = programFor(
      CodeLanguage.sql,
      run,
      {'c/schema.sql': 'CREATE TABLE t(x);', 'c/solution.sql': 'SELECT 1;'},
      runDir,
    );

    expect(program, 'CREATE TABLE t(x);\nSELECT 1;');
  });

  test('programFor lays TypeScript files out around the entry', () {
    const run = RecordedRun(
      prompt: 'p',
      files: ['src/index.ts', 'tour.ts'],
      expectedOutput: 'x\n',
    );

    final program = programFor(
      CodeLanguage.typescript,
      run,
      {'src/index.ts': 'export default 1;\n', 'tour.ts': 'import x from "./src/index";\n'},
      runDir,
    );

    expect(program, 'import x from "./src/index";\n');
    expect(File('${runDir.path}/src/index.ts').readAsStringSync(),
        'export default 1;\n');
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/tool/project_verifier_test.dart`
Expected: FAIL, `project_verifier.dart` doesn't exist.

- [ ] **Step 3: Write the verifier**

`tool/projects/project_verifier.dart`:

```dart
import 'dart:convert';
import 'dart:io';

import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/project.dart';
import 'package:reading_good_code/domain/project_check.dart';

import '../snippets/output_runners.dart';

/// Fetches the text at [url]; null when it can't be fetched.
typedef FetchText = Future<String?> Function(Uri url);

/// The first line a licence file must have, for each allowed licence.
const Map<String, String> licenceHeadings = {
  'MIT': 'MIT License',
  'ISC': 'ISC License',
  'BSD-2-Clause': 'BSD 2-Clause License',
  'BSD-3-Clause': 'BSD 3-Clause License',
};

/// Every problem with [project] at its pinned commit: the offline rules,
/// the licence file, the fetched files, and every run stop's output from
/// [runners]. Empty when it is good. A runner whose tool isn't installed
/// throws [MissingTool] (see `tool/snippets/process.dart`).
Future<List<String>> verifyProject(
  Project project, {
  required FetchText fetch,
  required Map<CodeLanguage, Runner> runners,
}) async {
  final problems = [
    ...checkProject(project),
    ...checkLicence(project, await fetch(project.fileUrl(project.licenceFile))),
  ];
  final texts = <String, String>{};
  for (final path in project.files) {
    final url = project.fileUrl(path);
    final text = await fetch(url);
    if (text == null) {
      problems.add('$path: could not fetch $url');
    } else {
      texts[path] = text;
    }
  }
  // Running a project that is already broken only adds noise.
  if (problems.isNotEmpty) return List.unmodifiable(problems);
  if (project.driver case final driver?) texts[driver.path] = driver.source;
  problems.addAll(checkProjectFiles(project, texts));
  for (final stop in project.tour) {
    final run = stop.run;
    if (run == null) continue;
    final runner = runners[project.language];
    if (runner == null) {
      problems.add('${stop.id}: no runner for ${project.language.name}');
      continue;
    }
    problems.addAll(await _checkRun(stop.id, project.language, run, texts, runner));
  }
  return List.unmodifiable(problems);
}

/// The licence file's first line matches [Project.licence], and it
/// contains [Project.copyright] exactly.
List<String> checkLicence(Project project, String? text) {
  final file = project.licenceFile;
  if (text == null) return ['$file: could not fetch the licence file'];
  final firstLine = text
      .split('\n')
      .map((line) => line.trim())
      .firstWhere((line) => line.isNotEmpty, orElse: () => '');
  final heading = licenceHeadings[project.licence];
  return [
    if (heading != null && firstLine != heading)
      '$file: first line is "$firstLine"; ${project.licence} needs '
          '"$heading"',
    if (!text.contains(project.copyright))
      '$file: does not contain the copyright line "${project.copyright}"',
  ];
}

/// Lays [run] out for the single-source snippet runners and returns the
/// source to hand them. SQL: the run files joined in order. Python and
/// TypeScript: the other run files are written into [dir] at their paths
/// relative to the entry's folder, and the entry's text is returned; the
/// runner saves it as `main.py` or `main.ts` in [dir] and runs it there.
String programFor(
  CodeLanguage language,
  RecordedRun run,
  Map<String, String> texts,
  Directory dir,
) {
  if (language == CodeLanguage.sql) {
    return run.files.map((path) => texts[path]!).join('\n');
  }
  for (final path in run.files.take(run.files.length - 1)) {
    final file = File('${dir.path}/${run.relativePath(path)}');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(texts[path]!);
  }
  return texts[run.entry]!;
}

Future<List<String>> _checkRun(
  String stopId,
  CodeLanguage language,
  RecordedRun run,
  Map<String, String> texts,
  Runner runner,
) async {
  final dir = Directory.systemTemp.createTempSync('project_run_');
  try {
    final result = await runner(dir, programFor(language, run, texts, dir));
    if (result.exitCode == 0 && result.stdout == run.expectedOutput) {
      return const [];
    }
    return [
      '$stopId: the run printed something else (exit ${result.exitCode})\n'
          '  expected: ${jsonEncode(run.expectedOutput)}\n'
          '  actual:   ${jsonEncode(result.stdout)}\n'
          '  stderr:   ${result.stderr}',
    ];
  } finally {
    dir.deleteSync(recursive: true);
  }
}
```

- [ ] **Step 4: Write the command**

`tool/verify_projects.dart`:

```dart
// Checks every project in content/projects against its pinned commit on
// jsDelivr: the licence file, the files and their line ranges, the size
// limits, and that every run stop prints exactly its recorded output (with
// the lesson snippet runners). The contract test checks the rest offline.
//
// Usage: dart run tool/verify_projects.dart [--allow-missing]
// A missing toolchain is reported as skipped, and skips count as failures
// unless --allow-missing is passed (CI never passes it).
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:reading_good_code/domain/models/project.dart';

import 'projects/project_verifier.dart';
import 'snippets/output_runners.dart';
import 'snippets/process.dart';

const Duration _fetchTimeout = Duration(seconds: 30);

Future<void> main(List<String> args) async {
  final allowMissing = args.contains('--allow-missing');
  final client = http.Client();
  final csharpDir = Directory.systemTemp.createTempSync('csharp_');
  final runners =
      outputRunners(runProcess, CSharpProject(runProcess, csharpDir));
  var checked = 0;
  var failures = 0;
  try {
    for (final file in _projectFiles()) {
      final label = file.path;
      try {
        final project = Project.fromJson(
            jsonDecode(file.readAsStringSync()) as Map<String, Object?>);
        final problems = await verifyProject(
          project,
          fetch: (url) => _fetch(client, url),
          runners: runners,
        );
        checked++;
        if (problems.isEmpty) {
          stdout.writeln('ok   $label');
          continue;
        }
        failures++;
        stderr.writeln('FAIL $label');
        for (final problem in problems) {
          stderr.writeln('  $problem');
        }
      } on MissingTool catch (e) {
        stderr.writeln('SKIP $label: $e');
        if (!allowMissing) failures++;
      } on FormatException catch (e) {
        failures++;
        stderr.writeln('FAIL $label: $e');
      }
    }
  } finally {
    client.close();
    csharpDir.deleteSync(recursive: true);
  }
  stdout.writeln('$checked project(s) checked, $failures failure(s)');
  exitCode = failures == 0 ? 0 : 1;
}

Iterable<File> _projectFiles() {
  final dir = Directory('content/projects');
  if (!dir.existsSync()) return const [];
  return dir
      .listSync()
      .whereType<File>()
      .where((file) => file.path.endsWith('.json'));
}

Future<String?> _fetch(http.Client client, Uri url) async {
  try {
    final response = await client.get(url).timeout(_fetchTimeout);
    return response.statusCode == 200 ? utf8.decode(response.bodyBytes) : null;
  } on Exception {
    return null;
  }
}
```

- [ ] **Step 5: Run it in CI**

`.github/workflows/ci.yml`, in the `snippets` job (it already has Python 3.12, Node 22 and sqlite3), after the `dart run tool/verify_snippets.dart` step:

```yaml
      - name: Verify the Extra credit projects
        # Fetches each project at its pinned commit from jsDelivr, checks
        # its licence file, files and line ranges, and runs every run stop
        # with the snippet runners above.
        run: dart run tool/verify_projects.dart
```

- [ ] **Step 6: Run the tests, the command and analyze**

Run: `dart format tool/projects/project_verifier.dart tool/verify_projects.dart test/tool/project_verifier_test.dart && flutter test test/tool && flutter analyze && dart run tool/verify_projects.dart`
Expected: all tests pass; `No issues found!`; the command prints `0 project(s) checked, 0 failure(s)` (no project files exist yet) and exits 0.

- [ ] **Step 7: Commit**

```bash
git add tool/projects/project_verifier.dart tool/verify_projects.dart test/tool/project_verifier_test.dart .github/workflows/ci.yml
git commit -m "ci: verify each project against its pinned commit"
```

---

### Task 14: Project 1, Python: Norvig's `lis.py` (then stop for the owner)

**Files:**
- Create: `content/projects/norvig-lis.json`

**Interfaces:**
- Consumes: the "Projects" contract (Task 2, `docs/contract.md`), `checkProject` via the contract test, `tool/verify_projects.dart` (Task 13).
- Produces: the first real tour, the sample the owner reviews before Tasks 15 and 16.

Facts verified while writing this plan (re-check them in Step 1): norvig/pytudes at `276bb7246f1c96a281ab170ccf8d70f0d781c0bc`; `LICENSE` starts `MIT License` and contains `Copyright (c) 2010-2017 Peter Norvig`; `py/lis.py` has 132 lines, `py/lispytest.py` 122. `lispytest.py`'s own `__main__` block runs `from lispy import *`, which needs `py/lispy.py` (not in this tour, and it would break the 400-line limit), so running it directly fails after the lis.py tests. The tour therefore bundles a 10-line driver that runs only the lis.py tests; its output is 37 lines (28 tests, some spanning several lines, plus the summary), and the run stop records all of it, which is fine.

- [ ] **Step 1: Fetch the real files at the pinned commit**

Run (sandbox allowing `cdn.jsdelivr.net`):

```bash
mkdir -p "$TMPDIR/lis/py" && cd "$TMPDIR/lis"
BASE=https://cdn.jsdelivr.net/gh/norvig/pytudes@276bb7246f1c96a281ab170ccf8d70f0d781c0bc
curl -fsS -o LICENSE "$BASE/LICENSE"
curl -fsS -o py/lis.py "$BASE/py/lis.py"
curl -fsS -o py/lispytest.py "$BASE/py/lispytest.py"
head -3 LICENSE && wc -l py/*.py && cat -n py/lis.py && cat -n py/lispytest.py
```

Expected: `MIT License`, a blank line, `Copyright (c) 2010-2017 Peter Norvig`; 132 and 122 lines. Take every line range below from these `cat -n` listings; if one differs from this plan, the listing wins.

- [ ] **Step 2: Write `content/projects/norvig-lis.json`**

Top-level fields, exactly:

| Field | Value |
|---|---|
| `schemaVersion` | `6` |
| `id` | `"norvig-lis"` |
| `title` | `"A Lisp interpreter in 132 lines of Python"` |
| `summary` | one sentence, e.g. `"Peter Norvig's lis.py reads, parses and evaluates Scheme programs using nothing but Python's standard library."` |
| `language` | `"python"` |
| `repo` | `"norvig/pytudes"` |
| `commit` | `"276bb7246f1c96a281ab170ccf8d70f0d781c0bc"` |
| `licence` | `"MIT"` |
| `licenceFile` | `"LICENSE"` |
| `copyright` | `"Copyright (c) 2010-2017 Peter Norvig"` |
| `excerpt` | `"Two files from pytudes, Peter Norvig's collection of Python programs: the interpreter and its tests. lispytest.py also tests lispy.py, a longer interpreter this tour leaves out."` |
| `files` | `["py/lis.py", "py/lispytest.py"]` |
| `driver` | `{"path": "py/tour_run.py", "source": <the 10 lines below, JSON-encoded, ending in a newline>}` |
| `tour` | the 8 stops below, in this order |

The driver (verified to print the recorded output below):

```python
# Written for this tour. lispytest.py's own main block also tests lispy.py,
# a longer interpreter this tour leaves out, so this runs only lis.py's tests.
import lis
import lispytest

# test() looks up parse, eval and lispstr in lispytest; give it lis.py's.
lispytest.parse = lis.parse
lispytest.eval = lis.eval
lispytest.lispstr = lis.lispstr
lispytest.test(lispytest.lis_tests, 'lis.py')
```

The stops (ids are `norvig-lis.<slug>`):

| # | Slug | Kind | File | Lines | What it teaches |
|---|---|---|---|---|---|
| 1 | `types` | read | `py/lis.py` | 11–13 | Lisp values are plain Python values (worked example below) |
| 2 | `environment` | read | `py/lis.py` | 25–54 | `standard_env`: a dict from names to Python functions, e.g. `'+'` is `op.add` |
| 3 | `tokenize` | predict | `py/lis.py` | 64–66 | brackets become tokens (worked example below) |
| 4 | `read-tokens` | read | `py/lis.py` | 68–82 | `read_from_tokens` calls itself for each `(`, building nested lists |
| 5 | `atom` | predict | `py/lis.py` | 84–90 | int first, then float, else a Symbol: `atom('2.0')` is the float `2.0` |
| 6 | `eval` | read | `py/lis.py` | 110–132 | one `if`/`elif` branch per kind of expression; `define` stores, a list calls |
| 7 | `test-harness` | read | `py/lispytest.py` | the `def test` block (101 to its last `print`) | each test prints `expr => result`, a failure adds `FAIL!!!` |
| 8 | `tests` | run | `py/tour_run.py` | 1–10 | the recorded run (worked example below) |

Every stop's `help`: `sectionId` equal to the stop id, `walkthrough` `[]`, 0–3 `mistakes`, 2–4 `questions`; predict and run stops have 2–3 `hints` from a nudge to nearly the answer (the last hint is never the answer itself); read stops 0–3 hints. Explanations are plain text, 2–4 sentences, and never give away a later predict or run answer.

Worked example, a read stop:

```json
{
  "id": "norvig-lis.types",
  "kind": "read",
  "title": "Lisp values are Python values",
  "file": "py/lis.py",
  "lines": [11, 13],
  "explanation": "lis.py doesn't invent new types. A Lisp symbol is a Python str, a Lisp list is a Python list, and a number is an int or a float. Everything after this builds on these three lines.",
  "help": {
    "sectionId": "norvig-lis.types",
    "hints": [],
    "walkthrough": [],
    "mistakes": [],
    "questions": [
      {
        "question": "Why is Symbol = str and not a class?",
        "answer": "It is an alias: a second name that says what the str is for. Nothing new is created, so a symbol compares and prints like any string."
      },
      {
        "question": "What does (int, float) mean for Number?",
        "answer": "It is a tuple of two types, so isinstance(x, Number) asks whether x is either one."
      }
    ]
  }
}
```

Worked example, a predict stop (the four choices were checked against `tokenize` at this commit):

```json
{
  "id": "norvig-lis.tokenize",
  "kind": "predict",
  "title": "Chopping a program into tokens",
  "file": "py/lis.py",
  "lines": [64, 66],
  "explanation": "tokenize puts a space on both sides of every bracket, then split() cuts the string wherever there is white space. This is all the work it does; making sense of the pieces comes next.",
  "question": {
    "prompt": "What does tokenize('(+ 1 (* 2 3))') return?",
    "choices": [
      {"id": "a", "text": "['(', '+', '1', '(', '*', '2', '3', ')', ')']", "why": "Right: the added spaces free every bracket, so split() makes each one a string of its own. The numbers are still strings; atom turns them into numbers later."},
      {"id": "b", "text": "['(+', '1', '(*', '2', '3))']", "why": "That is what split() alone would give. The two replace calls run first and put spaces around each bracket."},
      {"id": "c", "text": "['+', '1', '*', '2', '3']", "why": "Nothing removes the brackets: replace only adds spaces around them, and they stay as tokens."},
      {"id": "d", "text": "['+', 1, ['*', 2, 3]]", "why": "That nested list is what parse builds from the tokens. tokenize only cuts the text into strings."}
    ],
    "correctChoiceId": "a"
  },
  "help": {
    "sectionId": "norvig-lis.tokenize",
    "hints": [
      "Read the two replace calls before split(): what do they do to each bracket?",
      "After the replaces every bracket has a space on each side, and split() cuts at spaces.",
      "So each bracket, operator and number ends up as its own string, in the order they appear."
    ],
    "walkthrough": [],
    "mistakes": [
      {"mistake": "Expecting tokenize to turn '1' into the number 1.", "why": "It only returns strings; atom, a few lines down, makes the numbers."}
    ],
    "questions": [
      {"question": "Why add spaces instead of scanning character by character?", "answer": "Because Scheme only needs brackets split off; with spaces added, Python's split() does the rest in one call."},
      {"question": "What happens to a string with extra spaces, like '(  + 1)'?", "answer": "split() with no argument treats any run of white space as one gap, so the extra spaces vanish."}
    ]
  }
}
```

Worked example, the run stop. `lines` `[1, 10]` is the whole driver; `files` lists the run in order, entry last; `expectedOutput` is exactly the 37 lines below, JSON-encoded, ending in a newline:

```json
{
  "id": "norvig-lis.tests",
  "kind": "run",
  "title": "Running the tests against lis.py",
  "file": "py/tour_run.py",
  "lines": [1, 10],
  "explanation": "This short file was written for the tour. It hands lis.py's parse, eval and lispstr to the test harness and runs the lis.py tests, the same way lispytest.py's own main block starts.",
  "run": {
    "prompt": "Each test prints one line, then test() prints a summary. What will the last line say?",
    "files": ["py/lis.py", "py/lispytest.py", "py/tour_run.py"],
    "expectedOutput": "<the recorded output below>"
  },
  "help": {
    "sectionId": "norvig-lis.tests",
    "hints": [
      "Look at the last print in test(): what does it count?",
      "It prints how many tests failed out of how many were run, after a row of 45 stars.",
      "lis_tests has 28 tests, and lis.py is the interpreter they were written for."
    ],
    "walkthrough": [],
    "mistakes": [],
    "questions": [
      {"question": "Why not run lispytest.py itself?", "answer": "Its main block also imports lispy.py, a longer interpreter that isn't part of this tour, so it would stop with an error after the lis.py tests."},
      {"question": "Why do some tests print None?", "answer": "define stores a value and returns nothing, and lispstr shows Python's None as None."}
    ]
  }
}
```

The recorded output (Python 3, verified with the driver above at the pinned commit):

```text
(quote (testing 1 (2.0) -3.14e159)) => (testing 1 (2.0) -3.14e+159)
(+ 2 2) => 4
(+ (* 2 100) (* 1 10)) => 210
(if (> 6 5) (+ 1 1) (+ 2 2)) => 2
(if (< 6 5) (+ 1 1) (+ 2 2)) => 4
(define x 3) => None
x => 3
(+ x x) => 6
((lambda (x) (+ x x)) 5) => 10
(define twice (lambda (x) (* 2 x))) => None
(twice 5) => 10
(define compose (lambda (f g) (lambda (x) (f (g x))))) => None
((compose list twice) 5) => (10)
(define repeat (lambda (f) (compose f f))) => None
((repeat twice) 5) => 20
((repeat (repeat twice)) 5) => 80
(define fact (lambda (n) (if (<= n 1) 1 (* n (fact (- n 1)))))) => None
(fact 3) => 6
(fact 50) => 30414093201713378043612608166064768844377641568960512000000000000
(define abs (lambda (n) ((if (> n 0) + -) 0 n))) => None
(list (abs -3) (abs 0) (abs 3)) => (3 0 3)
(define combine (lambda (f)
    (lambda (x y)
      (if (null? x) (quote ())
          (f (list (car x) (car y))
             ((combine f) (cdr x) (cdr y))))))) => None
(define zip (combine cons)) => None
(zip (list 1 2 3 4) (list 5 6 7 8)) => ((1 5) (2 6) (3 7) (4 8))
(define riff-shuffle (lambda (deck) (begin
    (define take (lambda (n seq) (if (<= n 0) (quote ()) (cons (car seq) (take (- n 1) (cdr seq))))))
    (define drop (lambda (n seq) (if (<= n 0) seq (drop (- n 1) (cdr seq)))))
    (define mid (lambda (seq) (/ (length seq) 2)))
    ((combine append) (take (mid deck) deck) (drop (mid deck) deck))))) => None
(riff-shuffle (list 1 2 3 4 5 6 7 8)) => (1 5 2 6 3 7 4 8)
((repeat riff-shuffle) (list 1 2 3 4 5 6 7 8)) => (1 3 5 7 2 4 6 8)
(riff-shuffle (riff-shuffle (riff-shuffle (list 1 2 3 4 5 6 7 8)))) => (1 2 3 4 5 6 7 8)
********************************************* lis.py: 0 out of 28 tests fail.
```

- [ ] **Step 3: Run the checks**

Run: `flutter test test/content/contract_test.dart`
Expected: PASS. A failure names the file and the broken rule (for example `norvig-lis.atom: a predict or run stop needs 2 to 3 hints`); fix the JSON, not the checks.

Run (network to `cdn.jsdelivr.net`): `dart run tool/verify_projects.dart`
Expected: `ok   content/projects/norvig-lis.json` and `1 project(s) checked, 0 failure(s)`. A run mismatch prints the expected and actual output as JSON strings; copy the actual output only after checking by eye that the driver really printed it.

Run: `flutter test && flutter analyze`
Expected: all pass (no test depends on this file); `No issues found!`

- [ ] **Step 4: Review the tour**

Dispatch a reviewer agent with the spec, the contract's "Projects" section, the fetched files from Step 1 and the JSON. It checks, and reports each problem with the stop id:
- every explanation, choice `why`, hint and answer is true of the code at the pinned commit (quote the line it relies on);
- predict questions have one clearly right answer, and each wrong choice's `why` says why it is tempting;
- hints go from a nudge to nearly the answer, and no explanation gives away a later stop's answer;
- plain words for a beginner, 2–4 sentences per explanation, no jargon left unexplained;
- the stop order reads as one story through the interpreter.

Fix what it finds and repeat Step 3.

- [ ] **Step 5: Check the web build against the real jsDelivr**

Run (sandbox disabled; local port binding allowed):

```bash
flutter build web --release
python3 -m http.server 8080 --directory build/web
```

Open `http://localhost:8080` in Chrome (or with the Chrome DevTools tools if connected), pick any language, open the Extra credit tab and the "A Lisp interpreter in 132 lines of Python" card. Expected: the file list shows `py/lis.py` (132 lines), `py/lispytest.py` (122 lines) and `py/tour_run.py` marked "Written for this tour"; the browser's network log shows two requests to `https://cdn.jsdelivr.net/gh/norvig/pytudes@276bb7246f1c96a281ab170ccf8d70f0d781c0bc/py/...` and none before the card was opened. Start the tour, answer stop 3, open Ask the teacher on stop 5 and see "Help left: 3 of 3", and on stop 8 press Reveal to see "Recorded run" and the 37 lines. Then turn the network off in DevTools, reload, open the project and see "Couldn't load this project. Check your connection." with Retry. Stop the server.

- [ ] **Step 6: Commit**

```bash
git add content/projects/norvig-lis.json
git commit -m "feat: Extra credit tour of Norvig's lis.py"
```

- [ ] **Step 7: STOP for the owner's review**

Stop here. Tell the owner the Python tour is ready to try (Step 5's steps), and wait for their review. Make the changes they ask for (repeat Steps 3–6 with a `fix:` commit), and do not start Task 15 until they approve this tour.

---

### Task 15: Project 2, TypeScript: `mitt`, with its driver

Start only after the owner has approved Task 14's tour; carry over anything they asked for (tone, length, stop mix).

**Files:**
- Create: `content/projects/developit-mitt.json`

**Interfaces:**
- Consumes: the "Projects" contract (Task 2), `tool/verify_projects.dart` (Task 13).
- Produces: the TypeScript tour.

Facts verified while writing this plan (re-check them in Step 1): developit/mitt at `6b41670516ed8e8b738612f60491995470aa63b3` ("added github template for PRs (#172)"); `LICENSE` starts `MIT License` and contains `Copyright (c) 2021 Jason Miller`; the library is one file, `src/index.ts`, 123 lines, no imports. Its tests import `chai` and `sinon` (npm packages), so they are not toured; the 15-line driver below, written for the tour, is the run. With the driver at the top level as `tour.ts`, CI writes `src/index.ts` beside it and runs the driver as `main.ts` with `npx --yes tsx`, so its `import mitt from './src/index'` resolves. Before using the SHA, check it is still the latest commit touching `src/index.ts` (`https://github.com/developit/mitt/commits/main/src/index.ts`); if a newer commit changed that file, ask the owner which to pin.

- [ ] **Step 1: Fetch the real files at the pinned commit**

```bash
mkdir -p "$TMPDIR/mitt/src" && cd "$TMPDIR/mitt"
BASE=https://cdn.jsdelivr.net/gh/developit/mitt@6b41670516ed8e8b738612f60491995470aa63b3
curl -fsS -o LICENSE "$BASE/LICENSE"
curl -fsS -o src/index.ts "$BASE/src/index.ts"
head -3 LICENSE && wc -l src/index.ts && cat -n src/index.ts
```

Expected: `MIT License`, a blank line, `Copyright (c) 2021 Jason Miller`; 123 lines.

- [ ] **Step 2: Write `content/projects/developit-mitt.json`**

| Field | Value |
|---|---|
| `schemaVersion` | `6` |
| `id` | `"developit-mitt"` |
| `title` | `"mitt: a whole event emitter in one small file"` |
| `summary` | one sentence, e.g. `"Jason Miller's mitt lets code subscribe to named events and fire them, in about 200 bytes once minified."` |
| `language` | `"typescript"` |
| `repo` | `"developit/mitt"` |
| `commit` | `"6b41670516ed8e8b738612f60491995470aa63b3"` |
| `licence` | `"MIT"` |
| `licenceFile` | `"LICENSE"` |
| `copyright` | `"Copyright (c) 2021 Jason Miller"` |
| `excerpt` | `"The library's one source file. Its own tests use npm packages, so a short file written for this tour runs it instead."` |
| `files` | `["src/index.ts"]` |
| `driver` | `{"path": "tour.ts", "source": <the 15 lines below, JSON-encoded, ending in a newline>}` |
| `tour` | the 8 stops below |

The driver (verified to print the recorded output below with tsx):

```ts
// Written for this tour: uses mitt the way its README shows.
import mitt from './src/index';

type Events = { greet: string; count: number };
const emitter = mitt<Events>();

const onGreet = (name: string) => console.log(`hello, ${name}`);
emitter.on('greet', onGreet);
emitter.on('*', (type, event) => console.log(`* saw ${String(type)}:`, event));

emitter.emit('greet', 'Ada');
emitter.emit('count', 3);
emitter.off('greet', onGreet);
emitter.emit('greet', 'Grace');
console.log('greet handlers left:', emitter.all.get('greet')?.length);
```

The stops (ids `developit-mitt.<slug>`; lines from the Step 1 listing):

| # | Slug | Kind | File | Lines | What it teaches |
|---|---|---|---|---|---|
| 1 | `types` | read | `src/index.ts` | 1–5 | an event name is a string or symbol; a handler takes one event and returns nothing (worked example below) |
| 2 | `handler-map` | read | `src/index.ts` | 17–21 | all handlers live in one `Map` from event name (or `'*'`) to a list |
| 3 | `emitter-interface` | read | `src/index.ts` | 23–39 | overloads: `on`/`off` take a named event or `'*'`; `emit` needs a payload unless it may be undefined |
| 4 | `factory` | read | `src/index.ts` | 46–58 | `mitt()` makes a new `Map` unless one is passed in, and returns the object |
| 5 | `on` | predict | `src/index.ts` | 66–73 | the first handler for a name creates its list; later ones are pushed |
| 6 | `off` | predict | `src/index.ts` | 82–91 | `indexOf(...) >>> 0` turns "not found" into a huge index, so `splice` removes nothing (worked example below) |
| 7 | `emit` | read | `src/index.ts` | 103–121 | named handlers first, then `'*'` handlers; `slice()` copies the list so a handler can remove itself safely |
| 8 | `run` | run | `tour.ts` | 1–15 | the recorded run (worked example below) |

`help` rules as in Task 14.

Worked example, a read stop:

```json
{
  "id": "developit-mitt.types",
  "kind": "read",
  "title": "What an event and a handler are",
  "file": "src/index.ts",
  "lines": [1, 5],
  "explanation": "An event's name is a string or a symbol. A handler is a function that takes one argument, the event's payload, and returns nothing. The <T = unknown> part lets each event say what type its payload has.",
  "help": {
    "sectionId": "developit-mitt.types",
    "hints": [],
    "walkthrough": [],
    "mistakes": [],
    "questions": [
      {"question": "Why allow a symbol as an event name?", "answer": "A symbol is unique, so two libraries can't clash by picking the same name."},
      {"question": "What does => void mean here?", "answer": "The handler's return value is ignored, so the type says it returns nothing."}
    ]
  }
}
```

Worked example, a predict stop (checked: `[g].splice(4294967295, 1)` removes nothing, while `splice(-1, 1)` would remove `g`):

```json
{
  "id": "developit-mitt.off",
  "kind": "predict",
  "title": "Removing a handler",
  "file": "src/index.ts",
  "lines": [82, 91],
  "explanation": "off looks up the list for the event. With a handler it removes that one function from the list; with no handler it empties the list. The >>> 0 after indexOf is the part worth slowing down for.",
  "question": {
    "prompt": "Only g is registered for 'greet'. What does off('greet', h) do, for a function h that was never added?",
    "choices": [
      {"id": "a", "text": "Nothing: g stays registered", "why": "Right: indexOf returns -1, and -1 >>> 0 is 4294967295, far past the end of the list, so splice removes nothing."},
      {"id": "b", "text": "It removes g", "why": "That is what splice(-1, 1) would do, because -1 counts from the end. The >>> 0 is there to stop exactly that."},
      {"id": "c", "text": "It empties the list", "why": "Only a call with no handler empties the list; here a handler is given."},
      {"id": "d", "text": "It throws an error", "why": "splice with a start past the end is allowed in JavaScript; it just removes nothing."}
    ],
    "correctChoiceId": "a"
  },
  "help": {
    "sectionId": "developit-mitt.off",
    "hints": [
      "What does indexOf return for a function that isn't in the list?",
      "indexOf gives -1. Now work out what -1 >>> 0 is: >>> treats the number as unsigned.",
      "-1 >>> 0 is 4294967295, and splice at an index past the end of the list removes nothing."
    ],
    "walkthrough": [],
    "mistakes": [
      {"mistake": "Reading >>> as a typo for >>.", "why": ">>> is JavaScript's unsigned right shift; shifting by 0 just reinterprets the number as unsigned."}
    ],
    "questions": [
      {"question": "Why not write if (index !== -1) instead?", "answer": "That would work too and is clearer; mitt uses >>> 0 because it is shorter, and small size is the library's point."},
      {"question": "What does off('greet') with no handler do?", "answer": "It sets the list for 'greet' to an empty one, removing every handler for that event."}
    ]
  }
}
```

Worked example, the run stop:

```json
{
  "id": "developit-mitt.run",
  "kind": "run",
  "title": "Firing some events",
  "file": "tour.ts",
  "lines": [1, 15],
  "explanation": "This file was written for the tour. It registers a handler for greet and a wildcard handler, fires two events, removes the greet handler and fires greet once more.",
  "run": {
    "prompt": "What does tour.ts print, line by line?",
    "files": ["src/index.ts", "tour.ts"],
    "expectedOutput": "hello, Ada\n* saw greet: Ada\n* saw count: 3\n* saw greet: Grace\ngreet handlers left: 0\n"
  },
  "help": {
    "sectionId": "developit-mitt.run",
    "hints": [
      "emit calls the handlers for its event first, then the '*' handlers.",
      "After off('greet', onGreet) only the '*' handler is left to hear greet.",
      "Count the lines: two for the first greet, one for count, one for the last greet, then the handler count."
    ],
    "walkthrough": [],
    "mistakes": [],
    "questions": [
      {"question": "Why does the wildcard handler get the event's name?", "answer": "It listens to every event, so emit passes the type first to say which one fired."},
      {"question": "Why is the count 0 and not undefined?", "answer": "off removed onGreet from the list but kept the list, so its length is 0."}
    ]
  }
}
```

The recorded output (verified at the pinned commit):

```text
hello, Ada
* saw greet: Ada
* saw count: 3
* saw greet: Grace
greet handlers left: 0
```

- [ ] **Step 3: Run the checks**

Run: `flutter test test/content/contract_test.dart && dart run tool/verify_projects.dart && flutter test && flutter analyze`
Expected: the contract test passes; `2 project(s) checked, 0 failure(s)`; all tests pass; `No issues found!` The TypeScript run needs Node 22 and network access to the npm registry for `npx --yes tsx` (as the lesson snippets do).

- [ ] **Step 4: Review the tour**

As Task 14 Step 4, plus: the driver is described as written for the tour wherever it appears, and nothing claims the driver is part of mitt.

- [ ] **Step 5: Commit**

```bash
git add content/projects/developit-mitt.json
git commit -m "feat: Extra credit tour of mitt, with a driver written for the tour"
```

---

### Task 16: Project 3, SQL: three `sql-mini-challenges`

**Files:**
- Create: `content/projects/sql-mini-challenges.json`

**Interfaces:**
- Consumes: the "Projects" contract (Task 2), `tool/verify_projects.dart` (Task 13).
- Produces: the SQL tour.

Facts verified while writing this plan (re-check them in Step 1): Bmowville/sql-mini-challenges at `93bde820e8bbbd9e3602ed5365ebcd113b5f5d29`; `LICENSE` starts `MIT License` and contains `Copyright (c) 2026 Bryan Mowrey`. Challenges `001_passenger_survival`, `002_top_customers` and `003_customer_retention` each have `schema.sql` and `solution.sql` (21 + 11, 20 + 23, 30 + 31 lines: 136 in all, 6 paths, no driver). Each run stop runs one challenge: its `schema.sql` then its `solution.sql`, joined and fed to `sqlite3 -batch -bail :memory:`, which prints `|` between columns and no header. The outputs below were recorded that way. The repo's `expected.json` files format numbers differently (`300.00`); the tour records what `sqlite3` prints, and never shows `expected.json`.

- [ ] **Step 1: Fetch the real files at the pinned commit**

```bash
mkdir -p "$TMPDIR/sqlc" && cd "$TMPDIR/sqlc"
BASE=https://cdn.jsdelivr.net/gh/Bmowville/sql-mini-challenges@93bde820e8bbbd9e3602ed5365ebcd113b5f5d29
curl -fsS -o LICENSE "$BASE/LICENSE"
for c in 001_passenger_survival 002_top_customers 003_customer_retention; do
  mkdir -p "challenges/$c"
  for f in schema.sql solution.sql; do
    curl -fsS -o "challenges/$c/$f" "$BASE/challenges/$c/$f"
  done
  echo "== $c"; cat -n "challenges/$c/schema.sql" "challenges/$c/solution.sql"
  (cat "challenges/$c/schema.sql"; printf '\n'; cat "challenges/$c/solution.sql") | sqlite3 -batch -bail :memory:
done
head -3 LICENSE
```

Expected: each challenge prints its listing and then exactly the output recorded below.

- [ ] **Step 2: Write `content/projects/sql-mini-challenges.json`**

| Field | Value |
|---|---|
| `schemaVersion` | `6` |
| `id` | `"sql-mini-challenges"` |
| `title` | `"Three SQL mini challenges"` |
| `summary` | one sentence, e.g. `"Small, real analytics queries: grouping passengers, ranking customers and spotting repeat buyers."` |
| `language` | `"sql"` |
| `repo` | `"Bmowville/sql-mini-challenges"` |
| `commit` | `"93bde820e8bbbd9e3602ed5365ebcd113b5f5d29"` |
| `licence` | `"MIT"` |
| `licenceFile` | `"LICENSE"` |
| `copyright` | `"Copyright (c) 2026 Bryan Mowrey"` |
| `excerpt` | `"Three of the repo's 40 challenge folders, each with its own table and one query."` |
| `files` | the six paths `challenges/001_passenger_survival/schema.sql`, `.../solution.sql`, then 002's two, then 003's two |
| `driver` | absent |
| `tour` | the 9 stops below |

The stops (ids `sql-mini-challenges.<slug>`; lines from the Step 1 listings; `C1`, `C2`, `C3` stand for the three challenge folders):

| # | Slug | Kind | File | Lines | What it teaches |
|---|---|---|---|---|---|
| 1 | `passengers-table` | read | `C1/schema.sql` | 5–11 | a table's columns and types; comments mark allowed values (worked example below) |
| 2 | `passengers-rows` | read | `C1/schema.sql` | 13–21 | one `INSERT` with many rows of literal values |
| 3 | `survival-groups` | predict | `C1/solution.sql` | 3–11 | `GROUP BY sex, passenger_class` makes one row per pair that exists: 6 rows |
| 4 | `survival-run` | run | `C1/solution.sql` | 3–11 | the recorded run (worked example below) |
| 5 | `orders-table` | read | `C2/schema.sql` | the `CREATE TABLE` | one row per order, several per customer |
| 6 | `top-customers` | predict | `C2/solution.sql` | 10–16 | `DENSE_RANK() OVER (ORDER BY ... DESC)` ranks totals, and `WHERE spend_rank <= 3` keeps three rows (no ties here) |
| 7 | `top-customers-run` | run | `C2/solution.sql` | 3–23 | recorded output below |
| 8 | `retention-lag` | read | `C3/solution.sql` | the `LAG(...) OVER (...)` part | `LAG` looks at the previous row of the same customer |
| 9 | `retention-run` | run | `C3/solution.sql` | the whole query | recorded output below |

Each run stop's `files` is its challenge's `["challenges/<C>/schema.sql", "challenges/<C>/solution.sql"]`. `help` rules as in Task 14.

Worked example, a read stop:

```json
{
  "id": "sql-mini-challenges.passengers-table",
  "kind": "read",
  "title": "The passengers table",
  "file": "challenges/001_passenger_survival/schema.sql",
  "lines": [5, 11],
  "explanation": "Each passenger is one row with five columns. passenger_class holds 1, 2 or 3, and survived holds 0 or 1, as the comments say. age is REAL, a number that may have a fraction.",
  "help": {
    "sectionId": "sql-mini-challenges.passengers-table",
    "hints": [],
    "walkthrough": [],
    "mistakes": [],
    "questions": [
      {"question": "Why store survived as 0 or 1 instead of yes or no?", "answer": "Numbers can be averaged: the average of the 0s and 1s in a group is the share who survived."},
      {"question": "What does NOT NULL do?", "answer": "It refuses a row with no value in that column; age has no NOT NULL, so it may be missing."}
    ]
  }
}
```

Worked example, a predict stop:

```json
{
  "id": "sql-mini-challenges.survival-groups",
  "kind": "predict",
  "title": "One row per group",
  "file": "challenges/001_passenger_survival/solution.sql",
  "lines": [3, 11],
  "explanation": "GROUP BY puts together every passenger with the same sex and class, and each aggregate (COUNT, AVG) is worked out once per group.",
  "question": {
    "prompt": "The table has 8 passengers: women in classes 1, 1, 2 and 3, men in classes 1, 2, 3 and 3. How many rows does the query print?",
    "choices": [
      {"id": "a", "text": "2", "why": "That would be GROUP BY sex alone. Grouping by class too splits each sex into its classes."},
      {"id": "b", "text": "6", "why": "Right: there is one row for each sex and class pair that has passengers, and every one of the 6 pairs has at least one."},
      {"id": "c", "text": "8", "why": "That is one row per passenger. GROUP BY merges the passengers who share a sex and class."},
      {"id": "d", "text": "3", "why": "That would be GROUP BY passenger_class alone, with both sexes mixed in each row."}
    ],
    "correctChoiceId": "b"
  },
  "help": {
    "sectionId": "sql-mini-challenges.survival-groups",
    "hints": [
      "GROUP BY has two columns, so a group is a pair: a sex and a class.",
      "List the pairs the passengers make and cross out repeats.",
      "Women make (female, 1), (female, 2) and (female, 3); men make three pairs too."
    ],
    "walkthrough": [],
    "mistakes": [
      {"mistake": "Counting rows before grouping.", "why": "The query prints one row per group, not per passenger."}
    ],
    "questions": [
      {"question": "Why is ORDER BY needed?", "answer": "Without it SQL may return groups in any order; ORDER BY makes the output the same every time."},
      {"question": "Can I select a column that isn't grouped?", "answer": "Only inside an aggregate like COUNT or AVG; otherwise each group would have several values to choose from."}
    ]
  }
}
```

Worked example, a run stop:

```json
{
  "id": "sql-mini-challenges.survival-run",
  "kind": "run",
  "title": "Survival by sex and class",
  "file": "challenges/001_passenger_survival/solution.sql",
  "lines": [3, 11],
  "explanation": "The schema file creates and fills the table, then the query runs. sqlite3 prints one line per row with | between the columns and no header row.",
  "run": {
    "prompt": "What does the first line say? Try the whole output: sex, class, count, average age and survival rate.",
    "files": [
      "challenges/001_passenger_survival/schema.sql",
      "challenges/001_passenger_survival/solution.sql"
    ],
    "expectedOutput": "female|1|2|32.0|100.0\nfemale|2|1|28.0|100.0\nfemale|3|1|20.0|100.0\nmale|1|1|42.0|0.0\nmale|2|1|30.0|0.0\nmale|3|2|26.0|0.0\n"
  },
  "help": {
    "sectionId": "sql-mini-challenges.survival-run",
    "hints": [
      "ORDER BY sex, passenger_class puts female first, then class 1, 2, 3.",
      "The two first-class women are 29 and 35, so their average age is 32.",
      "All four women survived and no man did, so the last column is 100.0 or 0.0."
    ],
    "walkthrough": [],
    "mistakes": [],
    "questions": [
      {"question": "Why 32.0 and not 32 or 32.00?", "answer": "ROUND returns a REAL, and sqlite3 prints a REAL with at least one decimal but no trailing zeros."},
      {"question": "Why 100.0 * AVG(survived)?", "answer": "AVG of 0s and 1s is a fraction between 0 and 1; times 100.0 makes it a percentage."}
    ]
  }
}
```

The other recorded outputs (verified at the pinned commit):

`top-customers-run`:

```text
C004|300.0|1
C002|135.0|2
C001|99.75|3
```

`retention-run`:

```text
101|2024-01|2024-02
103|2024-02|2024-03
103|2024-03|2024-04
104|2024-01|2024-02
```

- [ ] **Step 3: Run the checks**

Run: `flutter test test/content/contract_test.dart && dart run tool/verify_projects.dart && flutter test && flutter analyze`
Expected: the contract test passes; `3 project(s) checked, 0 failure(s)`; all tests pass; `No issues found!`

- [ ] **Step 4: Review the tour**

As Task 14 Step 4, plus: every claim about a table's rows matches that challenge's `INSERT`, and the tour never mentions `expected.json`.

- [ ] **Step 5: Commit**

```bash
git add content/projects/sql-mini-challenges.json
git commit -m "feat: Extra credit tour of three SQL mini challenges"
```

- [ ] **Step 6: Check all three in the web build**

Repeat Task 14 Step 5 for the TypeScript and SQL projects: each card opens, its files load from jsDelivr at its pinned SHA (the SQL one fetches six files), the mitt driver shows "Written for this tour", and each run stop reveals its recorded run. With Python chosen as the language on the home page the Python card is first; with SQL chosen, the SQL card is.

---

## Decisions this plan takes where the spec leaves room

- **The run entry point is per run stop**, not per project: `run.files` in run order, the last one the entry. The SQL project needs one run per challenge (two of them both create an `orders` table), and this is the `{files, entry}` D2 will need.
- **Multi-file runs through the single-source runners** (`Runner(dir, source)`): SQL files are joined in order with a newline and fed to `sqlite3` on stdin; for Python and TypeScript the other run files are written into the run folder at their paths relative to the entry's folder, and the entry runs as `main.py` / `main.ts` there (`tsx` compiles the files together with the driver). So every run file must be in the entry's folder or below it.
- **The Python project also has a driver.** `lispytest.py`'s main block imports `lispy.py`, which isn't toured (and would break the 400-line limit), so running it directly fails. A 10-line driver runs only the lis.py tests: 37 lines of output, all of it recorded (not the ~80 lines of the combined run).
- **mitt's file is `src/index.ts`** at the pinned commit; the driver is `tour.ts` at the top level so `./src/index` resolves.
- **"Under 8 files, about 400 lines"** is enforced as at most 7 paths counting the driver and at most 400 lines in all, driver included.
- **Stop help is exactly the lesson SectionHelp shape** with `sectionId` equal to the stop id and an empty `walkthrough` (the tour is the walkthrough); predict and run stops need 2–3 hints, read stops 0–3.
- **Each tour has at least one predict and one run stop**, so every tour scores.
- **"Scrolled into view"** is a code window: the stop's lines plus up to 3 lines either side, numbered as in the file, with "Whole file" opening the viewer. It needs no scroll-offset arithmetic that text scaling would break.
- **Help on read stops is free** (they have nothing to answer); with a limited gate the first hint is not shown for free, because a hint revealed is a use.
- **The first pick on a predict stop is final**; skipping is pressing Next without answering (0 points), and Next is never disabled.
- **`TourScore` is `lib/domain/models/tour_score.dart`**: `pointsFor`, `maxScoreFor` and `StopAnswer`, rather than a class.
- **`buildTourGrounding` takes a `TourAskContext`** (project, stop, the stop's file text, and whether it is answered), the spec's three inputs plus the spoiler flag, like `buildGrounding(AskContext)`. It keeps the `Beyond this lesson:` marker because `parseAnswer` looks for it.
- **`AskViewModel` gains `forTour`** instead of a second chat view model; lesson callers are unchanged.
- **The SQL tour records what `sqlite3` prints** (`300.0`), not the repo's `expected.json` formatting (`300.00`).
- **Licence check in CI**: the licence file's first line must be the SPDX licence's standard heading and the file must contain the `copyright` line exactly.
- **`verify_projects` runs in the existing `snippets` CI job**, which already has Python 3.12, Node 22 and sqlite3.
- **The budget never waits more than one refill after the clock is set back.**
