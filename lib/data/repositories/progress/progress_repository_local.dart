import '../../../domain/models/progress.dart';
import '../../../utils/result.dart';
import '../../services/progress_service.dart';
import 'progress_repository.dart';

class ProgressRepositoryLocal implements ProgressRepository {
  ProgressRepositoryLocal({required ProgressService progressService})
      : _progressService = progressService;

  final ProgressService _progressService;

  @override
  Future<Result<Progress>> getProgress(String lessonId) async =>
      _progressService.read(lessonId);

  @override
  Future<Result<void>> saveProgress(Progress progress) =>
      _progressService.write(progress);

  @override
  Future<Result<void>> resetAll() => _progressService.clearAll();
}
