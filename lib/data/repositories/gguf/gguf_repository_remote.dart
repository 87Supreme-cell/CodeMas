import '../../../domain/models/gguf_file.dart';
import '../../../utils/result.dart';
import '../../services/ai/hugging_face_gguf_service.dart';
import 'gguf_repository.dart';

class GgufRepositoryRemote implements GgufRepository {
  GgufRepositoryRemote({required HuggingFaceGgufService service})
      : _service = service;

  final HuggingFaceGgufService _service;

  @override
  Future<Result<List<GgufFile>>> filesIn(String repo) async {
    final id = repo.trim();
    if (!ggufRepoPattern.hasMatch(id)) {
      return Result.error(GgufRepoNotFound(id));
    }
    final listed = await _service.listFiles(id);
    if (listed case Error(:final error)) return Result.error(error);
    final files = ggufFilesFrom((listed as Ok<List<RepoFile>>).value);
    return files.isEmpty ? Result.error(GgufNoFiles(id)) : Result.ok(files);
  }
}
