# CodeMas

[![CI](https://github.com/87Supreme-cell/CodeMas/actions/workflows/ci.yml/badge.svg)](https://github.com/87Supreme-cell/CodeMas/actions/workflows/ci.yml)

CodeMas is a Flutter study app that teaches you to read code by showing one
small task written well and badly across several languages. Learners predict
what a snippet prints, reveal the real output, see where the idea shows up in
a real product, and check themselves with a short quiz. Everything runs
offline.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/lesson-classroom.png" width="200" alt="Lesson screen in the Classroom theme"><br><b>Classroom</b></td>
    <td align="center"><img src="docs/screenshots/lesson-cyberpunk.png" width="200" alt="Lesson screen in the Cyberpunk theme"><br><b>Cyberpunk</b></td>
    <td align="center"><img src="docs/screenshots/lesson-deep-focus.png" width="200" alt="Lesson screen in the Deep Focus theme"><br><b>Deep Focus</b></td>
    <td align="center"><img src="docs/screenshots/lesson-sage-studio.png" width="200" alt="Lesson screen in the Sage Studio theme"><br><b>Sage Studio</b></td>
  </tr>
</table>

## Features

- **Predict, then reveal.** Each code example asks what it will print before
  showing the real output. Every output is verified in CI, so the app never
  shows a wrong answer.
- **Bad and good versions side by side.** Each lesson is one task shown
  across several languages (Python, Dart, Swift, Java, Rust, TypeScript and
  C#, plus SQL where the idea fits: lessons 1, 2 and 6):
  1. The value might be missing
  2. Names that explain themselves
  3. One function, one job
  4. Fail loudly, with a reason
  5. Flat, not nested
  6. Check what comes in (trusting input is the gap AI-written code most
     often leaves)
- **Find the mistake.** HTML and JSON get their own track. Each round
  shows a short snippet with one planted mistake: tap the line you think
  is wrong, then see why, who checked it (the W3C HTML validator, Python's
  JSON parser, or a reviewer for readability mistakes) and the fixed
  version with its changed lines marked.
- **In the real world.** After a reveal or an answer, a short card shows the
  idea in a real product or process, which makes it easier to remember.
- **A landing page to start from.** A short splash, then a page that says
  what the app does, with a Continue card and shortcuts to Recent lessons,
  Progress, Resources and Settings above the language list.
- **Pick your language.** The landing page lists ten languages. Each one
  opens a short profile (what it's typically used for, its pros and cons, and
  its official home) before you start.
- **Five tabs, plus Home.** Learn (lessons focused on your language, with
  the others folded away), Library (reading keys for each language),
  Teacher (help and tutor sessions), Extra credit (guided tours of real
  open-source projects) and Resources (official sites and organisations).
  Home, first in the tab bar, goes back to the landing page.
- **A teacher that works offline.** "Ask the teacher" on a lesson section
  gives hints, a line-by-line walkthrough, common mistakes and answers to
  the questions learners ask. After a wrong quiz answer it says why that
  choice was tempting and which part to reread. The Teacher tab talks you
  through a lesson with check-in questions and marks the sessions you've
  finished. It all comes from notes
  written for each lesson (`content/teacher/`, see
  `docs/teacher-notes-guide.md`).
- **An AI teacher, if you want one.** In Ask the teacher, type your own
  question about a section. The answer comes from the lesson and its
  teacher notes, links to the sections it used, and marks anything beyond
  the lesson. Use a paid key (Anthropic, OpenAI), a free tier (Gemini,
  OpenRouter, Groq), or a model on your own computer (Ollama, LM Studio,
  or a GGUF model from Hugging Face). Keys stay in your browser. See
  [docs/ai-teacher-setup.md](docs/ai-teacher-setup.md).
- **Extra credit: tours of real projects.** Guided tours of three small,
  real open-source projects: Norvig's lis.py (Python), mitt (TypeScript) and
  three SQL mini challenges. The code is fetched from jsDelivr at a pinned
  commit, with its licence shown. Each tour stops on a few lines at a time:
  read, predict what it does, or say what it prints, then compare with the
  output CI recorded. The teacher helps on every stop, and your best score
  is kept.
- **CODEy and the finish line.** CODEy, a small robot drawn in code, sits
  with the teacher (Ask the teacher and tutor sessions) and cheers your
  wins: a small win gets a toast, a finished lesson, tour or badge gets a
  full celebration. The finish line is every lesson in your language passed
  at 80% or more, plus every Extra credit tour at half its points or more.
  A progress bar on the landing and Progress pages counts the steps, five
  badges mark the way, and reaching it opens a certificate. "Get CodeMas AI"
  appears on it only once a premium link is set in `content/app.json`.
  Celebrations can be switched off in Settings, and CODEy holds still when
  reduced motion is on.
- **Resume and recent lessons.** The Continue card picks up exactly where you
  left off, and the Recent page lists the last five lessons you opened.
- **Progress.** Lessons done, sections read and your quiz average, for your
  language or all of them, plus the tutor sessions you've finished, the
  steps to the finish line and your badges.
- **Settings.** Theme, language, celebrations on or off, and progress reset,
  from the landing page or the gear icon.
- **Four switchable themes** with translucent glass panels, chosen from Settings
  and remembered between launches. Code always sits on a solid, high-contrast
  background, and every theme is tested for WCAG AA contrast.
- **Quizzes** with explanations for every answer and progress saved on the
  device.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/real-world-card.png" width="240" alt="An explanation followed by an In the real world card"><br>Real-world card after a reveal</td>
    <td align="center"><img src="docs/screenshots/quiz-answered.png" width="240" alt="An answered quiz question with its real-world example"><br>Answered quiz question</td>
    <td align="center"><img src="docs/screenshots/theme-picker.png" width="240" alt="The Settings screen with the theme picker"><br>Settings and themes</td>
  </tr>
</table>

### Landing page, profile and Learn tab

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/home-classroom.png" width="200" alt="Landing page in the Classroom theme"><br><b>Classroom</b></td>
    <td align="center"><img src="docs/screenshots/home-cyberpunk.png" width="200" alt="Landing page in the Cyberpunk theme"><br><b>Cyberpunk</b></td>
    <td align="center"><img src="docs/screenshots/home-deep-focus.png" width="200" alt="Landing page in the Deep Focus theme"><br><b>Deep Focus</b></td>
    <td align="center"><img src="docs/screenshots/home-sage-studio.png" width="200" alt="Landing page in the Sage Studio theme"><br><b>Sage Studio</b></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/profile-classroom.png" width="200" alt="Python profile screen in the Classroom theme"></td>
    <td align="center"><img src="docs/screenshots/profile-cyberpunk.png" width="200" alt="Python profile screen in the Cyberpunk theme"></td>
    <td align="center"><img src="docs/screenshots/profile-deep-focus.png" width="200" alt="Python profile screen in the Deep Focus theme"></td>
    <td align="center"><img src="docs/screenshots/profile-sage-studio.png" width="200" alt="Python profile screen in the Sage Studio theme"></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/learn-classroom.png" width="200" alt="Learn tab in the Classroom theme"></td>
    <td align="center"><img src="docs/screenshots/learn-cyberpunk.png" width="200" alt="Learn tab in the Cyberpunk theme"></td>
    <td align="center"><img src="docs/screenshots/learn-deep-focus.png" width="200" alt="Learn tab in the Deep Focus theme"></td>
    <td align="center"><img src="docs/screenshots/learn-sage-studio.png" width="200" alt="Learn tab in the Sage Studio theme"></td>
  </tr>
</table>

### The offline teacher

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/ask-the-teacher.png" width="200" alt="The Ask the teacher sheet with hints and a line-by-line walkthrough"><br>Ask the teacher</td>
    <td align="center"><img src="docs/screenshots/tutor-session.png" width="200" alt="A tutor session asking a check-in question"><br>Tutor session</td>
    <td align="center"><img src="docs/screenshots/teacher-tab.png" width="200" alt="The Teacher tab listing lessons with tutor sessions"><br>Teacher tab</td>
  </tr>
</table>

### Find the mistake and C#

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/find-the-mistake-round.png" width="200" alt="An HTML find-the-mistake round asking which line would leave some visitors with nothing"><br>Find-the-mistake round</td>
    <td align="center"><img src="docs/screenshots/find-the-mistake-reveal.png" width="200" alt="The reveal: the missing alt attribute found, checked by the HTML validator, with the fixed line marked"><br>Reveal and fix</td>
    <td align="center"><img src="docs/screenshots/csharp-lesson.png" width="200" alt="The C# good version in The value might be missing, with its real output"><br>C# lesson</td>
  </tr>
</table>

### Extra credit

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/extra-credit.png" width="200" alt="The Extra credit tab listing three open-source projects to tour"><br>Projects</td>
    <td align="center"><img src="docs/screenshots/tour-predict.png" width="200" alt="A tour stop in lis.py asking what tokenize returns, answered correctly"><br>A tour stop</td>
  </tr>
</table>

### CODEy and the finish line

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/tutor-happy.png" width="200" alt="CODEy happy, typing nice, after a right answer in a tutor session"><br>CODEy cheers a right answer</td>
    <td align="center"><img src="docs/screenshots/celebration.png" width="200" alt="CODEy celebrating the Halfway badge over a passed quiz"><br>A badge celebration</td>
    <td align="center"><img src="docs/screenshots/badges.png" width="200" alt="Progress page with the finish-line bar and five badges, two earned"><br>Finish line and badges</td>
    <td align="center"><img src="docs/screenshots/certificate.png" width="200" alt="The certificate: You finished CodeMas in Python, with CODEy celebrating"><br>Certificate</td>
  </tr>
</table>

### Recent lessons and Progress

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/recent-classroom.png" width="200" alt="Recent lessons page in the Classroom theme"><br>Recent lessons</td>
    <td align="center"><img src="docs/screenshots/progress-classroom.png" width="200" alt="Progress page in the Classroom theme"><br>Progress</td>
  </tr>
</table>

## Getting started

Requires the Flutter SDK (stable channel, Dart 3.5 or later).

```bash
flutter pub get
flutter run -d chrome     # web is the only platform set up so far
flutter test              # unit, widget and architecture tests
flutter analyze
```

To check every lesson snippet prints exactly its expected output, and every
find-the-mistake round's mistake is real, install the languages the lessons
use (Python, Dart, Swift, Java 17+, Rust, Node, the .NET 9 SDK and sqlite3)
and run:

```bash
dart run tool/verify_snippets.dart
```

HTML rounds also need the W3C Nu HTML checker: download `vnu.jar` (CI takes
it from the `vnu-jar` npm package) and set `VNU_JAR` to its path. Anything
not installed is reported as `SKIP`; pass `--allow-missing` to let skips
pass locally, and `--only=csharp,sql` to check some languages only.

`dart run tool/check_links.dart` checks every official link still answers
(needs network; not run in CI).

CI runs all of the above except the link checker on every push and pull
request; see [.github/workflows/ci.yml](.github/workflows/ci.yml).

## Project structure

The app follows the layered architecture from Flutter's
[Compass sample](https://docs.flutter.dev/app-architecture):

```
lib/
  domain/models/     Lesson, Quiz, Progress, FinishLine, badges: plain data, no Flutter
  data/services/     Reads bundled content and device storage
  data/repositories/ The single source of truth each view model talks to
  ui/<feature>/      view_models/ (state and commands) and widgets/ (screens)
  ui/core/           Themes, glass panel, CODEy, celebrations, shared widgets
  config/            Dependency wiring
  routing/           go_router routes
content/             Lessons, quizzes, teacher notes, Extra credit projects and
                     app.json, bundled as assets
tool/                Snippet and round verifier used by CI (runners in tool/snippets/)
```

`test/architecture/layering_test.dart` enforces the rules: widgets never
import repositories, the UI never imports services, and the domain imports
nothing from data or UI. Services and repositories return a `Result` instead of
throwing.

## Adding content

Lessons and quizzes are JSON files in `content/`. Their exact shape, including
the optional `realWorld` examples, is defined in
[docs/contract.md](docs/contract.md) and enforced by
`test/content/contract_test.dart`. Don't add, remove or rename a field without
the project owner's approval.

Find-the-mistake rounds (HTML and JSON) are `findMistake` sections; how to
write one that passes CI is in
[docs/find-the-mistake-guide.md](docs/find-the-mistake-guide.md).

## Themes

| Theme | Palette | Why |
|---|---|---|
| Classroom | Chalkboard green, vanilla, wood brown | A familiar learning space; code sits on vanilla paper |
| Cyberpunk | Black with VS Code High Contrast cyan and orange | Maximum contrast |
| Deep Focus | Deep indigo with amber actions | Blue is linked with open, creative thinking; amber is its complement |
| Sage Studio | Light sage and sky blue | A light daytime theme; green is linked with creative work |

Colours live in `lib/ui/core/themes/app_palette.dart`. Adding a theme means one
more palette there and one more `ThemeChoice` value.

## Coming soon: CodeMas AI

CodeMas is the free first step. **CodeMas AI** is the planned next app: the
same languages, taught the way they are used with AI, with a focus on
reviewing AI-generated code and the vulnerabilities to look for. It will be a
separate app with its own accounts and backend.

- **Earn it or buy it.** Finish CodeMas (every lesson in your language with
  80% or more, and every Extra credit tour at half its points) and the
  certificate points you to CodeMas AI; it will also be sold as a premium
  tier.
- **Part of NEXT.** CodeMas AI is planned as the first of a wider learning
  suite, NEXT (Natural Evolution of eXtraordinary Technology), with apps for
  security, DevOps, networking and more.

Until it launches, the certificate shows no download button
(`premiumUrl` in `content/app.json` is `null`).

## Status

- Web runs today. iOS and Android can be added with
  `flutter create --platforms=ios,android .`.

## Credits

Code is set in [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono),
licensed under the SIL Open Font License 1.1 (see
[assets/fonts/OFL.txt](assets/fonts/OFL.txt)).
