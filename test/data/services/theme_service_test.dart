import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/services/theme_service.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/utils/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ThemeService> _serviceWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return ThemeService(await SharedPreferences.getInstance());
}

void main() {
  test('returns the fallback theme when nothing was saved', () async {
    final service = await _serviceWith({});

    expect(service.read(), ThemeChoice.fallback);
  });

  test('reads back what it wrote', () async {
    final service = await _serviceWith({});

    final result = await service.write(ThemeChoice.cyberpunk);

    expect(result, isA<Ok<void>>());
    expect(service.read(), ThemeChoice.cyberpunk);
  });

  test('returns the fallback for a theme this build does not have', () async {
    final service = await _serviceWith({'settings.theme': 'retired-theme'});

    expect(service.read(), ThemeChoice.fallback);
  });
}
