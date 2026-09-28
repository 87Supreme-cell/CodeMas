import 'package:flutter/foundation.dart';

import '../../../data/repositories/session/session_repository.dart';
import '../../../domain/models/lesson.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// The learner's chosen language, app-wide. Lives above the router so the
/// router can send learners to the home page before they choose, and every
/// tab can focus on the choice.
class SessionViewModel extends ChangeNotifier {
  SessionViewModel({required SessionRepository sessionRepository})
      : _sessionRepository = sessionRepository {
    load = Command0(_load)..execute();
  }

  final SessionRepository _sessionRepository;

  late final Command0<void> load;

  CodeLanguage? _language;
  CodeLanguage? get language => _language;

  bool _isLoaded = false;

  /// Whether the saved choice has been read; the router waits for this.
  bool get isLoaded => _isLoaded;

  bool _hasChosen = false;

  Future<Result<void>> _load() async {
    final result = await _sessionRepository.getLanguage();
    _isLoaded = true;
    // A choice made while loading wins over the saved value.
    if (result case Ok(:final value) when !_hasChosen) _language = value;
    notifyListeners();
    return switch (result) {
      Ok() => const Result.ok(null),
      Error(:final error) => Result.error(error),
    };
  }

  /// Switches at once, then saves. Returns whether the save worked; if not,
  /// the choice still applies until the app restarts.
  Future<bool> choose(CodeLanguage language) async {
    _hasChosen = true;
    _language = language;
    notifyListeners();
    final result = await _sessionRepository.saveLanguage(language);
    return result is Ok<void>;
  }
}
