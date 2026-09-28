import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/ui/library/view_models/guide_viewmodel.dart';
import 'package:reading_good_code/ui/library/view_models/library_viewmodel.dart';

import '../../testing/fakes.dart';

void main() {
  test('lists guides for the chosen language', () async {
    final viewModel = LibraryViewModel(
      libraryRepository: FakeLibraryRepository(),
      focus: CodeLanguage.dart,
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.guides.map((g) => g.id), ['dart-sample-guide']);
  });

  test('lists nothing without a chosen language', () async {
    final viewModel =
        LibraryViewModel(libraryRepository: FakeLibraryRepository());
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.guides, isEmpty);
    expect(viewModel.load.completed, isTrue);
  });

  test('loads one guide, and reports an unknown one', () async {
    final found = GuideViewModel(
      guideId: 'dart-sample-guide',
      libraryRepository: FakeLibraryRepository(),
    );
    final missing =
        GuideViewModel(guideId: 'nope', libraryRepository: FakeLibraryRepository());
    await Future<void>.delayed(Duration.zero);

    expect(found.guide!.title, 'Sample guide');
    expect(missing.load.error, isTrue);
  });
}
