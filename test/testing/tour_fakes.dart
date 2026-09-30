import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:reading_good_code/data/repositories/project/project_repository.dart';
import 'package:reading_good_code/data/repositories/tour_progress/tour_progress_repository.dart';
import 'package:reading_good_code/domain/models/project.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/ui/teacher/view_models/help_gate.dart';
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

  /// When set, [getFiles] waits for it before returning, as when a fetch
  /// outlasts the learner navigating away.
  Completer<void>? holdFiles;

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
    if (holdFiles case final hold?) await hold.future;
    return failFiles
        ? Result.error(Exception('offline'))
        : Result.ok(Map.unmodifiable(files));
  }
}

/// Records in memory, by project id.
class FakeTourProgressRepository implements TourProgressRepository {
  FakeTourProgressRepository({Map<String, TourRecord>? records})
      : records = records ?? {};

  final Map<String, TourRecord> records;
  bool failSaves = false;
  bool failFinished = false;
  int saves = 0;

  @override
  Future<Result<TourRecord>> getRecord(String projectId) async =>
      Result.ok(records[projectId] ?? TourRecord.empty(projectId));

  @override
  Future<Result<void>> saveRecord(TourRecord record) async {
    saves++;
    if (failSaves) return Result.error(Exception('save failed'));
    records[record.projectId] = record;
    return const Result.ok(null);
  }

  @override
  Future<Result<Set<String>>> finishedProjectIds() async => failFinished
      ? Result.error(Exception('load failed'))
      : Result.ok({
          for (final record in records.values)
            if (record.isFinished) record.projectId,
        });
}

/// A help gate whose state a test sets directly.
class FakeHelpGate extends ChangeNotifier implements HelpGate {
  FakeHelpGate({this.isLimited = true, this.usesLeft = 3, this.refillIn});

  @override
  bool isLimited;

  @override
  int usesLeft;

  @override
  Duration? refillIn;

  int spent = 0;
  int refreshes = 0;

  @override
  int get maxUses => 3;

  @override
  bool get isLocked => isLimited && usesLeft == 0;

  @override
  bool trySpend() {
    if (!isLimited) return true;
    if (usesLeft == 0) return false;
    usesLeft--;
    spent++;
    notifyListeners();
    return true;
  }

  @override
  void refresh() {
    refreshes++;
    notifyListeners();
  }
}
