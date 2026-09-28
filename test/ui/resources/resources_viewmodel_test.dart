import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/ui/resources/view_models/resources_viewmodel.dart';

import '../../testing/fakes.dart';

void main() {
  test('lists the chosen language first, then the rest in order', () async {
    final viewModel = ResourcesViewModel(
      languageRepository: FakeLanguageRepository(),
      focus: CodeLanguage.csharp,
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.profiles.map((p) => p.language),
        [CodeLanguage.csharp, CodeLanguage.dart]);
  });
}
