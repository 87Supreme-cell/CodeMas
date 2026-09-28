import '../../../domain/models/language_profile.dart';
import '../../../domain/models/lesson.dart';
import '../../../utils/result.dart';

/// The single source of truth for language profiles.
abstract class LanguageRepository {
  /// Every profile, in [CodeLanguage] order.
  Future<Result<List<LanguageProfile>>> getLanguages();

  Future<Result<LanguageProfile>> getLanguage(CodeLanguage language);
}

class LanguageNotFoundException implements Exception {
  const LanguageNotFoundException(this.languageId);

  final String languageId;

  @override
  String toString() => 'No language with id "$languageId"';
}
