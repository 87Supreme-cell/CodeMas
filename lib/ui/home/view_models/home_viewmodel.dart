import 'package:flutter/foundation.dart';

import '../../../data/repositories/language/language_repository.dart';
import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/session/session_repository.dart';
import '../../../domain/models/language_profile.dart';
import '../../../domain/models/lesson.dart';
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

  /// The saved resume point, if its lesson and section still exist. A stale
  /// or unreadable point is cleared so the card never leads nowhere.
  Future<ResumeItem?> _findResume(List<Lesson> lessons) async {
    final point = switch (await _sessionRepository.getResumePoint()) {
      Ok(:final value) => value,
      Error() => null,
    };
    if (point == null) return null;

    final lesson = lessons.where((l) => l.id == point.lessonId).firstOrNull;
    final sections = lesson?.sectionsFor(focus) ?? const <Section>[];
    final index = sections.indexWhere((s) => s.id == point.sectionId);
    if (lesson == null || index < 0) {
      await _sessionRepository.clearResumePoint();
      return null;
    }
    return (
      lesson: lesson,
      sectionId: point.sectionId,
      sectionNumber: index + 1,
      sectionCount: sections.length,
    );
  }
}
