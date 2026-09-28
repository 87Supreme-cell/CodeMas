# Data contract

The app's data models. Content files in `content/` must match these
shapes exactly; `test/content/contract_test.dart` enforces it.

**Do not add, remove, or rename a field without the project owner's approval.**
Bump `schemaVersion` when a change is approved.

## Versions

The app reads `schemaVersion` 1 to 3.

| Version | Change |
|---|---|
| 1 | Original lesson and quiz shapes |
| 2 | Adds optional `realWorld` to CodeExample and Question (approved 2026-09-27) |
| 3 | Adds language profiles, library guides and the csharp, html and json code languages (approved 2026-09-27) |

## Lesson

File: `content/lessons/<id>.json`

| Field | Type | Rules |
|---|---|---|
| `schemaVersion` | int | `1` or `2`; `2` if any `realWorld` is used |
| `id` | string | kebab-case, unique, equals the file name |
| `order` | int | ≥ 1, unique across lessons; sets list order |
| `title` | string | non-empty |
| `summary` | string | non-empty, one sentence |
| `sections` | Section[] | at least one |
| `quizId` | string | must match an existing quiz's `id` |

### Section

| Field | Type | Rules |
|---|---|---|
| `id` | string | `<lessonId>.<slug>`, unique across all content; the AI teacher cites this |
| `kind` | `"text"` \| `"checklist"` \| `"code"` | |
| `title` | string | non-empty |
| `body` | string | plain text; paragraphs separated by a blank line |
| `items` | string[] | required and non-empty when `kind` is `checklist`; absent otherwise |
| `code` | CodeExample | required when `kind` is `code`; absent otherwise |

### CodeExample

| Field | Type | Rules |
|---|---|---|
| `language` | `"dart"` \| `"python"` \| `"swift"` \| `"java"` \| `"rust"` \| `"typescript"` \| `"sql"` \| `"csharp"` \| `"html"` \| `"json"` | csharp, html and json need schemaVersion ≥ 3 |
| `variant` | `"bad"` \| `"good"` | |
| `source` | string | the exact program; CI runs it when `expectedOutput` is set |
| `expectedOutput` | string? | exact stdout; `null` for fragments that can't run alone |
| `explanation` | string | why this code is bad or good |
| `realWorld` | RealWorld? | optional, schemaVersion ≥ 2; shown after the reveal |

### RealWorld

The idea in use in a real product or process. Written as a typical
scenario, never as a claim about a specific real incident.

| Field | Type | Rules |
|---|---|---|
| `setting` | string | non-empty; a short place or product, e.g. "Food delivery app" |
| `scenario` | string | non-empty; one or two sentences on what happens there |
| `takeaway` | string | non-empty; the one thing to remember |

## Quiz

File: `content/quizzes/<id>.json`

| Field | Type | Rules |
|---|---|---|
| `schemaVersion` | int | `1` or `2`; `2` if any `realWorld` is used |
| `id` | string | unique, equals the file name |
| `lessonId` | string | must match an existing lesson's `id` |
| `questions` | Question[] | at least one |

### Question

| Field | Type | Rules |
|---|---|---|
| `id` | string | unique within the quiz |
| `prompt` | string | non-empty |
| `choices` | Choice[] | 2 to 5 entries, unique `id`s |
| `correctChoiceId` | string | must match one choice's `id` |
| `explanation` | string | shown after answering, right or wrong |
| `realWorld` | RealWorld? | optional, schemaVersion ≥ 2; shown with the explanation |

### Choice

| Field | Type | Rules |
|---|---|---|
| `id` | string | non-empty |
| `text` | string | non-empty |

## Language profile

File: `content/languages/<id>.json`

| Field | Type | Rules |
|---|---|---|
| `schemaVersion` | int | `3` |
| `id` | string | one of the CodeExample language ids; equals the file name |
| `name` | string | display name, e.g. "C#" |
| `tagline` | string | non-empty, one line |
| `usedFor` | string[] | 3 to 5 entries |
| `pros` | string[] | 3 to 4 entries |
| `cons` | string[] | 3 to 4 entries |
| `links` | Link[] | at least one with `kind` `official-site` |

Link: `label` (non-empty), `url` (must start with `https://`), `kind`
(`official-site` \| `organization` \| `docs`).

## Library guide

File: `content/library/<languageId>/<id>.json`

| Field | Type | Rules |
|---|---|---|
| `schemaVersion` | int | `3` |
| `id` | string | kebab-case, equals the file name, unique across guides |
| `languageId` | string | matches a language profile and the folder name |
| `title` | string | non-empty |
| `summary` | string | non-empty, one sentence |
| `sections` | Section[] | at least one; the same Section shape as lessons, ids `<guideId>.<slug>` |

Each `content/library/<languageId>/` folder must be listed under `assets`
in `pubspec.yaml`, because Flutter asset folders aren't recursive.

## Progress

Stored on the device only (never in `content/`), one record per lesson.

| Field | Type | Rules |
|---|---|---|
| `lessonId` | string | matches a lesson `id` |
| `sectionsViewed` | string[] | section `id`s, no duplicates |
| `quizBestScore` | int? | correct answers in the best attempt; `null` before any attempt |
| `quizAttempts` | int | ≥ 0 |
| `completedAt` | DateTime? | ISO-8601 UTC; set the first time every section is viewed and the quiz is passed |

A quiz is passed when `quizBestScore` ≥ 80% of the question count, rounded up.

## Session

Stored on the device only: the chosen language (a language id) and the
recent lessons, a list of up to five resume points, newest first, one per
lesson (`lessonId`, `sectionId`, `updatedAt` as ISO-8601 UTC). The first one
is where the Continue card resumes. A single resume point saved by an older
build is read as a one-entry list until the next save replaces it.
