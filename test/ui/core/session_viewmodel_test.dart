import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/ui/core/view_models/session_viewmodel.dart';

import '../../testing/fakes.dart';

void main() {
  test('loads the saved language', () async {
    final viewModel = SessionViewModel(
      sessionRepository: FakeSessionRepository(language: CodeLanguage.rust),
    );
    expect(viewModel.isLoaded, isFalse);

    await Future<void>.delayed(Duration.zero);

    expect(viewModel.isLoaded, isTrue);
    expect(viewModel.language, CodeLanguage.rust);
  });

  test('choose switches at once and saves', () async {
    final repository = FakeSessionRepository();
    final viewModel = SessionViewModel(sessionRepository: repository);
    await Future<void>.delayed(Duration.zero);

    final saved = await viewModel.choose(CodeLanguage.dart);

    expect(saved, isTrue);
    expect(viewModel.language, CodeLanguage.dart);
    expect(repository.language, CodeLanguage.dart);
  });

  test('a choice made while loading wins over the saved value', () async {
    final viewModel = SessionViewModel(
      sessionRepository: FakeSessionRepository(language: CodeLanguage.rust),
    );

    await viewModel.choose(CodeLanguage.dart);
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.language, CodeLanguage.dart);
  });

  test('reports a failed save but keeps the choice', () async {
    final repository = FakeSessionRepository()..failSaves = true;
    final viewModel = SessionViewModel(sessionRepository: repository);

    final saved = await viewModel.choose(CodeLanguage.java);

    expect(saved, isFalse);
    expect(viewModel.language, CodeLanguage.java);
  });
}
