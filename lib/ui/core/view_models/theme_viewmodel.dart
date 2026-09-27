import 'package:flutter/foundation.dart';

import '../../../data/repositories/theme/theme_repository.dart';
import '../../../domain/models/theme_choice.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// The app-wide theme. Lives above the router so every screen repaints when
/// the learner picks a new one.
class ThemeViewModel extends ChangeNotifier {
  ThemeViewModel({required ThemeRepository themeRepository})
      : _themeRepository = themeRepository {
    load = Command0(_load)..execute();
  }

  final ThemeRepository _themeRepository;

  late final Command0<void> load;

  ThemeChoice _choice = ThemeChoice.fallback;
  ThemeChoice get choice => _choice;

  bool _saveFailed = false;

  /// Whether saving the current choice failed; it then applies only until
  /// the app restarts.
  bool get saveFailed => _saveFailed;

  bool _hasSelected = false;

  Future<Result<void>> _load() async {
    final result = await _themeRepository.getTheme();
    switch (result) {
      case Ok(:final value):
        // A pick made while loading wins over the saved value.
        if (!_hasSelected) {
          _choice = value;
          notifyListeners();
        }
        return const Result.ok(null);
      case Error(:final error):
        return Result.error(error);
    }
  }

  /// Switches at once on every tap, then saves. Not a [Command]: a Command
  /// ignores calls while one is running, which would drop a second quick
  /// tap. A save that a newer pick has replaced is ignored when it lands.
  Future<void> select(ThemeChoice choice) async {
    _hasSelected = true;
    _choice = choice;
    notifyListeners();

    final result = await _themeRepository.saveTheme(choice);
    if (_choice != choice) return;
    _saveFailed = result is Error<void>;
    notifyListeners();
  }
}
