import 'package:flutter/foundation.dart';

import '../../../data/repositories/app_config/app_config_repository.dart';
import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/progress/progress_repository.dart';
import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/tour_progress/tour_progress_repository.dart';
import '../../../domain/models/app_config.dart';
import '../../../domain/models/finish_line.dart';
import '../../../domain/models/lesson.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../core/finish_line_loader.dart';

/// The certificate: whether the finish line is reached in [language], when,
/// and where "Get CodeMas AI" leads, if anywhere yet.
class CertificateViewModel extends ChangeNotifier {
  CertificateViewModel({
    required LessonRepository lessonRepository,
    required ProgressRepository progressRepository,
    required ProjectRepository projectRepository,
    required TourProgressRepository tourProgressRepository,
    required AppConfigRepository appConfigRepository,
    this.language,
  })  : _lessons = lessonRepository,
        _progress = progressRepository,
        _projects = projectRepository,
        _tours = tourProgressRepository,
        _appConfig = appConfigRepository {
    load = Command0(_load)..execute();
  }

  final LessonRepository _lessons;
  final ProgressRepository _progress;
  final ProjectRepository _projects;
  final TourProgressRepository _tours;
  final AppConfigRepository _appConfig;

  /// The chosen language; the router only opens this page with one.
  final CodeLanguage? language;

  late final Command0<void> load;

  FinishLine? _finishLine;
  FinishLine? get finishLine => _finishLine;

  AppConfig _config = AppConfig.none;

  bool get isFinished => _finishLine?.isFinished ?? false;

  DateTime? get finishedAt => _finishLine?.finishedAt;

  /// Where "Get CodeMas AI" leads; null shows no button. Only an https
  /// URL counts, even if a config was built by hand.
  String? get premiumUrl {
    final url = _config.premiumUrl;
    return url != null && isHttpsUrl(url) ? url : null;
  }

  String get title =>
      'You finished CodeMas in ${language?.label ?? 'your language'}';

  Future<Result<void>> _load() async {
    final language = this.language;
    if (language != null) {
      _finishLine = await loadFinishLine(
        lessonRepository: _lessons,
        progressRepository: _progress,
        projectRepository: _projects,
        tourProgressRepository: _tours,
        language: language,
      );
    }
    _config = switch (await _appConfig.getConfig()) {
      Ok(:final value) => value,
      Error() => AppConfig.none,
    };
    notifyListeners();
    return const Result.ok(null);
  }
}
