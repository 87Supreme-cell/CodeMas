import '../../../domain/models/language_profile.dart';
import '../../../domain/models/lesson.dart';
import '../../../utils/result.dart';
import '../../services/content_service.dart';
import 'language_repository.dart';

/// Serves bundled profiles, caching them after the first successful load.
class LanguageRepositoryLocal implements LanguageRepository {
  LanguageRepositoryLocal({required ContentService contentService})
      : _contentService = contentService;

  final ContentService _contentService;
  List<LanguageProfile>? _profiles;

  @override
  Future<Result<List<LanguageProfile>>> getLanguages() async {
    final cached = _profiles;
    if (cached != null) return Result.ok(cached);
    final result = await _contentService.loadLanguages();
    if (result case Ok(:final value)) _profiles = value;
    return result;
  }

  @override
  Future<Result<LanguageProfile>> getLanguage(CodeLanguage language) async {
    final result = await getLanguages();
    switch (result) {
      case Error(:final error):
        return Result.error(error);
      case Ok(:final value):
        for (final profile in value) {
          if (profile.language == language) return Result.ok(profile);
        }
        return Result.error(LanguageNotFoundException(language.name));
    }
  }
}
