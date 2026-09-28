/// Content schema versions this build reads; see `docs/contract.md`.
///
/// 1: the original lesson and quiz shapes.
/// 2: adds optional `realWorld` examples to code examples and questions.
/// 3: adds language profiles, library guides, and the csharp, html and
///    json code languages.
const int oldestSchemaVersion = 1;
const int newestSchemaVersion = 3;

/// The first version whose files may carry `realWorld`.
const int realWorldSinceVersion = 2;

/// The version language profiles and library guides are written in.
const int languageFilesSinceVersion = 3;
