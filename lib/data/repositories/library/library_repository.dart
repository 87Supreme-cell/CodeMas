import '../../../domain/models/lesson.dart';
import '../../../domain/models/library_guide.dart';
import '../../../utils/result.dart';

/// The single source of truth for library guides.
abstract class LibraryRepository {
  /// Guides for one language, sorted by title.
  Future<Result<List<LibraryGuide>>> getGuides(CodeLanguage language);

  Future<Result<LibraryGuide>> getGuide(String guideId);
}

class GuideNotFoundException implements Exception {
  const GuideNotFoundException(this.guideId);

  final String guideId;

  @override
  String toString() => 'No guide with id "$guideId"';
}
