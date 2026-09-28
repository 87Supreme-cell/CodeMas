import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/ui/language_profile/view_models/language_profile_viewmodel.dart';

import '../../testing/fakes.dart';

void main() {
  test('loads the profile named in the route', () async {
    final viewModel = LanguageProfileViewModel(
      languageId: 'dart',
      languageRepository: FakeLanguageRepository(),
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.profile!.name, 'Dart');
  });

  test('reports an unknown language id', () async {
    final viewModel = LanguageProfileViewModel(
      languageId: 'cobol',
      languageRepository: FakeLanguageRepository(),
    );
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.load.error, isTrue);
  });
}
