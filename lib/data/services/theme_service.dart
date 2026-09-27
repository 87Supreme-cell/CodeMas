import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/theme_choice.dart';
import '../../utils/result.dart';

const String _themeKey = 'settings.theme';

/// Stores the learner's [ThemeChoice] via shared_preferences.
class ThemeService {
  ThemeService(this._prefs);

  final SharedPreferences _prefs;

  /// The saved theme, or [ThemeChoice.fallback] when nothing was saved or the
  /// saved name belongs to a theme this build no longer has.
  ThemeChoice read() =>
      ThemeChoice.values.asNameMap()[_prefs.getString(_themeKey)] ??
      ThemeChoice.fallback;

  Future<Result<void>> write(ThemeChoice choice) async {
    final saved = await _prefs.setString(_themeKey, choice.name);
    return saved
        ? const Result.ok(null)
        : Result.error(Exception('Could not save theme'));
  }
}
