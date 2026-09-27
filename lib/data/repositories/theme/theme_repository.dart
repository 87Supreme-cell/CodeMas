import '../../../domain/models/theme_choice.dart';
import '../../../utils/result.dart';

/// The single source of truth for the learner's chosen theme.
abstract class ThemeRepository {
  Future<Result<ThemeChoice>> getTheme();

  Future<Result<void>> saveTheme(ThemeChoice choice);
}
