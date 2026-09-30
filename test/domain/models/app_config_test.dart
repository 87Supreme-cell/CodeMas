import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/app_config.dart';

Map<String, Object?> _json(Object? premiumUrl) =>
    {'schemaVersion': 1, 'premiumUrl': premiumUrl};

void main() {
  test('no premium URL yet', () {
    expect(AppConfig.fromJson(_json(null)).premiumUrl, isNull);
  });

  test('keeps a valid https URL', () {
    expect(
      AppConfig.fromJson(_json('https://example.com/codemas-ai')).premiumUrl,
      'https://example.com/codemas-ai',
    );
  });

  test('anything but an absolute https URL means no button', () {
    for (final url in [
      'http://example.com',
      '/pricing',
      'not a url',
      'https://',
      '',
    ]) {
      expect(AppConfig.fromJson(_json(url)).premiumUrl, isNull, reason: url);
    }
  });

  test('rejects another schemaVersion, an unknown key or a non-string URL', () {
    expect(() => AppConfig.fromJson({'schemaVersion': 2, 'premiumUrl': null}),
        throwsFormatException);
    expect(() => AppConfig.fromJson({..._json(null), 'premium': true}),
        throwsFormatException);
    expect(() => AppConfig.fromJson(_json(7)), throwsFormatException);
    expect(
        () => AppConfig.fromJson({'premiumUrl': null}), throwsFormatException);
  });
}
