import '../../../domain/models/lesson.dart';
import '../../../domain/models/library_guide.dart';
import '../../../utils/result.dart';
import '../../services/content_service.dart';
import 'library_repository.dart';

/// Serves bundled guides, caching them after the first successful load.
class LibraryRepositoryLocal implements LibraryRepository {
  LibraryRepositoryLocal({required ContentService contentService})
      : _contentService = contentService;

  final ContentService _contentService;
  List<LibraryGuide>? _guides;

  Future<Result<List<LibraryGuide>>> _all() async {
    final cached = _guides;
    if (cached != null) return Result.ok(cached);
    final result = await _contentService.loadGuides();
    if (result case Ok(:final value)) _guides = value;
    return result;
  }

  @override
  Future<Result<List<LibraryGuide>>> getGuides(CodeLanguage language) async {
    final result = await _all();
    switch (result) {
      case Error(:final error):
        return Result.error(error);
      case Ok(:final value):
        return Result.ok(
          List.unmodifiable(value.where((g) => g.language == language)),
        );
    }
  }

  @override
  Future<Result<LibraryGuide>> getGuide(String guideId) async {
    final result = await _all();
    switch (result) {
      case Error(:final error):
        return Result.error(error);
      case Ok(:final value):
        for (final guide in value) {
          if (guide.id == guideId) return Result.ok(guide);
        }
        return Result.error(GuideNotFoundException(guideId));
    }
  }
}
