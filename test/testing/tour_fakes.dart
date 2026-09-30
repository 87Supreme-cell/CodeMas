import 'package:reading_good_code/data/repositories/project/project_repository.dart';
import 'package:reading_good_code/domain/models/project.dart';
import 'package:reading_good_code/utils/result.dart';

import 'project_fixture.dart';

/// Serves [projects], and [files] for any of them. Set [failFiles] to act
/// offline, as when jsDelivr can't be reached.
class FakeProjectRepository implements ProjectRepository {
  FakeProjectRepository({
    List<Project>? projects,
    this.files = sampleProjectTexts,
  }) : projects = projects ?? [sampleProject];

  List<Project> projects;
  Map<String, String> files;
  bool failProjects = false;
  bool failFiles = false;

  /// How many times [getFiles] was called.
  int fileLoads = 0;

  @override
  Future<Result<List<Project>>> getProjects() async => failProjects
      ? Result.error(Exception('load failed'))
      : Result.ok(List.unmodifiable(projects));

  @override
  Future<Result<Project>> getProject(String projectId) async {
    if (failProjects) return Result.error(Exception('load failed'));
    for (final project in projects) {
      if (project.id == projectId) return Result.ok(project);
    }
    return Result.error(ProjectNotFound(projectId));
  }

  @override
  Future<Result<Map<String, String>>> getFiles(Project project) async {
    fileLoads++;
    return failFiles
        ? Result.error(Exception('offline'))
        : Result.ok(Map.unmodifiable(files));
  }
}
