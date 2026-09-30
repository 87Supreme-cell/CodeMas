/// Content schema versions this build reads; see `docs/contract.md`.
///
/// 1: the original lesson and quiz shapes.
/// 2: adds optional `realWorld` examples to code examples and questions.
/// 3: adds language profiles, library guides, and the csharp, html and
///    json code languages.
/// 4: adds teacher notes, one file per lesson.
/// 5: adds `findMistake` lesson sections.
/// 6: adds projects (Extra credit tours); only project files use it.
const int oldestSchemaVersion = 1;
const int newestSchemaVersion = 6;

/// The first version whose files may carry `realWorld`.
const int realWorldSinceVersion = 2;

/// The version language profiles and library guides are written in.
const int languageFilesSinceVersion = 3;

/// The version teacher notes are written in.
const int teacherNotesSinceVersion = 4;

/// The first version whose lessons may have `findMistake` sections.
const int findMistakeSinceVersion = 5;

/// The version project files are written in.
const int projectsSinceVersion = 6;
