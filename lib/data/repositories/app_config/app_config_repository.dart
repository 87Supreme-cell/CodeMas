import '../../../domain/models/app_config.dart';
import '../../../utils/result.dart';

/// The single source of truth for the bundled app config.
abstract class AppConfigRepository {
  /// The bundled config; [AppConfig.none] when the file is missing or
  /// can't be read, so a bad file only hides the premium button.
  Future<Result<AppConfig>> getConfig();
}
