import 'package:flutter/foundation.dart';

import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/tour_progress/tour_progress_repository.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/project.dart';
import '../../../domain/models/tour_record.dart';
import '../../../domain/models/tour_score.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// One project on the Extra credit tab and how the learner has done on it.
class ProjectCard {
  const ProjectCard({required this.project, required this.record});

  final Project project;
  final TourRecord record;

  int get maxScore => maxScoreFor(project);

  /// The files a learner can open, the driver included.
  int get fileCount => project.allPaths.length;
}

class ExtraCreditViewModel extends ChangeNotifier {
  ExtraCreditViewModel({
    required ProjectRepository projectRepository,
    required TourProgressRepository tourProgressRepository,
    this.focus,
  })  : _projects = projectRepository,
        _tours = tourProgressRepository {
    load = Command0(_load)..execute();
  }

  final ProjectRepository _projects;
  final TourProgressRepository _tours;

  /// The chosen language; its projects are listed first.
  final CodeLanguage? focus;

  late final Command0<void> load;

  List<ProjectCard> _cards = const [];

  List<ProjectCard> get cards => _cards;

  Future<Result<void>> _load() async {
    switch (await _projects.getProjects()) {
      case Error(:final error):
        return Result.error(error);
      case Ok(:final value):
        final cards = [
          for (final project in value)
            ProjectCard(project: project, record: await _recordFor(project)),
        ];
        _cards = List.unmodifiable([
          ...cards.where((card) => card.project.language == focus),
          ...cards.where((card) => card.project.language != focus),
        ]);
        notifyListeners();
        return const Result.ok(null);
    }
  }

  Future<TourRecord> _recordFor(Project project) async =>
      switch (await _tours.getRecord(project.id)) {
        Ok(:final value) => value,
        Error() => TourRecord.empty(project.id),
      };
}
