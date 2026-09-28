import 'package:flutter/foundation.dart';

import '../../../data/repositories/language/language_repository.dart';
import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/session/session_repository.dart';
import '../../../domain/models/language_profile.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/resume_placement.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../core/recent_lessons.dart';

/// A language on the home page, with how many lessons include it.
typedef LanguageCardItem = ({LanguageProfile profile, int lessonCount});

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

  PlacedResume? _resume;

  /// Where to pick up again: the newest recent lesson that still places.
  PlacedResume? get resume => _resume;

  int _recentCount = 0;

  /// How many recent lessons the Recent page will list.
  int get recentCount => _recentCount;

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
    final recent = await loadPlacedRecent(_sessionRepository, lessons, focus);
    _resume = recent.firstOrNull?.placed;
    _recentCount = recent.length;
    notifyListeners();
    return const Result.ok(null);
  }
}
