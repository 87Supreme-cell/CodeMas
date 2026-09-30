import 'package:flutter/foundation.dart';

import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/progress/progress_repository.dart';
import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/teacher/teacher_repository.dart';
import '../../../data/repositories/tour_progress/tour_progress_repository.dart';
import '../../../data/repositories/tutor_session/tutor_session_repository.dart';
import '../../../domain/models/finish_line.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/progress.dart';
import '../../../domain/models/progress_report.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../core/finish_line_loader.dart';
import '../../core/lesson_progress.dart';

class ProgressViewModel extends ChangeNotifier {
  ProgressViewModel({
    required LessonRepository lessonRepository,
    required ProgressRepository progressRepository,
    ProjectRepository? projectRepository,
    TourProgressRepository? tourProgressRepository,
    TeacherRepository? teacherRepository,
    TutorSessionRepository? tutorSessionRepository,
    this.language,
  })  : _lessonRepository = lessonRepository,
        _progressRepository = progressRepository,
        _projectRepository = projectRepository,
        _tourProgressRepository = tourProgressRepository,
        _teacherRepository = teacherRepository,
        _tutorSessionRepository = tutorSessionRepository {
    load = Command0(_load)..execute();
  }

  final LessonRepository _lessonRepository;
  final ProgressRepository _progressRepository;
  final ProjectRepository? _projectRepository;
  final TourProgressRepository? _tourProgressRepository;
  final TeacherRepository? _teacherRepository;
  final TutorSessionRepository? _tutorSessionRepository;

  /// The chosen language, if any. Without one, only "All languages" shows.
  final CodeLanguage? language;

  late final Command0<void> load;

  List<Lesson> _lessons = const [];
  Map<String, Progress> _progress = const {};
  Map<String, int> _questionCounts = const {};

  int _projectCount = 0;
  int _projectsToured = 0;

  /// Extra credit projects; 0 when they can't be read.
  int get projectCount => _projectCount;

  /// Projects whose tour has been finished at least once.
  int get projectsToured => _projectsToured;

  int _tutorSessionCount = 0;
  int _tutorSessionsFinished = 0;

  /// Lessons with a tutor session, in every language; 0 when the finished
  /// sessions can't be read.
  int get tutorSessionCount => _tutorSessionCount;

  /// Those lessons whose tutor session has been finished at least once.
  int get tutorSessionsFinished => _tutorSessionsFinished;

  FinishLine? _finishLine;

  /// The finish line in [language], whatever the "All languages" filter
  /// says; null without a language, without the project repositories, or
  /// when lessons or projects can't be read.
  FinishLine? get finishLine => _finishLine;

  bool _showAll = false;

  /// Whether the report counts every language rather than [language].
  bool get showAll => _showAll || language == null;

  void setShowAll(bool value) {
    if (language == null || value == _showAll) return;
    _showAll = value;
    notifyListeners();
  }

  ProgressReport get report => buildProgressReport(
        lessons: _lessons,
        progress: _progress,
        questionCounts: _questionCounts,
        focus: showAll ? null : language,
      );

  Future<Result<void>> _load() async {
    final lessonsResult = await _lessonRepository.getLessons();
    if (lessonsResult case Error(:final error)) return Result.error(error);
    final lessons = (lessonsResult as Ok<List<Lesson>>).value;

    _lessons = lessons;
    _progress = await loadLessonProgress(_progressRepository, lessons);
    _questionCounts = await loadQuestionCounts(_lessonRepository, lessons);
    await _loadProjects();
    await _loadTutorSessions(lessons);
    await _loadFinishLine();
    notifyListeners();
    return const Result.ok(null);
  }

  /// Projects are a side line here: if either repository fails, the
  /// "Projects toured" line is hidden ([projectCount] stays 0) and the
  /// rest of the page is unaffected.
  Future<void> _loadProjects() async {
    final projects = _projectRepository;
    final tours = _tourProgressRepository;
    if (projects == null || tours == null) return;
    if (await projects.getProjects() case Ok(value: final all)) {
      if (await tours.finishedProjectIds() case Ok(value: final finished)) {
        _projectCount = all.length;
        _projectsToured =
            all.where((project) => finished.contains(project.id)).length;
      }
    }
  }

  /// Tutor sessions are a side line too: if the finished ones can't be
  /// read, or no notes can, the "Tutor sessions" line is hidden
  /// ([tutorSessionCount] stays 0) and the rest of the page is unaffected.
  Future<void> _loadTutorSessions(List<Lesson> lessons) async {
    final teacher = _teacherRepository;
    final sessions = _tutorSessionRepository;
    if (teacher == null || sessions == null) return;
    if (await sessions.finishedLessonIds() case Ok(value: final finished)) {
      final withSession = <String>[
        for (final lesson in lessons)
          // Every lesson's teacher notes include a session.
          if (await teacher.notesOrNull(lesson.id) != null) lesson.id,
      ];
      _tutorSessionCount = withSession.length;
      _tutorSessionsFinished = withSession.where(finished.contains).length;
    }
  }

  Future<void> _loadFinishLine() async {
    final projects = _projectRepository;
    final tours = _tourProgressRepository;
    if (projects == null || tours == null) return;
    _finishLine = await loadFinishLineIfChosen(
      lessonRepository: _lessonRepository,
      progressRepository: _progressRepository,
      projectRepository: projects,
      tourProgressRepository: tours,
      language: language,
    );
  }
}
