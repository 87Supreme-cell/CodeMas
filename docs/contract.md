# Data contract

The app's three data models. Content files in `content/` must match these
shapes exactly; `test/content/contract_test.dart` enforces it.

**Do not add, remove, or rename a field without the project owner's approval.**
Bump `schemaVersion` when a change is approved.

## Lesson

File: `content/lessons/<id>.json`

| Field | Type | Rules |
|---|---|---|
| `schemaVersion` | int | Currently `1` |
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
| `language` | `"dart"` \| `"python"` \| `"swift"` \| `"java"` \| `"rust"` \| `"typescript"` \| `"sql"` | |
| `variant` | `"bad"` \| `"good"` | |
| `source` | string | the exact program; CI runs it when `expectedOutput` is set |
| `expectedOutput` | string? | exact stdout; `null` for fragments that can't run alone |
| `explanation` | string | why this code is bad or good |

## Quiz

File: `content/quizzes/<id>.json`

| Field | Type | Rules |
|---|---|---|
| `schemaVersion` | int | Currently `1` |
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

### Choice

| Field | Type | Rules |
|---|---|---|
| `id` | string | non-empty |
| `text` | string | non-empty |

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
