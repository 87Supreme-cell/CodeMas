import 'package:flutter/foundation.dart';

import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/progress/progress_repository.dart';
import '../../../data/repositories/project/project_repository.dart';
import '../../../data/repositories/rewards/rewards_repository.dart';
import '../../../data/repositories/tour_progress/tour_progress_repository.dart';
import '../../../domain/models/badge.dart';
import '../../../domain/models/lesson.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../celebrations/celebration.dart';
import '../finish_line_loader.dart';

/// The app-wide Celebrations switch, and the one celebration waiting to be
/// shown. Lives above the router, like the theme, so Settings and every
/// screen share it; `CelebrationHost` shows what it hands over.
class CelebrationsViewModel extends ChangeNotifier implements CelebrationSink {
  CelebrationsViewModel({
    required RewardsRepository rewardsRepository,
    required LessonRepository lessonRepository,
    required ProgressRepository progressRepository,
    required ProjectRepository projectRepository,
    required TourProgressRepository tourProgressRepository,
  })  : _rewards = rewardsRepository,
        _lessons = lessonRepository,
        _progress = progressRepository,
        _projects = projectRepository,
        _tours = tourProgressRepository {
    load = Command0(_load)..execute();
  }

  final RewardsRepository _rewards;
  final LessonRepository _lessons;
  final ProgressRepository _progress;
  final ProjectRepository _projects;
  final TourProgressRepository _tours;

  late final Command0<void> load;

  bool _isOn = true;
  bool _hasChosen = false;

  /// Whether overlays and toasts show. The teacher's CODEy shows either way.
  bool get isOn => _isOn;

  Celebration? _pending;

  /// The celebration waiting to be shown, if any.
  Celebration? get pending => _pending;

  /// Hands over [pending] once; the next call returns null.
  Celebration? takePending() {
    final celebration = _pending;
    _pending = null;
    return celebration;
  }

  /// Switches at once, then saves. A failed save is only logged: the
  /// switch still applies until the app restarts.
  Future<void> setOn(bool on) async {
    _hasChosen = true;
    _isOn = on;
    if (!_isDisposed) notifyListeners();
    final result = await _rewards.setCelebrationsOn(on);
    if (result case Error(:final error)) {
      debugPrint('Could not save the Celebrations setting: $error');
    }
  }

  Future<void> _queue = Future<void>.value();
  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  /// Calls run one at a time, so two quick ones never both find the same
  /// badge new.
  @override
  Future<void> celebrate({RewardEvent? event, CodeLanguage? language}) {
    // The sink never fails: callers await it after their own save succeeded.
    final run = _queue
        .then((_) => _celebrate(event, language))
        .catchError((Object error, StackTrace _) {
      debugPrint('Celebration failed: $error');
    });
    _queue = run;
    return run;
  }

  Future<void> _celebrate(RewardEvent? event, CodeLanguage? language) async {
    final newBadges = language == null
        ? const <RewardBadge>[]
        : await _takeNewBadges(language);
    final celebration =
        decideCelebration(event: event, newBadges: newBadges, isOn: _isOn);
    if (celebration == null) return;
    // A badge is already marked celebrated, so a plain event never replaces
    // one still waiting to be shown.
    if (_pending?.badge != null && celebration.badge == null) return;
    _pending = celebration;
    if (!_isDisposed) notifyListeners();
  }

  /// Badges earned but not yet celebrated. They are marked celebrated even
  /// when celebrations are off, so switching them on never replays old
  /// ones. If the celebrated set can't be read, nothing is new (rather than
  /// everything, every time).
  Future<List<RewardBadge>> _takeNewBadges(CodeLanguage language) async {
    final line = await loadFinishLine(
      lessonRepository: _lessons,
      progressRepository: _progress,
      projectRepository: _projects,
      tourProgressRepository: _tours,
      language: language,
    );
    if (line == null) return const [];
    final celebratedResult = await _rewards.celebratedBadgeIds();
    if (celebratedResult case Error(:final error)) {
      debugPrint('Could not read the celebrated badges: $error');
      return const [];
    }
    final celebrated = (celebratedResult as Ok<Set<String>>).value;
    final fresh = [
      for (final badge in earnedBadges(line))
        if (!celebrated.contains(badge.id)) badge,
    ];
    if (fresh.isEmpty) return const [];
    final saved = await _rewards.markCelebrated({for (final b in fresh) b.id});
    if (saved case Error(:final error)) {
      debugPrint('Could not save the celebrated badges: $error');
    }
    return List.unmodifiable(fresh);
  }

  Future<Result<void>> _load() async {
    switch (await _rewards.celebrationsOn()) {
      case Ok(:final value):
        // A switch flipped while loading wins over the saved value.
        if (!_hasChosen && value != _isOn) {
          _isOn = value;
          if (!_isDisposed) notifyListeners();
        }
        return const Result.ok(null);
      case Error(:final error):
        return Result.error(error);
    }
  }
}
