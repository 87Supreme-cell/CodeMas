import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/repositories/language/language_repository_local.dart';
import 'package:reading_good_code/data/services/content_service.dart';
import 'package:reading_good_code/domain/models/language_profile.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/utils/result.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('finds a profile by language', () async {
    final repository =
        LanguageRepositoryLocal(contentService: ContentService(rootBundle));

    final result = await repository.getLanguage(CodeLanguage.csharp);

    expect((result as Ok<LanguageProfile>).value.name, 'C#');
  });
}
