import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/services/progress_service.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/utils/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProgressService> _serviceWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return ProgressService(await SharedPreferences.getInstance());
}

void main() {
  test('returns empty progress for a lesson never started', () async {
    final service = await _serviceWith({});

    final result = service.read('missing-values');

    expect((result as Ok<Progress>).value, const Progress.empty('missing-values'));
  });

  test('reads back what it wrote', () async {
    final service = await _serviceWith({});
    final progress = const Progress.empty('missing-values')
        .withSectionViewed('missing-values.intro')
        .withQuizAttempt(4)
        .markCompleted(DateTime.utc(2026, 1, 1));

    await service.write(progress);
    final result = service.read('missing-values');

    expect((result as Ok<Progress>).value, progress);
  });

  test('returns an error, not a crash, for corrupted stored data', () async {
    final service = await _serviceWith({'progress.missing-values': '{not json'});

    final result = service.read('missing-values');

    expect(result, isA<Error<Progress>>());
  });

  test('clearAll removes every lesson but nothing else', () async {
    final service = await _serviceWith({
      'progress.naming': '{}',
      'progress.missing-values': '{}',
      'settings.theme': 'cyberpunk',
    });

    final result = await service.clearAll();

    expect(result, isA<Ok<void>>());
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'settings.theme'});
  });
}
