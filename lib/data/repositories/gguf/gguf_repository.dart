import '../../../domain/models/gguf_file.dart';
import '../../../utils/result.dart';

/// GGUF models available in a Hugging Face repo.
abstract class GgufRepository {
  /// The repo's GGUF files, smallest first. Errors: [GgufRepoNotFound]
  /// (bad id, missing or gated repo), [GgufNoFiles], [GgufUnreachable].
  Future<Result<List<GgufFile>>> filesIn(String repo);
}
