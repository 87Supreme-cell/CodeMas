import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/routing/router.dart';

void main() {
  test('sends tab routes home until a language is chosen', () {
    expect(
      languageGate(isLoaded: true, language: null, location: '/learn'),
      '/',
    );
    expect(
      languageGate(
          isLoaded: true, language: CodeLanguage.dart, location: '/learn'),
      isNull,
    );
  });

  test('never redirects the home, language or settings pages', () {
    for (final location in ['/', '/language/dart', '/settings']) {
      expect(
        languageGate(isLoaded: true, language: null, location: location),
        isNull,
      );
    }
  });

  test('waits until the saved choice has loaded', () {
    expect(
      languageGate(isLoaded: false, language: null, location: '/learn'),
      isNull,
    );
  });
}
