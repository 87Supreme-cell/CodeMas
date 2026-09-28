import 'package:flutter/foundation.dart';

import '../../../data/repositories/language/language_repository.dart';
import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/session/session_repository.dart';
import '../../../domain/models/language_profile.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/resume_point.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// A language on the home page, with how many lessons include it.
typedef LanguageCardItem = ({LanguageProfile profile, int lessonCount});

/// Where the learner can pick up again, in their focused sections.
typedef ResumeItem = ({
  Lesson lesson,
  String sectionId,
  int sectionNumber,
  int sectionCount,
});

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required LanguageRepository languageRepository,
    required LessonRepository lessonRepository,
    required SessionRepository sessionRepository,
    this.focus,
  })  : _languageRepository = languageRepository,
        _lessonRepository = lessonRepository,
        _sessionRepository = sessionRepository {
    load = Command0(_load)..execute();
  }

  final LanguageRepository _languageRepository;
  final LessonRepository _lessonRepository;
  final SessionRepository _sessionRepository;

  /// The chosen language, if any; it decides which sections count.
  final CodeLanguage? focus;

  late final Command0<void> load;

  List<LanguageCardItem> _languages = const [];
  List<LanguageCardItem> get languages => _languages;

  ResumeItem? _resume;
  ResumeItem? get resume => _resume;

  Future<Result<void>> _load() async {
    final languagesResult = await _languageRepository.getLanguages();
    if (languagesResult case Error(:final error)) return Result.error(error);
    final lessonsResult = await _lessonRepository.getLessons();
    if (lessonsResult case Error(:final error)) return Result.error(error);
    final lessons = (lessonsResult as Ok<List<Lesson>>).value;
    final profiles = (languagesResult as Ok<List<LanguageProfile>>).value;

    _languages = List.unmodifiable([
      for (final profile in profiles)
        (
          profile: profile,
          lessonCount: lessons
              .where((l) => l.languages.contains(profile.language))
              .length,
        ),
    ]);
    _resume = await _findResume(lessons);
    notifyListeners();
    return const Result.ok(null);
  }

  /// The newest recent lesson, placed among the sections the learner
  /// focuses on. A section folded away for [focus] (e.g. after switching
  /// language) resumes at the nearest focused section before it, or the
  /// first one, and the stored point is kept for when the focus changes
  /// back. A point whose lesson or section no longer exists is dropped, and
  /// an unreadable list cleared, so the card never leads nowhere.
  Future<ResumeItem?> _findResume(List<Lesson> lessons) async {
    final recentResult = await _sessionRepository.getRecent();
    if (recentResult case Error(:final error)) {
      debugPrint('Unreadable recent lessons, clearing them: $error');
      _logFailure(await _sessionRepository.clearRecent(), 'clear them');
      return null;
    }
    final point = (recentResult as Ok<List<ResumePoint>>).value.firstOrNull;
    if (point == null) return null;

    final lesson = lessons.where((l) => l.id == point.lessonId).firstOrNull;
    final savedIndex =
        lesson?.sections.indexWhere((s) => s.id == point.sectionId) ?? -1;
    if (lesson == null || savedIndex < 0) {
      _logFailure(await _sessionRepository.removeRecent(point.lessonId),
          'drop a stale resume point');
      return null;
    }

    final focused = lesson.sectionsFor(focus);
    if (focused.isEmpty) return null;
    final section = lesson.sections
        .take(savedIndex + 1)
        .lastWhere(focused.contains, orElse: () => focused.first);
    return (
      lesson: lesson,
      sectionId: section.id,
      sectionNumber: focused.indexOf(section) + 1,
      sectionCount: focused.length,
    );
  }

  void _logFailure(Result<void> result, String what) {
    if (result case Error(:final error)) {
      debugPrint('Could not $what: $error');
    }
  }
}
