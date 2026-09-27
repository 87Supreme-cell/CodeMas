/// Content schema versions this build reads; see `docs/contract.md`.
///
/// 1: the original lesson and quiz shapes.
/// 2: adds optional `realWorld` examples to code examples and questions.
const int oldestSchemaVersion = 1;
const int newestSchemaVersion = 2;

/// The first version whose files may carry `realWorld`.
const int realWorldSinceVersion = 2;
