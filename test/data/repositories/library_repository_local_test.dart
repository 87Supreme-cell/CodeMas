import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/repositories/library/library_repository.dart';
import 'package:reading_good_code/data/repositories/library/library_repository_local.dart';
import 'package:reading_good_code/data/services/content_service.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/library_guide.dart';
import 'package:reading_good_code/utils/result.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final repository =
      LibraryRepositoryLocal(contentService: ContentService(rootBundle));

  test('returns only the guides for the given language', () async {
    final result = await repository.getGuides(CodeLanguage.python);

    final guides = (result as Ok<List<LibraryGuide>>).value;
    expect(guides.map((g) => g.id), ['python-reading-key']);
  });

  test('returns the reading key for C#', () async {
    final result = await repository.getGuides(CodeLanguage.csharp);

    final guides = (result as Ok<List<LibraryGuide>>).value;
    expect(guides.map((g) => g.id), ['csharp-reading-key']);
  });

  test('finds a guide by id, and reports an unknown one', () async {
    final found = await repository.getGuide('rust-reading-key');
    final missing = await repository.getGuide('nope');

    expect((found as Ok<LibraryGuide>).value.language, CodeLanguage.rust);
    expect(
        (missing as Error<LibraryGuide>).error, isA<GuideNotFoundException>());
  });
}
