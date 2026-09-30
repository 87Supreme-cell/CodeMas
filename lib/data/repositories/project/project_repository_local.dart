import '../../../domain/models/project.dart';
import '../../../utils/result.dart';
import '../../services/content_service.dart';
import '../../services/project_file_service.dart';
import 'project_repository.dart';

/// Serves bundled projects and fetches their files from jsDelivr, caching
/// both for the session.
class ProjectRepositoryLocal implements ProjectRepository {
  ProjectRepositoryLocal({
    required ContentService contentService,
    required ProjectFileService fileService,
  })  : _contentService = contentService,
        _fileService = fileService;

  final ContentService _contentService;
  final ProjectFileService _fileService;
  List<Project>? _projects;
  final Map<String, Map<String, String>> _files = {};

  @override
  Future<Result<List<Project>>> getProjects() async {
    final cached = _projects;
    if (cached != null) return Result.ok(cached);
    final result = await _contentService.loadProjects();
    if (result case Ok(:final value)) _projects = value;
    return result;
  }

  @override
  Future<Result<Project>> getProject(String projectId) async {
    switch (await getProjects()) {
      case Error(:final error):
        return Result.error(error);
      case Ok(:final value):
        for (final project in value) {
          if (project.id == projectId) return Result.ok(project);
        }
        return Result.error(ProjectNotFound(projectId));
    }
  }

  @override
  Future<Result<Map<String, String>>> getFiles(Project project) async {
    final cached = _files[project.id];
    if (cached != null) return Result.ok(cached);
    final results = await Future.wait([
      for (final path in project.files)
        _fileService.fetch(project.fileUrl(path)),
    ]);
    final texts = <String, String>{};
    for (final (index, result) in results.indexed) {
      switch (result) {
        case Error(:final error):
          return Result.error(error);
        case Ok(:final value):
          texts[project.files[index]] = value;
      }
    }
    if (project.driver case final driver?) texts[driver.path] = driver.source;
    final files = Map<String, String>.unmodifiable(texts);
    _files[project.id] = files;
    return Result.ok(files);
  }
}
