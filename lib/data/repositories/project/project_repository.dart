import '../../../domain/models/project.dart';
import '../../../utils/result.dart';

/// The single source of truth for Extra credit projects and their files.
abstract class ProjectRepository {
  /// Every bundled project, sorted by title.
  Future<Result<List<Project>>> getProjects();

  Future<Result<Project>> getProject(String projectId);

  /// The text of every file of [project] by path, driver included. Fetched
  /// the first time it is asked for and kept for the session; a failed
  /// fetch is an error and is tried again on the next call.
  Future<Result<Map<String, String>>> getFiles(Project project);
}

class ProjectNotFound implements Exception {
  const ProjectNotFound(this.projectId);

  final String projectId;

  @override
  String toString() => 'No project with id "$projectId"';
}
