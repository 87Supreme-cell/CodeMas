import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/tour_progress/tour_progress_repository.dart';
import '../../../domain/models/code_lines.dart';
import '../../../domain/models/project.dart';
import '../../../domain/models/tour_record.dart';
import '../../../domain/models/tour_score.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// What the tour button does: a first start, continuing, or a retake.
enum TourAction { start, resume, retake }

/// A project's page: its attribution, its files (fetched when the page
/// opens) and the tour button.
class ProjectViewModel extends ChangeNotifier {
  ProjectViewModel({
    required this.projectId,
    required ProjectRepository projectRepository,
    required TourProgressRepository tourProgressRepository,
  })  : _projects = projectRepository,
        _tours = tourProgressRepository {
    loadFiles = Command0(_loadFiles);
    load = Command0(_load)..execute();
  }

  final String projectId;
  final ProjectRepository _projects;
  final TourProgressRepository _tours;

  /// The project and its saved record; then starts [loadFiles].
  late final Command0<void> load;

  /// The files, from jsDelivr. Its own command, so a failed fetch shows
  /// "Couldn't load this project" with Retry under a page that did load.
  late final Command0<void> loadFiles;

  Project? _project;
  TourRecord? _record;
  Map<String, String> _files = const {};

  Project get project => _project!;

  TourRecord get record => _record ?? TourRecord.empty(projectId);

  Map<String, String> get files => _files;

  int get maxScore => maxScoreFor(project);

  TourAction get tourAction {
    if (record.attempt != null) return TourAction.resume;
    return record.isFinished ? TourAction.retake : TourAction.start;
  }

  String get tourLabel => switch (tourAction) {
        TourAction.start => 'Start tour',
        TourAction.resume => 'Continue tour (stop '
            '${record.attempt!.stopIndex + 1} of ${project.tour.length})',
        TourAction.retake => 'Take the tour again',
      };

  int lineCount(String path) => codeLines(_files[path] ?? '').length;

  Future<Result<void>> _load() async {
    switch (await _projects.getProject(projectId)) {
      case Error(:final error):
        return Result.error(error);
      case Ok(:final value):
        _project = value;
    }
    _record = await _readRecord();
    notifyListeners();
    unawaited(loadFiles.execute());
    return const Result.ok(null);
  }

  Future<Result<void>> _loadFiles() async {
    switch (await _projects.getFiles(project)) {
      case Error(:final error):
        return Result.error(error);
      case Ok(:final value):
        _files = value;
        notifyListeners();
        return const Result.ok(null);
    }
  }

  /// Re-reads the saved record, e.g. when the tour page above closes.
  Future<void> reloadRecord() async {
    if (_project == null) return;
    _record = await _readRecord();
    notifyListeners();
  }

  Future<TourRecord> _readRecord() async =>
      switch (await _tours.getRecord(projectId)) {
        Ok(:final value) => value,
        Error() => TourRecord.empty(projectId),
      };
}
