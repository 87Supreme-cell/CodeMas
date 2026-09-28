import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/routing/router.dart';

void main() {
  test('sends tab routes home until a language is chosen', () {
    expect(
      languageGate(language: null, location: '/learn'),
      '/',
    );
    expect(
      languageGate(language: CodeLanguage.dart, location: '/learn'),
      isNull,
    );
  });

  test('never redirects the home, language, settings, recent or progress pages',
      () {
    for (final location in [
      '/',
      '/language/dart',
      '/settings',
      '/recent',
      '/progress',
    ]) {
      expect(
        languageGate(language: null, location: location),
        isNull,
      );
    }
  });
}
