import 'package:flutter/foundation.dart';

import '../../data/repositories/lesson/lesson_repository.dart';
import '../../data/repositories/progress/progress_repository.dart';
import '../../data/repositories/project/project_repository.dart';
import '../../data/repositories/tour_progress/tour_progress_repository.dart';
import '../../domain/models/finish_line.dart';
import '../../domain/models/lesson.dart';
import '../../domain/models/progress_report.dart';
import '../../domain/models/project.dart';
import '../../domain/models/tour_record.dart';
import '../../utils/result.dart';
import 'lesson_progress.dart';

/// The finish line in [language], from saved lesson progress, quiz question
/// counts and tour records. Null when the lessons or the projects can't be
/// read: a line counted without them would be wrong, so none is shown.
Future<FinishLine?> loadFinishLine({
  required LessonRepository lessonRepository,
  required ProgressRepository progressRepository,
  required ProjectRepository projectRepository,
  required TourProgressRepository tourProgressRepository,
  required CodeLanguage language,
}) async {
  final lessonsResult = await lessonRepository.getLessons();
  if (lessonsResult case Error(:final error)) {
    debugPrint('No finish line, the lessons failed to load: $error');
    return null;
  }
  final projectsResult = await projectRepository.getProjects();
  if (projectsResult case Error(:final error)) {
    debugPrint('No finish line, the projects failed to load: $error');
    return null;
  }
  final lessons = (lessonsResult as Ok<List<Lesson>>).value;
  final projects = (projectsResult as Ok<List<Project>>).value;
  final report = buildProgressReport(
    lessons: lessons,
    progress: await loadLessonProgress(progressRepository, lessons),
    questionCounts: await loadQuestionCounts(lessonRepository, lessons),
    focus: language,
  );
  final tours = <String, TourRecord>{
    for (final project in projects)
      project.id: switch (await tourProgressRepository.getRecord(project.id)) {
        Ok(:final value) => value,
        Error() => TourRecord.empty(project.id),
      },
  };
  return FinishLine.from(report: report, projects: projects, tours: tours);
}

/// [loadFinishLine] once a language is chosen; null before then, as there is
/// no line to count. The one guard every screen that shows the line shares.
Future<FinishLine?> loadFinishLineIfChosen({
  required LessonRepository lessonRepository,
  required ProgressRepository progressRepository,
  required ProjectRepository projectRepository,
  required TourProgressRepository tourProgressRepository,
  required CodeLanguage? language,
}) async {
  if (language == null) return null;
  return loadFinishLine(
    lessonRepository: lessonRepository,
    progressRepository: progressRepository,
    projectRepository: projectRepository,
    tourProgressRepository: tourProgressRepository,
    language: language,
  );
}
