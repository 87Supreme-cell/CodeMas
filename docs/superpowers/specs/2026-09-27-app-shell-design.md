# App shell: home, language picker, tabs, resources and settings

Status: approved design, 2026-09-27
Scope: Part A of four. Parts B (more languages and library content),
C (AI teacher) and D (extra credit) get their own designs.

## Goal

Turn the app from three screens (lesson list, lesson, quiz) into a
navigable app. A learner picks a language, sees what that language is for,
and moves between Learn, Library, Teacher, Extra credit and Resources, with
settings in one place and a way to resume where they left off.

## Decisions

| Question | Decision |
|---|---|
| How does picking a language change lessons? | Focus and compare: keep cross-language lessons, show the chosen language first, fold the others under "See it in other languages" |
| Languages offered | Python, Rust, TypeScript, Java, Swift, Dart, C#, SQL, HTML, JSON (ten) |
| What is the Library? | In-app guides per language (cheat sheet, idioms, reading keys), readable offline and citable by the teacher |
| Navigation | Five tabs (Learn, Library, Teacher, Extra credit, Resources) plus a gear for Settings |
| Returning visits | Always open on the home page; show a Resume card when there is something to resume |
| AI provider sign-in | API key for OpenAI, Anthropic and Google, stored on the device only; "Sign in with Google" for Gemini as a later addition. Built in Part C, not here |

HTML and JSON can't print output, so they will get their own lesson style
in Part B ("predict what this page shows", "find the mistake"). Cross-language
lessons won't include them.

## Screens and flow

### Home (language picker)

- Shown on every launch and from the language chip in the top bar.
- A Resume card at the top when a resume point exists: lesson title,
  language and "section N of M". Tapping it opens that section.
- A grid of ten language cards: name, one-line tagline, and either the
  number of lessons that include the language or "Lessons coming soon".
- Tapping a card opens the confirmation page.

### Language confirmation ("Python at a glance")

- **Typically used for**: 3 to 5 uses.
- **Pros** and **Cons**: 3 to 4 of each, in plain language.
- **Official home**: the language's main official site.
- **Start learning Python** saves the choice and opens the Learn tab.
  **Pick another** goes back to the home page.

### Tabs

The tab bar is at the bottom below 840 px wide, and a side rail from 840 px up.

| Tab | Part A content |
|---|---|
| Learn | Lesson list filtered to lessons that include the chosen language. Lessons and quizzes open inside the tab |
| Library | Guides for the chosen language; one starter guide for each of Python, Dart, Swift, Java, Rust and TypeScript |
| Teacher | A "coming next" page describing the teacher (Part C) |
| Extra credit | A "coming next" page describing OSS projects and the sandbox (Part D) |
| Resources | Official site, organisation and docs links for every language, chosen language first; links open in the browser |

Inside a lesson, code sections in the chosen language come first. Code
in other languages is folded under "See it in other languages". Bad
versions always show, whatever their language, because the contrast is
the point of the lesson.

### Settings (gear, top right)

This replaces the palette button in the top bar.

- Theme picker (the existing four themes).
- Change language (opens the home page).
- Reset progress, with a confirmation dialog. It clears lesson progress
  and the resume point, but not the theme or the chosen language.
- Part C adds an AI provider section here.

## Data and contract changes (schemaVersion 3)

Approved by the project owner on 2026-09-27. `docs/contract.md` is updated in
the same change.

### Language profile: `content/languages/<id>.json`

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

### Library guide: `content/library/<languageId>/<id>.json`

| Field | Type | Rules |
|---|---|---|
| `schemaVersion` | int | `3` |
| `id` | string | kebab-case, equals the file name, unique across guides |
| `languageId` | string | matches a language profile and the folder name |
| `title` | string | non-empty |
| `summary` | string | non-empty, one sentence |
| `sections` | Section[] | at least one; the same Section shape as lessons, ids `<guideId>.<slug>` |

### CodeExample

`language` gains `csharp`, `html` and `json`. Lessons and quizzes that
don't use these stay valid at schemaVersion 1 or 2.

### Stored on the device

| Key | Shape |
|---|---|
| chosen language | a language id, or absent before the first choice |
| resume point | `lessonId`, `sectionId`, `updatedAt` (ISO-8601 UTC) |

### Contract test additions

- Every language used in a lesson has a language profile.
- Every profile has an `official-site` link, and every URL uses https.
- Guide ids and guide section ids are unique, and every guide's
  `languageId` matches its folder.

Link reachability is checked by `tool/check_links.dart`, run by hand, not
in CI. An outside site being briefly down shouldn't fail the build.

## Architecture

This follows the existing layers, enforced by `test/architecture/layering_test.dart`.

| Layer | New or changed |
|---|---|
| `domain/models` | `LanguageProfile`, `LanguageLink`, `LibraryGuide`, `ResumePoint` |
| `data/services` | `ContentService.loadLanguages()`, `ContentService.loadGuides(languageId)`; new `SessionService` (chosen language and resume point in shared_preferences) |
| `data/repositories` | `LanguageRepository`, `LibraryRepository`, `SessionRepository`, each an interface plus a local implementation |
| `ui` | `home/`, `language_profile/`, `shell/`, `library/`, `resources/`, `settings/`, `coming_next/`; changes to `lesson_list/` (filter) and `lesson/` (ordering, folding, resume) |
| `routing` | `StatefulShellRoute.indexedStack` with five branches |

Routes:

```
/                         home
/language/:id             confirmation
/learn                    lesson list        (tab)
/learn/lesson/:id         lesson
/learn/lesson/:id/quiz    quiz
/library                  guide list         (tab)
/library/:guideId         guide
/teacher                  coming next        (tab)
/extra-credit             coming next        (tab)
/resources                links              (tab)
/settings                 settings
```

Visiting `/learn` before a language is chosen sends you to `/`.

New dependency: `url_launcher`, used behind a small `LinkLauncher`
interface so tests can use a fake.

## Error handling

- A missing or malformed content file shows the existing load-error view
  with a retry, never a crash. `ContentService` keeps returning `Result`.
- A link that fails to open shows a message with the URL so it can be copied.
- A resume point for a lesson or section that no longer exists is dropped
  quietly and the Resume card is hidden.
- A chosen language with no profile, for example after content changes,
  is cleared and the home page shows.

## Testing

Test-first, as in the rest of the project.

- Unit: model `fromJson` validation, `SessionService` round trips and
  corrupt data, `ContentService` loading languages and guides.
- View model: home (resume card present and absent), language profile,
  filtered lesson list, lesson ordering and folding, settings reset.
- Flow (widget tests):
  - first launch → pick Python → confirm → Learn shows only Python lessons
  - open a section, relaunch → Resume opens the same section
  - Settings → Reset progress → Resume card gone
  - Resources → tap a link → the fake launcher received the right URL
  - narrow and wide layouts show a bottom bar and a rail respectively
- Contract: the additions above.
- Architecture: the layering test stays green with the new folders.
- README: new screenshots of home, confirmation and the tab shell in all
  four themes.

## Out of scope for Part A

- AI provider settings, key storage and the teacher (Part C).
- OSS projects and the sandbox (Part D).
- Lessons for C#, SQL, HTML and JSON, the HTML and JSON lesson styles, and
  library guides beyond one starter guide per existing language (Part B).
