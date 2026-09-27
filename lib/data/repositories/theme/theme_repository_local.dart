import '../../../domain/models/theme_choice.dart';
import '../../../utils/result.dart';
import '../../services/theme_service.dart';
import 'theme_repository.dart';

class ThemeRepositoryLocal implements ThemeRepository {
  ThemeRepositoryLocal({required ThemeService themeService})
      : _themeService = themeService;

  final ThemeService _themeService;

  @override
  Future<Result<ThemeChoice>> getTheme() async =>
      Result.ok(_themeService.read());

  @override
  Future<Result<void>> saveTheme(ThemeChoice choice) =>
      _themeService.write(choice);
}
