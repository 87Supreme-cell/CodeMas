import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/view_models/theme_viewmodel.dart';

import '../../testing/fakes.dart';

void main() {
  test('starts on the saved theme once loaded', () async {
    final repository = FakeThemeRepository(saved: ThemeChoice.sageStudio);

    final viewModel = ThemeViewModel(themeRepository: repository);
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.choice, ThemeChoice.sageStudio);
  });

  test('selecting a theme switches it and saves it', () async {
    final repository = FakeThemeRepository();
    final viewModel = ThemeViewModel(themeRepository: repository);

    await viewModel.select(ThemeChoice.deepFocus);

    expect(viewModel.choice, ThemeChoice.deepFocus);
    expect(repository.saved, ThemeChoice.deepFocus);
    expect(viewModel.saveFailed, isFalse);
  });

  test('a second quick tap wins over the first', () async {
    final repository = FakeThemeRepository();
    final viewModel = ThemeViewModel(themeRepository: repository);

    final first = viewModel.select(ThemeChoice.cyberpunk);
    final second = viewModel.select(ThemeChoice.deepFocus);
    await Future.wait([first, second]);

    expect(viewModel.choice, ThemeChoice.deepFocus);
    expect(repository.saved, ThemeChoice.deepFocus);
  });

  test('a failed save still switches the theme but reports the error',
      () async {
    final repository = FakeThemeRepository()..failSaves = true;
    final viewModel = ThemeViewModel(themeRepository: repository);

    await viewModel.select(ThemeChoice.cyberpunk);

    expect(viewModel.choice, ThemeChoice.cyberpunk);
    expect(viewModel.saveFailed, isTrue);
  });
}
